const express = require("express");
const router = express.Router();
const pool = require("./db");
const AWS = require("aws-sdk");


// 2) 저장 API
router.post('/', async (req, res) => {
  const { user_id, product_id, order_id, receipt } = req.body; // ✅ receipt도 저장하려면 추가
  if (!user_id || !product_id || !order_id) {
    return res.status(400).json({ success:false, message:'필수 값 누락'});
  }
  try {
    await pool.query(
      `INSERT INTO user_consumable_purchases (user_id, product_id, order_id)
       VALUES (?, ?, ?)
       ON DUPLICATE KEY IGNORE`,             // ✅ 동일 주문번호 재삽입 방지
      [user_id, product_id, order_id]
    );
    return res.json({ success:true });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ success:false });
  }
});

// (선택) 잔여 수량 확인 API
router.get('/balance', async (req, res) => {
  const { user_id, product_id } = req.query;
  const [[row]] = await pool.query(
    `SELECT COALESCE(SUM(remaining),0) AS balance
       FROM user_consumable_purchases
      WHERE user_id=? AND product_id=?`, [user_id, product_id]);
  res.json({ balance: row.balance });
});


// ✅ GET /api/check_subscription?user_id=1
router.post('/corp', async (req, res) => {
  const { corp_id, product_id, order_id, receipt, quantity } = req.body;

  if (!corp_id || !product_id || !order_id) {
    return res.status(400).json({ success:false, message:'필수 값 누락' });
  }

  const qty = quantity && !isNaN(quantity) ? parseInt(quantity) : 1;

  try {
    await pool.query(
      `INSERT INTO user_consumable_purchases 
        (corp_id, product_id, order_id, quantity, remaining, receipt)
       VALUES (?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE receipt=VALUES(receipt)`,
      [corp_id, product_id, order_id, qty, qty, receipt]
    );

    return res.json({ success: true });
  } catch (e) {
    console.error("❌ 구매 저장 실패:", e);
    return res.status(500).json({ success: false });
  }
});

module.exports = router;
