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
router.get("/check_subscription", async (req, res) => {
  const { user_id } = req.query;

  if (!user_id) {
    return res.status(400).json({ success: false, message: "user_id 필요" });
  }

  try {
    const [rows] = await pool.query(
      `SELECT product_id FROM user_subscriptions WHERE user_id = ? ORDER BY purchased_at DESC LIMIT 1`,
      [user_id]
    );

    if (rows.length === 0) {
      return res.json({ hasSubscription: false });
    }

    return res.json({
      hasSubscription: true,
      productId: rows[0].product_id,
    });
  } catch (err) {
    console.error("❌ /check_subscription 오류:", err);
    return res.status(500).json({ success: false });
  }
});

module.exports = router;
