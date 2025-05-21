// routes/notification.js
const express = require('express');
const router = express.Router();
const db = require('./db');

// ✅ PATCH /notifications/:id/read → 알림 읽음 처리
router.patch('/notifications/:id/read', async (req, res) => {
  const { id } = req.params;

  try {
    const [result] = await db.query(`
      UPDATE notifications
      SET is_read = 1
      WHERE target_id = ?
    `, [id]);

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: '해당 알림 ID를 찾을 수 없습니다.'
      });
    }

    return res.json({
      success: true,
      message: '알림이 읽음 처리되었습니다.'
    });
  } catch (err) {
    console.error('[알림 읽음 처리 오류]', err);
    return res.status(500).json({
      success: false,
      message: '서버 오류로 알림 읽음 처리 실패'
    });
  }
});

// ✅ 모든 알림 읽음 처리
router.patch('/read_all', async (req, res) => {
  const { user_id, corp_id } = req.body;

  const targetType = user_id ? 'user' : 'corp';
  const targetId = user_id || corp_id;
  console.log('[read_all 요청]', { user_id, corp_id }); // ✅ 추가


  if (!targetId) {
    return res.status(400).json({ success: false, message: 'user_id 또는 corp_id는 필수입니다.' });
  }

  try {
    const [result] = await db.query(`
      UPDATE notifications
      SET is_read = 1
      WHERE target_type = ? AND target_id = ? AND is_read = 0
    `, [targetType, targetId]);

    console.log('[read_all] targetType:', targetType, 'targetId:', targetId);
    console.log('[read_all] affected:', result.affectedRows);

    res.json({
      success: true,
      updated_count: result.affectedRows
    });
  } catch (err) {
    console.error('[전체 알림 읽음 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});



// ✅ 알림 목록 조회 API (user_id 또는 corp_id 기반)
router.get('/', async (req, res) => {
  const { user_id, corp_id } = req.query;

  if (!user_id && !corp_id) {
    return res.status(400).json({
      success: false,
      message: 'user_id 또는 corp_id는 필수입니다.'
    });
  }

  const targetType = user_id ? 'user' : 'corp';
  const targetId = user_id || corp_id;

  try {
    const [rows] = await db.query(`
      SELECT *
      FROM notifications
      WHERE target_type = ? AND target_id = ?
      ORDER BY created_at DESC
    `, [targetType, targetId]);

    res.json({ success: true, notifications: rows });
  } catch (err) {
    console.error('[알림 목록 조회 오류]', err);
    res.status(500).json({
      success: false,
      message: '서버 오류'
    });
  }
});

// ✅ 읽지 않은 알림 수 조회
router.get('/notifications/unread_count', async (req, res) => {
  const { user_id } = req.query;

  if (!user_id) {
    return res.status(400).json({ success: false, message: 'user_id는 필수입니다.' });
  }

  try {
    const [[row]] = await db.query(`
      SELECT COUNT(*) AS count
      FROM notifications
      WHERE target_type = target_id = ? AND is_read = 0
    `, [user_id]);

    res.json({
      success: true,
      unread_count: row.count
    });
  } catch (err) {
    console.error('[알림 수 조회 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});


module.exports = router;
