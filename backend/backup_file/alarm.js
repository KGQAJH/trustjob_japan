// routes/alarm.js
const express = require('express');
const router = express.Router();
const db = require("./db"); // MySQL2 pool 가정

// 알람 전송: POST /alarm/notify
router.post('/notify', async (req, res) => {
  const { user_id, corp_id } = req.body;

  if (!user_id || !corp_id) {
    return res.status(400).json({ success: false, message: 'user_id와 corp_id는 필수입니다.' });
  }

  try {
    const message = `유저 ${user_id}가 귀사에 지원했습니다.`;

    const query = `
      INSERT INTO corp_notifications (corp_id, user_id, message, created_at)
      VALUES (?, ?, ?, NOW())
    `;
    await db.query(query, [corp_id, user_id, message]);

    res.status(200).json({ success: true, message: '알람이 성공적으로 전송되었습니다.' });
  } catch (err) {
    console.error('[알람 전송 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류로 알람 전송 실패' });
  }
});

module.exports = router;
