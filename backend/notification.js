// routes/notification.js - FCM 연동된 알림 시스템
const express = require('express');
const router = express.Router();
const db = require('./db');
const { checkAlarmSettings, createAndSendNotification } = require('./fcm_utils');
const { sendNotification } = require('./utils/notify');

// ✅ POST /notifications/send - 지원 알림 전송 API
router.post('/send', async (req, res) => {
  try {
    const { typeCode, targetType, targetId, senderType, senderId, variables, linkUrl } = req.body;
    
    console.log('🔔 [알림 전송 요청]', { typeCode, targetType, targetId, senderType, senderId, variables });
    
    // 필수 파라미터 검증
    if (!typeCode || !targetType || !targetId || !senderType || !senderId) {
      return res.status(400).json({
        success: false,
        message: '필수 파라미터가 누락되었습니다.'
      });
    }
    
    // sendNotification 함수 호출
    await sendNotification({
      typeCode,
      targetType,
      targetId,
      senderType,
      senderId,
      variables: variables || {},
      linkUrl
    });
    
    console.log('🔔 [알림 전송 성공]', { typeCode, targetType, targetId });
    
    res.json({
      success: true,
      message: '알림이 전송되었습니다.'
    });
    
  } catch (error) {
    console.error('🔔 [알림 전송 오류]', error);
    res.status(500).json({
      success: false,
      message: '알림 전송 중 오류가 발생했습니다.'
    });
  }
});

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

// 🔥 새로운 알림 생성 API (FCM 포함)
router.post('/create', async (req, res) => {
  const { target_type, target_id, type_code, sender_id, message, link_url, fcm_title } = req.body;

  if (!target_type || !target_id || !type_code || !message) {
    return res.status(400).json({
      success: false,
      message: 'target_type, target_id, type_code, message는 필수입니다.'
    });
  }

  try {
    const result = await createAndSendNotification(
      target_type, 
      target_id, 
      type_code, 
      sender_id, 
      message, 
      link_url, 
      fcm_title
    );

    if (result.success) {
      res.json({
        success: true,
        notification_id: result.notificationId,
        fcm_sent: result.fcmSent,
        message: '알림이 생성되었습니다.'
      });
    } else {
      res.status(500).json({
        success: false,
        message: result.error || '알림 생성 실패'
      });
    }
  } catch (err) {
    console.error('[알림 생성 API 오류]', err);
    res.status(500).json({
      success: false,
      message: '서버 오류'
    });
  }
});

// ✅ 기존 호환성을 위한 createNotification 함수 (FCM 포함으로 업그레이드)
async function createNotification(targetType, targetId, typeCode, senderId, message, linkUrl = null) {
  try {
    const result = await createAndSendNotification(
      targetType, 
      targetId, 
      typeCode, 
      senderId, 
      message, 
      linkUrl
    );

    console.log(`[알림 생성 완료] ${targetType}:${targetId} - ${typeCode}, FCM: ${result.fcmSent}`);
    return result.success;
  } catch (err) {
    console.error('[알림 생성 오류]', err);
    return false;
  }
}

// ✅ 기존 코드 호환성을 위해 export
module.exports = router;
module.exports.createNotification = createNotification;