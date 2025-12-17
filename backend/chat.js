// chat.js
const express = require('express');
const router = express.Router();
const db = require('./db');
const { sendNotification } = require('./utils/notify');  // 이제 이 줄이 작동할 것입니다
const dayjs = require('dayjs');
const utc = require('dayjs/plugin/utc');
const tz = require('dayjs/plugin/timezone');
dayjs.extend(utc);
dayjs.extend(tz);


// ✅ 채팅방 생성 요청 (기업 측에서 유저 찜 + 지원 완료 상태일 때만 허용)
router.post('/chat_rooms', async (req, res) => {
  const { userId, corpId, jobPostId, roomType = 'general' } = req.body;

  try {
    // 양방향 찜 여부 확인
    const [applied] = await db.query(
      'SELECT 1 FROM favorites WHERE user_id = ? AND corp_id = ?',
      [userId, corpId]
    );
    const [bookmarked] = await db.query(
      'SELECT 1 FROM favorites_corp WHERE corp_id = ? AND user_id = ?',
      [corpId, userId]
    );

    if (!applied.length || !bookmarked.length) {
      return res.status(403).json({ message: '채팅 조건이 충족되지 않았습니다.' });
    }

    // 기존 채팅방 존재 여부 (room_type과 job_post_id 포함)
    const [existingRoom] = await db.query(
      'SELECT * FROM chat_rooms WHERE corp_id = ? AND user_id = ? AND room_type = ? AND (job_post_id = ? OR (job_post_id IS NULL AND ? IS NULL))',
      [corpId, userId, roomType, jobPostId, jobPostId]
    );

    if (existingRoom.length) {
      const roomId = existingRoom[0].id;

      // ✅ 기존 채팅방의 퇴장 상태를 리셋 (재활성화)
      const nowKST = dayjs().tz('Asia/Seoul').format('YYYY-MM-DD HH:mm:ss');
      await db.query(`
        UPDATE chat_room_status
        SET has_exited = 0, last_read_at = ?
        WHERE room_id = ?
      `, [nowKST, roomId]);
      console.log('[채팅방 재활성화] roomId:', roomId);

      return res.json({ success: true, roomId: roomId, reactivated: true });
    }

    // 채팅방 생성 (job_post_id와 room_type 포함)
    const [result] = await db.query(
      'INSERT INTO chat_rooms (corp_id, user_id, job_post_id, room_type, created_by_corp) VALUES (?, ?, ?, ?, true)',
      [corpId, userId, jobPostId, roomType]
    );
    const roomId = result.insertId;

    // ✅ chat_room_status 테이블 초기화
    const nowKST = dayjs().tz('Asia/Seoul').format('YYYY-MM-DD HH:mm:ss');
    await db.query(`
      INSERT INTO chat_room_status (room_id, user_type, user_id, is_online, has_exited, last_read_at)
      VALUES 
      (?, 'user', ?, 0, 0, ?),
      (?, 'corp', ?, 0, 0, ?)
    `, [roomId, userId, nowKST, roomId, corpId, nowKST]);

    // ✅ 자동 공지 연결 (type_code = 'all_time')
    await db.query(
      'INSERT INTO chat_notice (chat_room_id, type_code, target_type) VALUES (?, ?, ?)',
      [roomId, 'all_time', 'all']
    );

    // 이름 조회
    const [[corp]] = await db.query('SELECT corp_name FROM company WHERE corp_id = ?', [corpId]);
    const [[user]] = await db.query('SELECT name FROM users WHERE id = ?', [userId]);
    const corpName = corp?.corp_name || '기업';
    const userName = user?.name || '유저';

    // ✅ 알림: 유저에게
    await sendNotification({
      typeCode: 'chat_start',
      targetType: 'user',
      targetId: userId,
      senderType: 'corp',
      senderId: corpId,
      variables: { corp: corpName },
      linkUrl: `/chat_detail?corp_id=${corpId}&user_id=${userId}`
    });

    // ✅ 알림: 기업에게
    await sendNotification({
      typeCode: 'chat_start',
      targetType: 'corp',
      targetId: corpId,
      senderType: 'user',
      senderId: userId,
      variables: { user: userName },
      linkUrl: `/chat_detail?corp_id=${corpId}&user_id=${userId}`
    });

    res.json({ success: true, roomId });
  } catch (err) {
    console.error('[채팅방 생성 오류]', err);
    res.status(500).json({ message: '서버 오류' });
  }
});

