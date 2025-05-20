// alarm.js
const express = require("express");
const router = express.Router();
const db = require("./db"); // MySQL2 pool 가정

// GET /alarm/corp?corp_id=xxx
// → favorites 테이블 + users 테이블 JOIN하여 user_id와 name 조회
router.get("/corp", async (req, res) => {
  try {
    const { corp_id } = req.query;
    console.log("[DEBUG] corp_id:", corp_id); // 1) 찍어보기

    if (!corp_id) {
      return res.status(400).json({
        success: false,
        message: "corp_id가 필요합니다.",
      });
    }

    // JOIN: favorites f JOIN users u
    //  - f.user_id, u.name
    //  - WHERE f.corp_id = ?
    const query = `
      SELECT f.user_id, u.name, f.created_at
      FROM favorites f
      JOIN users u ON u.id = f.user_id
      WHERE f.corp_id = ?
    `;
    const [rows] = await db.query(query, [corp_id]);
    console.log("[DEBUG] favorites rows with name:", rows);

    // rows.length > 0 → 지원자가 하나 이상 존재
    if (rows.length > 0) {
      return res.json({
        success: true,
        hasNewAlarm: true,
        favorites: rows, // [{ user_id: '53', name: '홍길동' }, ...]
      });
    } else {
      // 지원자가 없음
      return res.json({
        success: true,
        hasNewAlarm: false,
        favorites: [],
      });
    }
  } catch (err) {
    console.error("[ERROR] GET /alarm/corp:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류 (corp 알람 조회 실패)",
    });
  }
});

module.exports = router;
