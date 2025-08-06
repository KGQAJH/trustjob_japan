const express = require("express");
const router = express.Router();
const pool = require("./db");
const AWS = require("aws-sdk");

// 상품별 코인 수량 매핑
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
// 유저 코인 구매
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

// 유저 코인 사용
router.post('/user/use', async (req, res) => {
  const { user_id, product_id, use_quantity, usage_type, order_id, receipt } = req.body;
  const coinAmount = productCoinMap[product_id] || 0;  // ★ 추가

  if (!user_id || !product_id || !use_quantity || !usage_type) {
    return res.status(400).json({ success:false, message:'필수 값 누락' });
  }

  try {
    if (usage_type === '구매') {
      if (!order_id || !receipt) {
        return res.status(400).json({ success: false, message: '구매 시 order_id, receipt 필요' });
      }

      // 코인 구매 기록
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
      // 기존 코인에서 차감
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
        return res.status(400).json({ success: false, message: '잔여 코인 부족' });
      }
    }

    // ✅ 코인 사용 또는 구매 후, 남은 코인 잔액 조회
    const [[balanceResult]] = await pool.query(
      `SELECT COALESCE(SUM(remaining), 0) AS total_balance
       FROM user_consumable_purchases
       WHERE user_id = ?`,
      [user_id]
    );

    const remaining_balance = balanceResult.total_balance;

    // ✅ 로그 저장
    await pool.query(
      `INSERT INTO user_coin_use_logs 
        (user_id, product_id, used_quantity, usage_type, remaining_balance)
       VALUES (?, ?, ?, ?, ?)`,
       [user_id, product_id, use_quantity, usage_type, remaining_balance]
    );

    return res.json({ success: true });
  } catch (e) {
    console.error("❌ 유저 코인 처리 실패:", e);
    return res.status(500).json({ success:false });
  }
});

// 기업 총 코인 조회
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
    console.error('❌ 기업 총 코인 조회 실패', err);
    res.status(500).json({ success: false });
  }
});

// 특정 상품 구매 여부 확인
router.get('/user/check_purchase', async (req, res) => {
  const { user_id, usage_type } = req.query;

  if (!user_id || !usage_type) {
    return res.status(400).json({ success: false, message: '필수 값 누락' });
  }

  try {
            let purchased = false;
    
            /* ① 기간형 기능 매핑 */
            const timeLimited = {
              '검색 열기' : 'SEARCH_UNLOCK',
              '채팅 열기' : 'CHAT_UNLOCK'
            };
    
            /* ② 광고 세트(동시에 1개 제한) */
            const adSet = new Set(['A광고', 'B광고', 'C광고']);
    
            /* ────── 광고인지 먼저 판단 ────── */
            if (adSet.has(usage_type)) {
              /* user_active_ads 에 “하나라도” 살아 있으면 잠금 */
              const [active] = await pool.query(
                `SELECT 1 FROM user_active_ads
                  WHERE user_id = ? AND expires_at > NOW() LIMIT 1`,
                [user_id]
              );
              purchased = active.length > 0;
    
            } else if (timeLimited[usage_type]) {
          /* ① 유효 기간이 남은 레코드가 있으면 purchased = true */
          const [active] = await pool.query(
            `SELECT 1
               FROM user_active_features
              WHERE user_id    = ?
                AND feature_type = ?
                AND expires_at > NOW()
              LIMIT 1`,
            [user_id, timeLimited[usage_type]]
          );
          purchased = active.length > 0;
        } else {
          /* ② 일반 상품 → 코인 사용 로그 존재 여부로 판단 */
          const [rows] = await pool.query(
            `SELECT COUNT(*) AS cnt
               FROM user_coin_use_logs
              WHERE user_id = ?
                AND usage_type = ?`,
            [user_id, usage_type]
          );
          purchased = rows[0].cnt > 0;
        }
    
        return res.json({ success: true, purchased });
  } catch (e) {
    console.error("❌ 구매 이력 확인 실패:", e);
    return res.status(500).json({ success: false });
  }
});

// -----------------------------
// 기업 코인 구매
router.post('/corp', async (req, res) => {
  const { corp_id, product_id, order_id, receipt } = req.body;

  if (!corp_id || !product_id || !order_id) {
    return res.status(400).json({ success:false, message:'필수 값 누락' });
  }

  const coinAmount = productCoinMap[product_id] || 0;

  try {
    await pool.query(
      `INSERT INTO corp_consumable_purchases 
        (corp_id, product_id, order_id, quantity, remaining, receipt)
       VALUES (?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE receipt=VALUES(receipt)`,
      [corp_id, product_id, order_id, coinAmount, coinAmount, receipt]
    );
    return res.json({ success: true });
  } catch (e) {
    console.error("❌ 기업 구매 저장 실패:", e);
    return res.status(500).json({ success: false });
  }
});

