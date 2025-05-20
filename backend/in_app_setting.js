const express = require('express');
const router = express.Router();
const db = require('./db');

// ✅ 환경설정 조회 (user 또는 corp)
router.get('/in_app_setting', async (req, res) => {
  const { user_id, corp_id } = req.query;

  if (!user_id && !corp_id) {
    return res.status(400).json({ success: false, message: 'user_id 또는 corp_id 필요' });
  }

  try {
    const [rows] = await db.query(`
      SELECT allow_fcm, allow_event, updated_at
      FROM in_app_setting
      WHERE user_id = ? OR corp_id = ?
      LIMIT 1
    `, [user_id || null, corp_id || null]);

    if (!rows.length) {
      return res.status(404).json({ success: false, message: '설정 없음' });
    }

    res.json({ success: true, settings: rows[0] });
  } catch (err) {
    console.error('[환경설정 조회 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});


// ✅ 환경설정 저장/수정 (INSERT or UPDATE)
router.post('/in_app_setting', async (req, res) => {
  const { user_id, corp_id, allow_fcm, allow_event } = req.body;

  if (!user_id && !corp_id) {
    return res.status(400).json({ success: false, message: 'user_id 또는 corp_id 필요' });
  }

  try {
    await db.query(`
      INSERT INTO in_app_setting (user_id, corp_id, allow_fcm, allow_event)
      VALUES (?, ?, ?, ?)
      ON DUPLICATE KEY UPDATE
        allow_fcm = VALUES(allow_fcm),
        allow_event = VALUES(allow_event),
        updated_at = CURRENT_TIMESTAMP
    `, [user_id || null, corp_id || null, allow_fcm ?? 1, allow_event ?? 1]);

    res.json({ success: true, message: '환경설정 저장됨' });
  } catch (err) {
    console.error('[환경설정 저장 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;
