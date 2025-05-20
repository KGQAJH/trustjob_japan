// alarm.js
const express = require("express");
const router = express.Router();
const db = require("./db"); // MySQL2 pool 가정

// GET /alarm/user?user_id=xxx
router.get("/user", async (req, res) => {
  try {
    const { user_id } = req.query;
    console.log("[DEBUG] user_id:", user_id);

    if (!user_id) {
      return res.status(400).json({
        success: false,
        message: "user_id 필요합니다.",
      });
    }

    // JOIN favorites_corp f + corp_information ci
    // corp_name을 corpName으로 별칭
    const query = `
      SELECT f.corp_id, ci.corp_name AS corpName, f.created_at
      FROM favorites_corp f
      JOIN corp_information ci ON f.corp_id = ci.corp_id
      WHERE f.user_id = ?
    `;
    const [rows] = await db.query(query, [user_id]);
    console.log("[DEBUG] favorites rows with corpName:", rows);

    if (rows.length > 0) {
      return res.json({
        success: true,
        hasNewAlarm: true,
        favorites: rows, 
        // 예: [ { corp_id: 123, corpName: "홍길동기업" }, ... ]
      });
    } else {
      return res.json({
        success: true,
        hasNewAlarm: false,
        favorites: [],
      });
    }
  } catch (err) {
    console.error("[ERROR] GET /alarm/user:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류 (user 알람 조회 실패)",
    });
  }
});

module.exports = router;
