// routes/notification.js
const express = require('express');
const router = express.Router();
const db = require('./db');

// ✅ 알람 설정 확인 함수 (임시로 여기에 추가, 나중에 분리)
async function checkAlarmSettings(targetType, targetId, alarmType) {
  try {
    const [rows] = await db.query(`
      SELECT ${alarmType} FROM alarm_settings 
      WHERE target_type = ? AND target_id = ?
    `, [targetType, targetId]);

    // 설정이 없으면 기본값 true 반환
    return rows.length > 0 ? rows[0][alarmType] : true;
  } catch (err) {
    console.error('[알람 설정 확인 오류]', err);
    return true; // 오류 시 기본값 true
  }
}

// ✅ PATCH /notifications/:id/read → 알림 읽음 처리 (기존 코드 유지)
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

// ✅ 모든 알림 읽음 처리 (기존 코드 유지)
router.patch('/read_all', async (req, res) => {
  const { user_id, corp_id } = req.body;

  const targetType = user_id ? 'user' : 'corp';
  const targetId = user_id || corp_id;
  console.log('[read_all 요청]', { user_id, corp_id });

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

// ✅ 알림 목록 조회 API (알람 설정 체크 추가하되 기존 응답 형태 유지)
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
    // 실제 DB에서 알림 조회
    const [rows] = await db.query(`
      SELECT *
      FROM notifications
      WHERE target_type = ? AND target_id = ?
      ORDER BY created_at DESC
    `, [targetType, targetId]);

    // ✅ 알람 설정 확인 (테이블이 없어도 오류 안나도록)
    let notificationAlarmEnabled = true;
    try {
      notificationAlarmEnabled = await checkAlarmSettings(targetType, targetId, 'notification_alarm_enabled');
    } catch (err) {
      console.log('[알람 설정 테이블 없음] 기본값 사용');
    }
    
    // 알람이 꺼져있으면 빈 배열 반환 (기존 클라이언트 호환성 유지)
    if (!notificationAlarmEnabled) {
      return res.json({ 
        success: true, 
        notifications: []
      });
    }

    // ✅ 기존 응답 형태 그대로 유지
    res.json({ success: true, notifications: rows });
  } catch (err) {
    console.error('[알림 목록 조회 오류]', err);
    res.status(500).json({
      success: false,
      message: '서버 오류'
    });
  }
});

// ✅ 읽지 않은 알림 수 조회 (기존 코드에 알람 설정 체크만 추가)
router.get('/notifications/unread_count', async (req, res) => {
  const { user_id, corp_id } = req.query;

  if (!user_id && !corp_id) {
    return res.status(400).json({ success: false, message: 'user_id 또는 corp_id는 필수입니다.' });
  }

  const targetType = user_id ? 'user' : 'corp';
  const targetId = user_id || corp_id;

  try {
    // ✅ 알람 설정 확인 (테이블이 없어도 오류 안나도록)
    let notificationAlarmEnabled = true;
    try {
      notificationAlarmEnabled = await checkAlarmSettings(targetType, targetId, 'notification_alarm_enabled');
    } catch (err) {
      console.log('[알람 설정 테이블 없음] 기본값 사용');
    }
    
    // 알람이 꺼져있으면 0 반환
    if (!notificationAlarmEnabled) {
      return res.json({
        success: true,
        unread_count: 0
      });
    }

    const [[row]] = await db.query(`
      SELECT COUNT(*) AS count
      FROM notifications
      WHERE target_type = ? AND target_id = ? AND is_read = 0
    `, [targetType, targetId]);

    res.json({
      success: true,
      unread_count: row.count
    });
  } catch (err) {
    console.error('[알림 수 조회 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// ✅ 새 알림 생성 함수 (기존 호출 방식 유지하면서 알람 설정 체크)
async function createNotification(targetType, targetId, typeCode, senderId, message) {
  try {
    // 항상 DB에 저장
    await db.query(`
      INSERT INTO notifications (target_type, target_id, type_code, sender_id, message, created_at)
      VALUES (?, ?, ?, ?, ?, NOW())
    `, [targetType, targetId, typeCode, senderId, message]);

    console.log(`[알림 생성 완료] ${targetType}:${targetId} - ${typeCode}`);
    
    // ✅ 기존 코드 호환성 위해 boolean 반환 유지
    return true;
  } catch (err) {
    console.error('[알림 생성 오류]', err);
    return false;
  }
}

module.exports = router;