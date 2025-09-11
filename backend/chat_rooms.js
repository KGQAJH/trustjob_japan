const express = require('express');
const router = express.Router();
const db = require('./db');

// ✅ 알람 설정 확인 함수 (임시로 여기에 추가)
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

// ✅ 기업 ID로 채팅방 조회 (기존 응답 형태 유지하면서 알람 설정 체크)
router.get('/', async (req, res) => {
  const { corpId } = req.query;

  if (!corpId) {
    return res.status(400).json({ success: false, message: 'corpId는 필수입니다.' });
  }

  try {
    const [rows] = await db.query(`
      SELECT 
        cr.*, 
        u.name AS user_name, 
        c.business_name AS corp_name,
        (
          SELECT MAX(cm.created_at)
          FROM chat_messages cm
          WHERE cm.room_id = cr.id
        ) AS updated_at,
        (
          SELECT message
          FROM chat_messages cm
          WHERE cm.room_id = cr.id
          ORDER BY created_at DESC
          LIMIT 1
        ) AS last_message,
        (
          SELECT COUNT(*) 
          FROM chat_messages cm
          WHERE cm.room_id = cr.id AND cm.sender_type = 'user' AND cm.is_read = 0
        ) AS unread_count
      FROM chat_rooms cr
      LEFT JOIN users u ON u.id = cr.user_id
      LEFT JOIN company c ON c.id = cr.corp_id
      WHERE cr.corp_id = ?
        AND NOT EXISTS (
          SELECT 1 FROM chat_room_status s
          WHERE s.room_id = cr.id AND s.user_type = 'corp' AND s.has_exited = 1
        )
      ORDER BY updated_at DESC, cr.created_at DESC
    `, [corpId]);

    // ✅ 알람 설정 확인 (테이블이 없어도 오류 안나도록)
    let chatAlarmEnabled = true;
    try {
      chatAlarmEnabled = await checkAlarmSettings('corp', corpId, 'chat_alarm_enabled');
    } catch (err) {
      console.log('[알람 설정 테이블 없음] 기본값 사용');
    }

    // ✅ 기존 응답 형태 유지하면서 알람 OFF시에만 unread_count 조정
    const processedRows = rows.map(row => ({
      ...row,
      unread_count: chatAlarmEnabled ? row.unread_count : 0
    }));

    res.json({ success: true, chatRooms: processedRows });
  } catch (err) {
    console.error('[GET /chat_rooms] 오류:', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// ✅ 유저 ID로 채팅방 조회 (기존 응답 형태 유지하면서 알람 설정 체크)
router.get('/user', async (req, res) => {
  const { userId } = req.query;

  if (!userId) {
    return res.status(400).json({ success: false, message: 'userId는 필수입니다.' });
  }

  try {
    const [rows] = await db.query(`
      SELECT 
        cr.*, 
        u.name AS user_name,
        c.business_name AS corp_name,
        (
          SELECT MAX(cm.created_at)
          FROM chat_messages cm
          WHERE cm.room_id = cr.id
        ) AS updated_at,
        (
          SELECT message
          FROM chat_messages cm
          WHERE cm.room_id = cr.id
          ORDER BY created_at DESC
          LIMIT 1
        ) AS last_message,
        (
          SELECT COUNT(*) 
          FROM chat_messages cm
          WHERE cm.room_id = cr.id AND cm.sender_type = 'corp' AND cm.is_read = 0
        ) AS unread_count
      FROM chat_rooms cr
      LEFT JOIN users u ON u.id = cr.user_id
      LEFT JOIN company c ON c.id = cr.corp_id
      WHERE cr.user_id = ?
        AND NOT EXISTS (
          SELECT 1 FROM chat_room_status s
          WHERE s.room_id = cr.id AND s.user_type = 'user' AND s.has_exited = 1
        )
      ORDER BY updated_at DESC, cr.created_at DESC
    `, [userId]);

    // ✅ 알람 설정 확인 (테이블이 없어도 오류 안나도록)
    let chatAlarmEnabled = true;
    try {
      chatAlarmEnabled = await checkAlarmSettings('user', userId, 'chat_alarm_enabled');
    } catch (err) {
      console.log('[알람 설정 테이블 없음] 기본값 사용');
    }

    // ✅ 기존 응답 형태 유지하면서 알람 OFF시에만 unread_count 조정
    const processedRows = rows.map(row => ({
      ...row,
      unread_count: chatAlarmEnabled ? row.unread_count : 0
    }));

    res.json({ success: true, chatRooms: processedRows });
  } catch (err) {
    console.error('[GET /chat_rooms/user] 오류:', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// ✅ 채팅방 나가기 (기존 코드 그대로 유지)
router.post('/leave', async (req, res) => {
  const { roomId, userType, userId, corpId } = req.body;

  if (!roomId || !userType || (!userId && !corpId)) {
    return res.status(400).json({ message: 'roomId, userType, userId 또는 corpId는 필수입니다.' });
  }

  const targetId = userType === 'user' ? userId : corpId;
  const linkUrl = `/chat_detail?corp_id=${corpId}&user_id=${userId}`;

  try {
    // first_exit_type 기록
    const [[room]] = await db.query(`SELECT first_exit_type FROM chat_rooms WHERE id = ?`, [roomId]);
    if (!room.first_exit_type) {
      await db.query(`UPDATE chat_rooms SET first_exit_type = ?, first_exit_at = NOW() WHERE id = ?`, [userType, roomId]);
    }

    // 상태 기록
    await db.query(`
      UPDATE chat_room_status
      SET has_exited = 1, exited_at = NOW()
      WHERE room_id = ? AND user_type = ?
    `, [roomId, userType]);

    // 💬 알림 삭제 조건 분기
    if (userType === 'user') {
      await db.query(`
        DELETE FROM notifications
        WHERE target_type = 'corp' AND target_id = ? AND sender_id = ? AND type_code = 'apply'
      `, [corpId, userId]);

      await db.query(`
        DELETE FROM notifications
        WHERE target_type = 'user' AND target_id = ? AND sender_id = ? AND type_code = 'chat_start'
      `, [userId, corpId]);

      await db.query(`
        DELETE FROM favorites
        WHERE user_id = ? AND corp_id = ?
      `, [userId, corpId]);

    } else {
      await db.query(`
        DELETE FROM notifications
        WHERE target_type = 'user' AND target_id = ? AND sender_id = ? AND type_code = 'like'
      `, [userId, corpId]);

      await db.query(`
        DELETE FROM notifications
        WHERE target_type = 'corp' AND target_id = ? AND sender_id = ? AND type_code = 'chat_start'
      `, [corpId, userId]);

      await db.query(`
        DELETE FROM favorites_corp
        WHERE corp_id = ? AND user_id = ?
      `, [corpId, userId]);
    }

    // ✅ 퇴장 공지 삽입
    const [exists] = await db.query(`
      SELECT 1 FROM chat_notice
      WHERE chat_room_id = ? AND type_code = 'exit' AND target_type = ?
    `, [roomId, userType]);

    if (!exists.length) {
      await db.query(`
        INSERT INTO chat_notice (chat_room_id, type_code, target_type)
        VALUES (?, 'exit', ?)
      `, [roomId, userType]);
    }

    res.json({ success: true, message: '퇴장 처리 및 알림/찜 정리 완료' });
  } catch (err) {
    console.error('[POST /chat_rooms/leave] 오류:', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;