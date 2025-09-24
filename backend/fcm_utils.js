// fcm_utils.js - FCM 푸시 알림 통합 유틸리티 (fetch 사용)
const db = require('./db');

// 🔥 FCM 설정
const FCM_PROXY_URL = 'https://fcm-proxy-grm5ks25ga-du.a.run.app/send-notification';

/**
 * 알람 설정 확인 함수
 * @param {string} targetType - 'user' 또는 'corp'
 * @param {string} targetId - 사용자 또는 기업 ID
 * @param {string} alarmType - 확인할 알람 타입
 * @returns {boolean} 알람 활성화 여부
 */
async function checkAlarmSettings(targetType, targetId, alarmType) {
  try {
    const [rows] = await db.query(`
      SELECT ${alarmType} FROM alarm_settings 
      WHERE target_type = ? AND target_id = ?
    `, [targetType, targetId]);

    return rows.length > 0 ? rows[0][alarmType] : true;
  } catch (err) {
    console.error('[알람 설정 확인 오류]', err);
    return true; // 오류 시 기본값 true
  }
}

/**
 * FCM 토큰 조회 함수
 * @param {string} targetType - 'user' 또는 'corp'
 * @param {string} targetId - 사용자 또는 기업 ID
 * @returns {Array} FCM 토큰 배열
 */
async function getFCMTokens(targetType, targetId) {
  try {
    const [rows] = await db.query(`
      SELECT token FROM fcm_tokens 
      WHERE target_type = ? AND target_id = ? AND is_active = 1
    `, [targetType, targetId]);

    console.log(`[FCM 토큰 조회] ${targetType}:${targetId} - ${rows.length}개 토큰 발견`);
    return rows.map(row => row.token);
  } catch (err) {
    console.error('[FCM 토큰 조회 오류]', err);
    return [];
  }
}

/**
 * FCM 푸시 알림 전송 함수 - fetch 사용
 * @param {string} token - FCM 토큰
 * @param {string} title - 알림 제목
 * @param {string} body - 알림 내용
 * @param {Object} data - 추가 데이터 (선택)
 * @returns {boolean} 전송 성공 여부
 */
async function sendFCMNotification(token, title, body, data = {}) {
  try {
    const payload = {
      token,
      title,
      body,
      data
    };

    console.log('[FCM 전송 시도]', { token: token.substring(0, 20) + '...', title, body });

    // fetch 사용으로 변경
    const response = await fetch(FCM_PROXY_URL, {
      method: 'POST',
      headers: { 
        'Content-Type': 'application/json',
        'Accept': 'application/json'
      },
      body: JSON.stringify(payload)
    });

    const result = await response.json();

    if (response.ok && result.success) {
      console.log('[FCM 전송 성공]', title);
      return true;
    } else {
      console.error('[FCM 전송 실패]', result.error || result);
      return false;
    }
  } catch (err) {
    console.error('[FCM 전송 오류]', err.message);
    return false;
  }
}

/**
 * 다중 FCM 토큰에 알림 전송
 * @param {Array} tokens - FCM 토큰 배열
 * @param {string} title - 알림 제목
 * @param {string} body - 알림 내용
 * @param {Object} data - 추가 데이터
 * @returns {number} 성공한 전송 수
 */
async function sendMultipleFCMNotifications(tokens, title, body, data = {}) {
  let successCount = 0;
  
  for (const token of tokens) {
    const success = await sendFCMNotification(token, title, body, data);
    if (success) successCount++;
  }
  
  return successCount;
}

/**
 * 통합 알림 처리 함수 (DB 저장 + FCM 전송)
 * @param {string} targetType - 'user' 또는 'corp'
 * @param {string} targetId - 대상 ID
 * @param {string} typeCode - 알림 타입 코드
 * @param {string} senderId - 발신자 ID
 * @param {string} message - 알림 메시지
 * @param {string} linkUrl - 링크 URL (선택)
 * @param {string} fcmTitle - FCM 제목 (선택, 기본값: message 사용)
 * @returns {Object} 처리 결과
 */
