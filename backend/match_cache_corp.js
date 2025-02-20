// match_cache.js
const express = require("express");
const router = express.Router();
const db = require("./db"); // DB 연결

// GET /match_cache?userId=xxx&corpId=yyy
router.get("/", async (req, res) => {
  const { userId, corpId } = req.query;
  if (!userId || !corpId) {
    return res.status(400).json({ message: "userId, corpId 필요" });
  }

  try {
    const [rows] = await db.query(
      `SELECT content
       FROM match_corp_card_cache
       WHERE user_id = ? AND corp_id = ?
       LIMIT 1`,
      [userId, corpId]
    );

    if (rows.length > 0) {
      // 이미 캐시가 있음
      return res.status(200).json({
        found: true,
        content: rows[0].content, // JSON 필드
      });
    } else {
      // 없음
      return res.status(200).json({
        found: false
      });
    }
  } catch (error) {
    console.error("[GET /match_cache] DB 오류:", error);
    return res.status(500).json({
      message: "서버 오류"
    });
  }
});

// POST /match_cache
router.post("/", async (req, res) => {
  const { userId, corpId, content } = req.body;
  if (!userId || !corpId || !content) {
    return res.status(400).json({ message: "userId, corpId, content 필요" });
  }

  try {
    // JSON.stringify() 후 DB에 저장 (MySQL의 JSON 컬럼이면 바로 저장도 가능)
    const contentStr = JSON.stringify(content);

    // 이미 있으면 업데이트, 없으면 새로 Insert
    await db.query(
      `INSERT INTO match_corp_card_cache (user_id, corp_id, content)
       VALUES (?, ?, ?)
       ON DUPLICATE KEY UPDATE
         content = VALUES(content),
         updated_at = NOW()`,
      [userId, corpId, contentStr]
    );

    return res.status(200).json({ success: true });
  } catch (error) {
    console.error("[POST /match_cache] DB 오류:", error);
    return res.status(500).json({ message: "서버 오류" });
  }
});

module.exports = router;