// ✅ 메시지 전송 (퇴장 상태 체크 추가)
router.post('/chat_messages', async (req, res) => {
  const { roomId, senderType, message } = req.body;
  
  try {
    // ✅ 퇴장 상태 체크
    const [exitStatus] = await db.query(`
      SELECT user_type, has_exited 
      FROM chat_room_status 
      WHERE room_id = ? AND has_exited = 1
    `, [roomId]);

    if (exitStatus.length > 0) {
      return res.status(403).json({ 
        success: false, 
        message: '퇴장한 채팅방에는 메시지를 보낼 수 없습니다.' 
      });
    }

    // UTC 시간으로 저장 (국제 표준)
    const nowUTC = dayjs().utc().format('YYYY-MM-DD HH:mm:ss');
    const [result] = await db.query(
      'INSERT INTO chat_messages (room_id, sender_type, message, created_at) VALUES (?, ?, ?, ?)',
      [roomId, senderType, message, nowUTC]
    );
    res.json({ success: true, messageId: result.insertId });
  } catch (err) {
    console.error('[메시지 전송 오류]', err);
    res.status(500).json({ message: '서버 오류' });
  }
});

// ✅ 메시지 불러오기
router.get('/chat_messages', async (req, res) => {
  const roomId = req.query.roomId;
  try {
    const [rows] = await db.query(
      `SELECT id, room_id, sender_type, message, is_read AS \`read\`, created_at
      FROM chat_messages
      WHERE room_id = ?
      ORDER BY created_at ASC
      LIMIT 100`,
      [roomId]
    );
    res.json(rows);
  } catch (err) {
    console.error('[채팅 메시지 불러오기 오류]', err);
    res.status(500).json({ message: '서버 오류' });
  }
});

// ✅ 채팅방 목록 (기업용)
router.get('/chat_rooms', async (req, res) => {
  const { corpId, userId } = req.query;
  try {
    let query = `SELECT r.*,
              u.name as user_name,
              c.business_name as corp_name,
              (SELECT message FROM chat_messages m WHERE m.room_id = r.id ORDER BY created_at DESC LIMIT 1) AS last_message,
              (SELECT created_at FROM chat_messages m WHERE m.room_id = r.id ORDER BY created_at DESC LIMIT 1) AS last_time,
              (SELECT COUNT(*) FROM chat_messages m
               WHERE m.room_id = r.id AND m.sender_type = 'user' AND m.is_read = 0) AS unread_count
       FROM chat_rooms r
       LEFT JOIN users u ON r.user_id = u.id
       LEFT JOIN company c ON r.corp_id = c.id
       WHERE r.corp_id = ?`;

    const params = [corpId];

    // userId가 제공된 경우 특정 채팅방만 조회
    if (userId) {
      query += ` AND r.user_id = ?`;
      params.push(userId);
    } else {
      // userId가 없으면 퇴장하지 않은 모든 채팅방 조회
      query += ` AND NOT EXISTS (
           SELECT 1 FROM chat_room_status s
           WHERE s.room_id = r.id AND s.user_type = 'corp' AND s.has_exited = 1
         )`;
    }

    const [rooms] = await db.query(query, params);
    res.json({ success: true, chatRooms: rooms });
  } catch (err) {
    console.error('[채팅방 목록 오류]', err);
    res.status(500).json({ message: '서버 오류' });
  }
});

// ✅ 메시지 읽음 처리 (향상된 버전)
router.patch('/chat_messages/mark_read', async (req, res) => {
  const { roomId, readerType } = req.body;

  if (!roomId || !readerType) {
    return res.status(400).json({ success: false, message: 'roomId와 readerType이 필요합니다.' });
  }

  try {
    // ✅ 퇴장 상태 확인
    const [exitStatus] = await db.query(`
      SELECT has_exited FROM chat_room_status 
      WHERE room_id = ? AND user_type = ? AND has_exited = 1
    `, [roomId, readerType]);

    if (exitStatus.length > 0) {
      return res.status(403).json({ 
        success: false, 
        message: '퇴장한 채팅방의 메시지는 읽음 처리할 수 없습니다.' 
      });
    }

    // ✅ 상대방이 보낸 안읽은 메시지만 읽음 처리
    const [result] = await db.query(`
      UPDATE chat_messages
      SET is_read = 1
      WHERE room_id = ? 
        AND sender_type != ? 
        AND is_read = 0
    `, [roomId, readerType]);

    // ✅ last_read_at 업데이트
    const nowKST = dayjs().tz('Asia/Seoul').format('YYYY-MM-DD HH:mm:ss');
    await db.query(`
      UPDATE chat_room_status
      SET last_read_at = ?
      WHERE room_id = ? AND user_type = ?
    `, [nowKST, roomId, readerType]);

    res.json({
      success: true,
      updatedCount: result.affectedRows,
      message: `${result.affectedRows}개의 메시지가 읽음 처리되었습니다.`
    });
  } catch (err) {
    console.error('[메시지 읽음 처리 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;