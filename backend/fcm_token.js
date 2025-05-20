// routes/fcm_token.js
const express = require('express');
const router = express.Router();
const db = require('./db');

// ✅ POST /fcm_token
router.post('/', async (req, res) => {
  const { user_id, corp_id, fcm_token } = req.body;

  if (!fcm_token || (!user_id && !corp_id)) {
    return res.status(400).json({
      success: false,
      message: 'fcm_token과 user_id 또는 corp_id 중 하나는 필수입니다.',
    });
  }

  if (user_id && corp_id) {
    return res.status(400).json({
      success: false,
      message: 'user_id와 corp_id는 동시에 입력할 수 없습니다.',
    });
  }

  try {
    const [result] = await db.query(
      `INSERT INTO fcm_tokens (user_id, corp_id, fcm_token)
       VALUES (?, ?, ?)
       ON DUPLICATE KEY UPDATE
         fcm_token = VALUES(fcm_token),
         updated_at = CURRENT_TIMESTAMP`,
      [user_id || null, corp_id || null, fcm_token]
    );

    res.json({
      success: true,
      message: 'FCM 토큰이 저장되었습니다.',
    });
  } catch (err) {
    console.error('[FCM 토큰 저장 오류]', err);
    res.status(500).json({
      success: false,
      message: '서버 오류로 인해 토큰 저장 실패',
    });
  }
});

module.exports = router;
