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
  try {
    // 1. 알림 유형 조회
    const [[typeRow]] = await db.query(`
      SELECT default_message, send_fcm 
      FROM notification_type 
      WHERE type_code = ? AND (target = ? OR target = 'all')
      LIMIT 1
    `, [typeCode, targetType]);

    if (!typeRow) return;

    // 2. 메시지 템플릿 치환
    let message = typeRow.default_message;
    for (const [key, val] of Object.entries(variables)) {
      message = message.replace(`{${key}}`, val);
    }

    const nowKST = dayjs().tz('Asia/Seoul').format('YYYY-MM-DD HH:mm:ss');

    // 3. 알림 저장 (in-app만)
    const [[existing]] = await db.query(`
    SELECT id FROM notifications
    WHERE target_type = ? AND target_id = ?
      AND sender_type = ? AND sender_id = ?
      AND type_code = ?
  `, [targetType, targetId, senderType, senderId, typeCode]);

  if (existing) {
    console.log(`[SKIP] 중복된 알림 존재 → ${typeCode} to ${targetType}:${targetId}`);
  } else {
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
    }

    // ❌ FCM 전송은 현재 제외
    // console.log(`[FCM 생략됨] '${message}' → ${targetType}:${targetId}`);

  } catch (err) {
    console.error('[알림 전송 오류]', err);
  }
}

module.exports = { sendNotification };