async function createAndSendNotification(targetType, targetId, typeCode, senderId, message, linkUrl = null, fcmTitle = null) {
  try {
    // 1️⃣ 알람 설정 확인
    const notificationEnabled = await checkAlarmSettings(targetType, targetId, 'notification_alarm_enabled');
    const pushEnabled = await checkAlarmSettings(targetType, targetId, 'push_alarm_enabled');

    // 2️⃣ DB에 알림 저장 (알람 설정과 관계없이 항상 저장)
    const [result] = await db.query(`
      INSERT INTO notifications (target_type, target_id, type_code, sender_id, message, link_url, created_at)
      VALUES (?, ?, ?, ?, ?, ?, NOW())
    `, [targetType, targetId, typeCode, senderId, message, linkUrl]);

    const notificationId = result.insertId;
    let fcmSent = false;

    // 3️⃣ FCM 푸시 알림 전송 (푸시 알람이 활성화된 경우에만)
    if (pushEnabled) {
      const fcmTokens = await getFCMTokens(targetType, targetId);
      
      if (fcmTokens.length > 0) {
        const title = fcmTitle || '새 알림';
        
        // ✅ 모든 data 값을 string으로 변환
        const data = {
          notification_id: String(notificationId),
          type_code: String(typeCode),
          link_url: String(linkUrl || ''),
          target_type: String(targetType),
          target_id: String(targetId)
        };

        const successCount = await sendMultipleFCMNotifications(fcmTokens, title, message, data);
        fcmSent = successCount > 0;

        // FCM 전송 상태 업데이트
        if (fcmSent) {
          await db.query(`
            UPDATE notifications SET fcm_sent = 1 WHERE id = ?
          `, [notificationId]);
        }

        console.log(`[알림 생성 완료] ${targetType}:${targetId} - ${typeCode}, FCM: ${successCount}/${fcmTokens.length}`);
      }
    }

    return {
      success: true,
      notificationId,
      fcmSent,
      notificationEnabled,
      pushEnabled
    };

  } catch (err) {
    console.error('[통합 알림 처리 오류]', err);
    return { success: false, error: err.message };
  }
}

/**
 * 채팅 알림 전송 함수
 * @param {string} targetType - 'user' 또는 'corp'
 * @param {string} targetId - 대상 ID
 * @param {string} senderName - 발신자 이름
 * @param {string} message - 채팅 메시지
 * @param {string} roomId - 채팅방 ID
 * @returns {boolean} 전송 성공 여부
 */
async function sendChatNotification(targetType, targetId, senderName, message, roomId) {
  try {
    // 채팅 알람 설정 확인
    const chatEnabled = await checkAlarmSettings(targetType, targetId, 'chat_alarm_enabled');
    const pushEnabled = await checkAlarmSettings(targetType, targetId, 'push_alarm_enabled');

    if (!chatEnabled || !pushEnabled) {
      console.log(`[채팅 알림 스킵] ${targetType}:${targetId} - 알람 비활성화`);
      return false;
    }

    // FCM 토큰 조회 및 전송
    const fcmTokens = await getFCMTokens(targetType, targetId);
    
    if (fcmTokens.length === 0) {
      console.log(`[채팅 알림 스킵] ${targetType}:${targetId} - FCM 토큰 없음`);
      return false;
    }

    const title = `${senderName}님의 메시지`;
    const body = message.length > 50 ? message.substring(0, 50) + '...' : message;
    
    // ✅ 모든 data 값을 string으로 변환
    const data = {
      type: 'chat',
      room_id: String(roomId),
      sender_name: String(senderName),
      target_type: String(targetType),
      target_id: String(targetId)
    };

    const successCount = await sendMultipleFCMNotifications(fcmTokens, title, body, data);
    console.log(`[채팅 알림 전송] ${senderName} → ${targetType}:${targetId}, 성공: ${successCount}/${fcmTokens.length}`);
    
    return successCount > 0;

  } catch (err) {
    console.error('[채팅 알림 전송 오류]', err);
    return false;
  }
}

module.exports = {
  checkAlarmSettings,
  getFCMTokens,
  sendFCMNotification,
  sendMultipleFCMNotifications,
  createAndSendNotification,
  sendChatNotification
};