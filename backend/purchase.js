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
  const { user_id, product_id, use_quantity, usage_type } = req.body;

  if (!user_id || !product_id || !use_quantity || !usage_type) {
    return res.status(400).json({ success:false, message:'필수 값 누락' });
  }

  try {
    const [rows] = await pool.query(
      `SELECT * FROM user_consumable_purchases 
       WHERE user_id=? AND product_id=? AND remaining > 0
       ORDER BY purchased_at ASC`,
      [user_id, product_id]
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
      return res.status(400).json({ success:false, message:'잔여 코인 부족' });
    }

    await pool.query(
      `INSERT INTO user_coin_use_logs (user_id, product_id, used_quantity, usage_type)
       VALUES (?, ?, ?, ?)`,
      [user_id, product_id, use_quantity, usage_type]
    );

    return res.json({ success:true });
  } catch (e) {
    console.error("❌ 개인 코인 사용 실패:", e);
    return res.status(500).json({ success:false });
  }
});

// 유저 총 코인 조회
router.get('/user/total_balance', async (req, res) => {
  const { user_id } = req.query;

  if (!user_id) {
    return res.status(400).json({ success: false, message: '필수 값 누락' });
  }

  try {
    const [[row]] = await pool.query(
      `SELECT COALESCE(SUM(remaining), 0) AS total_balance
       FROM user_consumable_purchases
       WHERE user_id = ?`,
      [user_id]
    );

    res.json({ success: true, balance: row.total_balance });
  } catch (err) {
    console.error('❌ 유저 총 코인 조회 실패', err);
    res.status(500).json({ success: false });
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
  const { corp_id, product_id, use_quantity, usage_type } = req.body;

  if (!corp_id || !product_id || !use_quantity || !usage_type) {
    return res.status(400).json({ success:false, message:'필수 값 누락' });
  }

  try {
    const [rows] = await pool.query(
      `SELECT * FROM corp_consumable_purchases 
       WHERE corp_id=? AND product_id=? AND remaining > 0
       ORDER BY purchased_at ASC`,
      [corp_id, product_id]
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
      return res.status(400).json({ success:false, message:'잔여 코인 부족' });
    }

    await pool.query(
      `INSERT INTO corp_coin_use_logs (corp_id, product_id, used_quantity, usage_type)
       VALUES (?, ?, ?, ?)`,
      [corp_id, product_id, use_quantity, usage_type]
    );

    return res.json({ success:true });
  } catch (e) {
    console.error("❌ 기업 코인 사용 실패:", e);
    return res.status(500).json({ success:false });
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

module.exports = router;
