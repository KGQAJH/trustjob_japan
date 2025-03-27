const express = require("express");
const router = express.Router();
const pool = require("./db");

router.get("/", async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT 
        u.id, 
        u.name, 
        u.birthdate, 
        u.address,
        k.job_experience
      FROM users u
      LEFT JOIN user_keywords k ON u.id = k.user_id
    `);

    res.json({
      success: true,
      users: rows
    });
  } catch (err) {
    console.error("[ERROR] 모든 유저 정보 조회 실패:", err);
    res.status(500).json({ success: false, message: "서버 오류" });
  }
});

module.exports = router;
