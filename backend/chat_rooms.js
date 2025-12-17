const express = require('express');
const router = express.Router();
const db = require('./db');
const dayjs = require('dayjs');
const utc = require('dayjs/plugin/utc');
const tz = require('dayjs/plugin/timezone');
dayjs.extend(utc);
dayjs.extend(tz);

// ✅ 알람 설정 확인 함수
async function checkAlarmSettings(targetType, targetId, alarmType) {
  try {
    const [rows] = await db.query(`
      SELECT ${alarmType} FROM alarm_settings 
      WHERE target_type = ? AND target_id = ?
    `, [targetType, targetId]);

    return rows.length > 0 ? rows[0][alarmType] : true;
  } catch (err) {
    console.error('[알람 설정 확인 오류]', err);
    return true;
  }
}

// ✅ 채팅방 상태 확인 API (중복 제거)
router.get('/status', async (req, res) => {
  const { roomId } = req.query;

  if (!roomId) {
    return res.status(400).json({ success: false, message: 'roomId는 필수입니다.' });
  }

  try {
    const [statusRows] = await db.query(`
      SELECT user_type, has_exited 
      FROM chat_room_status 
      WHERE room_id = ? AND has_exited = 1
    `, [roomId]);

    let userExited = false;
    let corpExited = false;

    statusRows.forEach(row => {
      if (row.user_type === 'user') {
        userExited = true;
      } else if (row.user_type === 'corp') {
        corpExited = true;
      }
    });

    res.json({
      success: true,
      userExited,
      corpExited
    });
  } catch (err) {
    console.error('[채팅방 상태 확인 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// ✅ 기업 ID로 채팅방 조회 (userId가 있으면 특정 유저와의 채팅방만 조회)
router.get('/', async (req, res) => {
  const { corpId, userId } = req.query;

  if (!corpId) {
    return res.status(400).json({ success: false, message: 'corpId는 필수입니다.' });
  }

  try {
    // ✅ userId가 제공된 경우 특정 유저와의 채팅방만 조회
    let query = `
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
    `;

    const params = [corpId];

    // ✅ userId가 제공된 경우 해당 유저와의 채팅방만 필터링
    if (userId) {
      query += ` AND cr.user_id = ?`;
      params.push(userId);
    } else {
      // userId가 없으면 퇴장하지 않은 채팅방만 조회
      query += ` AND NOT EXISTS (
          SELECT 1 FROM chat_room_status s
          WHERE s.room_id = cr.id AND s.user_type = 'corp' AND s.has_exited = 1
        )`;
    }

    query += ` ORDER BY updated_at DESC, cr.created_at DESC`;

    const [rows] = await db.query(query, params);

    let chatAlarmEnabled = true;
    try {
      chatAlarmEnabled = await checkAlarmSettings('corp', corpId, 'chat_alarm_enabled');
    } catch (err) {
      console.log('[알람 설정 테이블 없음] 기본값 사용');
    }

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

// ✅ 유저 ID로 채팅방 조회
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

    let chatAlarmEnabled = true;
    try {
      chatAlarmEnabled = await checkAlarmSettings('user', userId, 'chat_alarm_enabled');
    } catch (err) {
      console.log('[알람 설정 테이블 없음] 기본값 사용');
    }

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

// ✅ 채팅방 재활성화 API (퇴장 상태 초기화)
router.post('/reactivate', async (req, res) => {
  const { roomId, userId, corpId } = req.body;

  if (!roomId || (!userId && !corpId)) {
    return res.status(400).json({ success: false, message: 'roomId와 userId 또는 corpId는 필수입니다.' });
  }

  try {
    // 채팅방 존재 확인
    const [[room]] = await db.query(`SELECT id FROM chat_rooms WHERE id = ?`, [roomId]);
    if (!room) {
      return res.status(404).json({ success: false, message: '채팅방을 찾을 수 없습니다.' });
    }

    // 양쪽 퇴장 상태 초기화
    await db.query(`
      UPDATE chat_room_status
      SET has_exited = 0, exited_at = NULL
      WHERE room_id = ?
    `, [roomId]);

    // chat_rooms 테이블의 first_exit 정보도 초기화
    await db.query(`
      UPDATE chat_rooms
      SET first_exit_type = NULL, first_exit_at = NULL
      WHERE id = ?
    `, [roomId]);

    // exit 공지 삭제
    await db.query(`
      DELETE FROM chat_notice
      WHERE chat_room_id = ? AND type_code = 'exit'
    `, [roomId]);

    console.log(`✅ [채팅방 재활성화] roomId: ${roomId}`);
    res.json({ success: true, message: '채팅방이 재활성화되었습니다.' });
  } catch (err) {
    console.error('[POST /chat_rooms/reactivate] 오류:', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// ✅ 채팅방 나가기
router.post('/leave', async (req, res) => {
  const { roomId, userType, userId, corpId } = req.body;

  if (!roomId || !userType || (!userId && !corpId)) {
    return res.status(400).json({ message: 'roomId, userType, userId 또는 corpId는 필수입니다.' });
  }

  const targetId = userType === 'user' ? userId : corpId;

  try {
    // first_exit_type 기록
    const [[room]] = await db.query(`SELECT first_exit_type FROM chat_rooms WHERE id = ?`, [roomId]);
    if (!room.first_exit_type) {
      const nowKST = dayjs().tz('Asia/Seoul').format('YYYY-MM-DD HH:mm:ss');
      await db.query(`UPDATE chat_rooms SET first_exit_type = ?, first_exit_at = ? WHERE id = ?`, [userType, nowKST, roomId]);
    }

    // ✅ chat_room_status 테이블에 퇴장 상태 기록
    const nowKST = dayjs().tz('Asia/Seoul').format('YYYY-MM-DD HH:mm:ss');
    await db.query(`
      INSERT INTO chat_room_status (room_id, user_type, user_id, has_exited, exited_at)
      VALUES (?, ?, ?, 1, ?)
      ON DUPLICATE KEY UPDATE
      has_exited = 1, exited_at = ?
    `, [roomId, userType, targetId, nowKST, nowKST]);

    // ✅ exit 공지 추가 (중복 방지)
    const [existingExitNotice] = await db.query(`
      SELECT 1 FROM chat_notice
      WHERE chat_room_id = ? AND type_code = 'exit' AND target_type = ?
    `, [roomId, userType]);

    if (existingExitNotice.length === 0) {
      await db.query(`
        INSERT INTO chat_notice (chat_room_id, type_code, target_type, created_at)
        VALUES (?, 'exit', ?, ?)
      `, [roomId, userType, nowKST]);
      console.log(`✅ [채팅방 나가기] exit 공지 추가 완료 - roomId: ${roomId}, userType: ${userType}`);
    }

    res.json({ success: true, message: '퇴장 처리 완료' });
  } catch (err) {
    console.error('[POST /chat_rooms/leave] 오류:', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;