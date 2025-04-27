const express = require("express");
const router = express.Router();
const pool = require("./db");

// ✅ POST /api/purchase → 유저 결제 저장
router.post("/", async (req, res) => {
  const { user_id, product_id } = req.body;

  if (!user_id || !product_id) {
    return res.status(400).json({ success: false, message: "필수 값 누락" });
  }

  try {
    const query = `
      INSERT INTO user_subscriptions (user_id, product_id)
      VALUES (?, ?)
      ON DUPLICATE KEY UPDATE product_id = VALUES(product_id), purchased_at = NOW()
    `;
    const [result] = await pool.query(query, [user_id, product_id]);

    return res.json({ success: true, message: "결제 정보 저장 완료" });
  } catch (err) {
    console.error("❌ /api/purchase 저장 오류:", err);
    return res.status(500).json({ success: false, message: "서버 오류" });
  }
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
