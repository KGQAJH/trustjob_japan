// utils/notify.js
const db = require('../db');
const dayjs = require('dayjs');
const utc = require('dayjs/plugin/utc');
const tz = require('dayjs/plugin/timezone');
dayjs.extend(utc);
dayjs.extend(tz);

// ❌ sendPush 제거됨 (FCM 제외)

async function sendNotification({
  typeCode,
  targetType,   // 'user' 또는 'corp'
  targetId,
  senderType,
  senderId,
  variables = {},
  linkUrl = null
}) {
  console.log(`🔔 [sendNotification 시작] ${typeCode} → ${targetType}:${targetId}, sender:${senderType}:${senderId}`);
  try {
    // 1. 알림 유형 조회
    const [[typeRow]] = await db.query(`
      SELECT default_message, send_fcm 
      FROM notification_type 
      WHERE type_code = ? AND (target = ? OR target = 'all')
      LIMIT 1
    `, [typeCode, targetType]);

    if (!typeRow) {
      console.error(`❌ [알림 타입 없음] type_code: ${typeCode}, target: ${targetType} - notification_type 테이블에 등록되지 않음`);
      return;
    }
    
    console.log(`✅ [알림 타입 찾음] type_code: ${typeCode}, message: ${typeRow.default_message}, send_fcm: ${typeRow.send_fcm}`);

    // 2. 메시지 템플릿 치환
    let message = typeRow.default_message;
    for (const [key, val] of Object.entries(variables)) {
      const regex = new RegExp(`\\{${key}\\}`, 'g');
      message = message.replace(regex, val || '');
    }
    console.log(`📝 [메시지 생성] 원본: ${typeRow.default_message}, 치환 후: ${message}`);
    
    // job_post_id 추출 (variables에서)
    const jobPostId = variables.job_post_id || null;
    
    // 채팅방 정보 추출 (variables에서)
    const chatRoomId = variables.chatRoomId || null;
    const chatUserId = variables.chatUserId || null;
    const chatCorpId = variables.chatCorpId || null;

    const nowKST = dayjs().tz('Asia/Seoul').format('YYYY-MM-DD HH:mm:ss');

    // 3. 알림 저장 (in-app만)
    // job_post_id가 있는 경우 게시물별로 중복 체크
    let existing = null;
    if (variables.job_post_id) {
      const [[result]] = await db.query(`
        SELECT id FROM notifications
        WHERE target_type = ? AND target_id = ?
          AND sender_type = ? AND sender_id = ?
          AND type_code = ? AND job_post_id = ?
      `, [targetType, targetId, senderType, senderId, typeCode, variables.job_post_id]);
      existing = result;
    } else {
      const [[result]] = await db.query(`
        SELECT id FROM notifications
        WHERE target_type = ? AND target_id = ?
          AND sender_type = ? AND sender_id = ?
          AND type_code = ?
      `, [targetType, targetId, senderType, senderId, typeCode]);
      existing = result;
    }

  if (existing) {
    console.log(`[SKIP] 중복된 알림 존재 → ${typeCode} to ${targetType}:${targetId}, job_post_id:${variables.job_post_id}, sender:${senderType}:${senderId}, existing_id:${existing.id}`);
  } else {
    console.log(`[NEW] 새 알림 생성 → ${typeCode} to ${targetType}:${targetId}, job_post_id:${variables.job_post_id}, sender:${senderType}:${senderId}`);
    // job_post_id와 채팅방 정보 컬럼이 있는지 확인하고 적절한 쿼리 실행
    try {
      await db.query(`
        INSERT INTO notifications 
        (target_type, target_id, sender_type, sender_id, type_code, message, link_url, job_post_id, chat_room_id, chat_user_id, chat_corp_id, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      `, [
          targetType,
          targetId,
          senderType,
          senderId,
          typeCode,
          message,
          linkUrl,
          jobPostId,
          chatRoomId,
          chatUserId,
          chatCorpId,
          nowKST
        ]);
    } catch (err) {
      // job_post_id 또는 채팅방 정보 컬럼이 없는 경우 기존 방식으로 저장
      if (err.code === 'ER_BAD_FIELD_ERROR' && (err.sqlMessage.includes('job_post_id') || err.sqlMessage.includes('chat_room_id'))) {
        console.log('[알림 저장] job_post_id 또는 채팅방 정보 컬럼이 없어서 기존 방식으로 저장');
        await db.query(`
          INSERT INTO notifications 
          (target_type, target_id, sender_type, sender_id, type_code, message, link_url, created_at)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        `, [
            targetType,
            targetId,
            senderType,
            senderId,
            typeCode,
            message,
            linkUrl,
            nowKST
          ]);
      } else {
        throw err;
      }
    }
    }

    // ✅ FCM 전송 활성화 (비동기 처리 - await 제거)
    if (typeRow.send_fcm) {
      const { createAndSendNotification } = require('../fcm_utils');

      // 비동기로 FCM 전송 (응답 대기하지 않음)
      createAndSendNotification(
        targetType,
        targetId,
        typeCode,
        senderId,
        message,
        linkUrl
      ).then(result => {
        if (result.success) {
          console.log(`[FCM 전송 완료] '${message}' → ${targetType}:${targetId}, FCM: ${result.fcmSent}`);
        } else {
          console.error(`[FCM 전송 실패] '${message}' → ${targetType}:${targetId}, 오류: ${result.error}`);
        }
      }).catch(fcmError => {
        console.error(`[FCM 전송 오류] '${message}' → ${targetType}:${targetId}`, fcmError);
      });
    }

  } catch (err) {
    console.error('[알림 전송 오류]', err);
  }
}

module.exports = { sendNotification };
