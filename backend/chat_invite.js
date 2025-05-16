const express = require('express');
const router = express.Router();
const db = require('./db');

// 기업이 유저에게 채팅을 수락/거절하는 API
router.post('/chat-invite-response', async (req, res) => {
  const { corp_id, user_id, accept } = req.body;

  if (!corp_id || !user_id || typeof accept === 'undefined') {
    return res.status(400).json({ success: false, message: '필수값 누락' });
  }

  try {
    if (!accept) {
      // 거절 처리: DB 기록만 하거나 로그만 남겨도 됨
      return res.json({ success: true, message: '채팅 요청이 거절되었습니다.' });
    }

    const corpQuery = `SELECT corp_name FROM corp_information WHERE corp_id = ?`;
    const [[corp]] = await db.query(corpQuery, [corp_id]);
    const corpName = corp?.corp_name || '기업';

    const notifyQuery = `
      INSERT INTO corp_notifications (corp_id, user_id, message, created_at)
      VALUES (?, ?, ?, NOW())
    `;
    const message = `[${corpName}]에서 채팅을 신청합니다! 대화에 응하시겠습니까?`;
    await db.query(notifyQuery, [corp_id, user_id, message]);

    res.status(200).json({ success: true, message: '유저에게 채팅 수락 알림 전송 완료' });
  } catch (err) {
    console.error('[채팅 수락 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;