// 기업 코인 사용
router.post('/corp/use', async (req, res) => {
  const { corp_id, product_id, use_quantity, usage_type, order_id, receipt } = req.body;

  if (!corp_id || !product_id || !use_quantity || !usage_type) {
    return res.status(400).json({ success: false, message: '필수 값 누락' });
  }

  try {
    if (usage_type === '구매') {
      if (!order_id || !receipt) {
        return res.status(400).json({ success: false, message: '구매 시 order_id, receipt 필요' });
      }

      // 코인 구매 기록
      await pool.query(
        `INSERT INTO corp_consumable_purchases 
          (corp_id, product_id, order_id, quantity, remaining, receipt)
         VALUES (?, ?, ?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE 
           quantity = quantity + VALUES(quantity),
           remaining = remaining + VALUES(remaining),
           receipt = VALUES(receipt)`,
        [corp_id, product_id, order_id, use_quantity, use_quantity, receipt]
      );
    } else {
      // 기존 코인에서 차감
        const [rows] = await pool.query(
           `SELECT * FROM corp_consumable_purchases
            WHERE corp_id = ? AND product_id LIKE 'coin_%' AND remaining > 0
             ORDER BY purchased_at ASC`,
            [corp_id]                      // 🔵 파라미터는 corp_id만
          );

      let toUse = parseInt(use_quantity);

      for (const row of rows) {
        const deduct = Math.min(row.remaining, toUse);
        await pool.query(
          `UPDATE corp_consumable_purchases
           SET remaining = remaining - ?
           WHERE id = ?`,
          [deduct, row.id]
        );
        toUse -= deduct;
        if (toUse <= 0) break;
      }

      if (toUse > 0) {
        return res.status(400).json({ success: false, message: '잔여 코인 부족' });
      }
    }

    // ✅ 코인 사용 또는 구매 후, 남은 코인 잔액 조회
    const [[balanceResult]] = await pool.query(
      `SELECT COALESCE(SUM(remaining), 0) AS total_balance
       FROM corp_consumable_purchases
       WHERE corp_id = ?`,
      [corp_id]
    );

    const remaining_balance = balanceResult.total_balance;

    // ✅ 로그 저장 (사용 또는 구매 공통)
    await pool.query(
      `INSERT INTO corp_coin_use_logs 
        (corp_id, product_id, used_quantity, usage_type, remaining_balance)
       VALUES (?, ?, ?, ?, ?)`,
      [corp_id, product_id, use_quantity, usage_type, remaining_balance]
    );

    return res.json({ success: true });
  } catch (e) {
    console.error("❌ 기업 코인 처리 실패:", e);
    return res.status(500).json({ success: false });
  }
});

// 기업 총 코인 조회
router.get('/corp/total_balance', async (req, res) => {
  const { corp_id } = req.query;

  if (!corp_id) {
    return res.status(400).json({ success: false, message: '필수 값 누락' });
  }

  try {
    const [[row]] = await pool.query(
      `SELECT COALESCE(SUM(remaining), 0) AS total_balance
       FROM corp_consumable_purchases
       WHERE corp_id = CAST(? AS UNSIGNED)`,
      [corp_id]
    );

    res.json({ success: true, balance: row.total_balance });
  } catch (err) {
    console.error('❌ 기업 총 코인 조회 실패', err);
    res.status(500).json({ success: false });
  }
});

// 특정 상품 구매 여부 확인
router.get('/corp/check_purchase', async (req, res) => {
  const { corp_id, usage_type } = req.query;

  if (!corp_id || !usage_type) {
    return res.status(400).json({ success: false, message: '필수 값 누락' });
  }

  try {
        let purchased = false;
    
        /* ────────────────────────────────
           광고(A/B/C)인지 판별 → ad_type 매핑
        ──────────────────────────────── */
        const adSet = new Set(['A광고','B광고','C광고']);
          if (adSet.has(usage_type)) {
            /* ① ad_type 상관없이 “하나라도” 있으면 true ─ 1개 제한 */
            const [active] = await pool.query(
              `SELECT 1 FROM corp_active_ads
                WHERE corp_id = ? AND expires_at > NOW() LIMIT 1`,
              [corp_id]
            );
            purchased = active.length > 0;
        } else {
          /* ② 일반 상품은 코인 사용 로그로 판단 */
          const [rows] = await pool.query(
            `SELECT COUNT(*) AS cnt
               FROM corp_coin_use_logs
              WHERE corp_id = ?
                AND usage_type = ?`,
            [corp_id, usage_type]
          );
          purchased = rows[0].cnt > 0;
        }
    
        return res.json({ success: true, purchased });
  } catch (e) {
    console.error("❌ 구매 이력 확인 실패:", e);
    return res.status(500).json({ success: false });
  }
});

module.exports = router;
