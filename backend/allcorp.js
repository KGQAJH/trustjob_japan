const express = require("express");
const router = express.Router();
const pool = require("./db");

router.get("/", async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT corp_id, corp_name, corp_location, category
      FROM corp_information
    `);
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error("[ERROR] 모든 기업 정보 조회 실패:", err);
    res.status(500).json({ success: false, message: "서버 오류" });
  }
});

module.exports = router;
