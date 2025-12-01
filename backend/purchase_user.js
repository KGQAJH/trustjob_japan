const express = require("express");
const router = express.Router();
const pool = require("./db");
const AWS = require("aws-sdk");

// 상품별 씨앗 수량 매핑
const productCoinMap = {
  'coin_2000': 2000,
  'coin_4000': 4000,
  'coin_6000': 6000,
  'coin_10000': 10000,
  'coin_20000': 20000,
  'coin_30000': 30000,
  'coin_60000': 60000,
};

// -----------------------------
// 유저 씨앗 구매
router.post('/user', async (req, res) => {
  const { user_id, product_id, order_id, receipt } = req.body;

  if (!user_id || !product_id || !order_id) {
    return res.status(400).json({ success:false, message:'필수 값 누락' });
  }

  const coinAmount = productCoinMap[product_id] || 0;

  try {
    await pool.query(
      `INSERT INTO user_consumable_purchases 
        (user_id, product_id, order_id, quantity, remaining, receipt)
       VALUES (?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE receipt=VALUES(receipt)`,
      [user_id, product_id, order_id, coinAmount, coinAmount, receipt]
    );
    return res.json({ success: true });
  } catch (e) {
    console.error("❌ 개인 구매 저장 실패:", e);
    return res.status(500).json({ success: false });
  }
});

// 유저 씨앗 사용
router.post('/user/use', async (req, res) => {
  // use_type도 지원 (Flutter에서 use_type으로 보낼 수 있음)
  const { user_id, product_id, use_quantity, usage_type, use_type, order_id, receipt } = req.body;
  const finalUsageType = usage_type || use_type;

  // product_id는 구매 시에만 필수, 카드섞기 등 단순 차감은 product_id 없이 가능
  if (!user_id || !use_quantity || !finalUsageType) {
    return res.status(400).json({ success:false, message:'필수 값 누락' });
  }

  try {
    if (finalUsageType === '구매') {
      if (!order_id || !receipt) {
        return res.status(400).json({ success: false, message: '구매 시 order_id, receipt 필요' });
      }

      // 씨앗 구매 기록
      await pool.query(
        `INSERT INTO user_consumable_purchases 
          (user_id, product_id, order_id, quantity, remaining, receipt)
         VALUES (?, ?, ?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE 
           quantity = quantity + VALUES(quantity),
           remaining = remaining + VALUES(remaining),
           receipt = VALUES(receipt)`,
        [user_id, product_id, order_id, use_quantity, use_quantity, receipt]
      );
    } else {
      // 기존 씨앗에서 차감
        const [rows] = await pool.query(
            `SELECT * FROM user_consumable_purchases
             WHERE user_id = ? AND product_id LIKE 'coin_%' AND remaining > 0
             ORDER BY purchased_at ASC`,   // 🔵 모든 coin_xxx 행에서 오래된 순으로 차감
            [user_id]                      // 🔵 파라미터는 user_id만
          );

      let toUse = parseInt(use_quantity);

      for (const row of rows) {
        const deduct = Math.min(row.remaining, toUse);
        await pool.query(
          `UPDATE user_consumable_purchases
           SET remaining = remaining - ?
           WHERE id = ?`,
          [deduct, row.id]
        );
        toUse -= deduct;
        if (toUse <= 0) break;
      }

      if (toUse > 0) {
        return res.status(400).json({ success: false, message: '잔여 씨앗 부족' });
      }
    }

    // ✅ 씨앗 사용 또는 구매 후, 남은 씨앗 잔액 조회
    const [[balanceResult]] = await pool.query(
      `SELECT COALESCE(SUM(remaining), 0) AS total_balance
       FROM user_consumable_purchases
       WHERE user_id = ?`,
      [user_id]
    );

    const remaining_balance = balanceResult.total_balance;

    // ✅ 로그 저장 (product_id가 없으면 usage_type을 product_id로 사용)
    await pool.query(
      `INSERT INTO user_coin_use_logs
        (user_id, product_id, used_quantity, usage_type, remaining_balance)
       VALUES (?, ?, ?, ?, ?)`,
      [user_id, product_id || finalUsageType, use_quantity, finalUsageType, remaining_balance]
    );

    return res.json({ success: true, remaining_balance });
  } catch (e) {
    console.error("❌ 유저 씨앗 처리 실패:", e);
    return res.status(500).json({ success:false });
  }
});

// 유저 총 씨앗 조회
router.get('/user/total_balance', async (req, res) => {
  const { user_id } = req.query;

  if (!user_id) {
    return res.status(400).json({ success: false, message: '필수 값 누락' });
  }

  try {
    const [[row]] = await pool.query(
      `SELECT COALESCE(SUM(remaining), 0) AS total_balance
       FROM user_consumable_purchases
       WHERE user_id = CAST(? AS UNSIGNED)`,
      [user_id]
    );

    res.json({ success: true, balance: row.total_balance });
  } catch (err) {
    console.error('❌ 유저 총 씨앗 조회 실패', err);
    res.status(500).json({ success: false });
  }
});

// 특정 상품 구매 여부 확인
router.get('/user/check_purchase', async (req, res) => {
  const { corp_id, usage_type } = req.query;

  if (!corp_id || !usage_type) {
    return res.status(400).json({ success: false, message: '필수 값 누락' });
  }

  try {
    const [rows] = await pool.query(
      `SELECT COUNT(*) AS cnt FROM user_coin_use_logs 
       WHERE corp_id = ? AND usage_type = ?`,
      [corp_id, usage_type]
    );

    if (rows[0].cnt > 0) {
      return res.json({ success: true, purchased: true });
    } else {
      return res.json({ success: true, purchased: false });
    }
  } catch (e) {
    console.error("❌ 구매 이력 확인 실패:", e);
    return res.status(500).json({ success: false });
  }
});

module.exports = router;
