// chat.js
const express = require('express');
const router = express.Router();
const db = require('./db');
const { sendNotification } = require('./utils/notify');

// ✅ 채팅방 생성 요청 (기업 측에서 유저 찜 + 지원 완료 상태일 때만 허용)
router.post('/chat_rooms', async (req, res) => {
  const { userId, corpId } = req.body;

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

    // 기존 채팅방 존재 여부
    const [existingRoom] = await db.query(
      'SELECT * FROM chat_rooms WHERE corp_id = ? AND user_id = ?',
      [corpId, userId]
    );

    if (existingRoom.length) {
      return res.json({ success: true, roomId: existingRoom[0].id });
    }

    // 채팅방 생성
    const [result] = await db.query(
      'INSERT INTO chat_rooms (corp_id, user_id, created_by_corp) VALUES (?, ?, true)',
      [corpId, userId]
    );
    const roomId = result.insertId;

    // ✅ 자동 공지 연결 (type_code = 'greeting')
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

// ✅ 메시지 전송
router.post('/chat_messages', async (req, res) => {
  const { roomId, senderType, message } = req.body;
  try {
    const [result] = await db.query(
      'INSERT INTO chat_messages (room_id, sender_type, message) VALUES (?, ?, ?)',
      [roomId, senderType, message]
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
  const corpId = req.query.corpId;
  try {
    const [rooms] = await db.query(
      `SELECT r.*, 
              (SELECT message FROM chat_messages m WHERE m.room_id = r.id ORDER BY created_at DESC LIMIT 1) AS last_message,
              (SELECT created_at FROM chat_messages m WHERE m.room_id = r.id ORDER BY created_at DESC LIMIT 1) AS last_time
       FROM chat_rooms r WHERE r.corp_id = ?`,
      [corpId]
    );
    res.json(rooms);
  } catch (err) {
    console.error('[채팅방 목록 오류]', err);
    res.status(500).json({ message: '서버 오류' });
  }
});

// ✅ 메시지 읽음 처리 (상대방이 보낸 메시지 중 안읽은 것만)
router.patch('/chat_messages/mark_read', async (req, res) => {
  const { roomId, readerType } = req.body;

  if (!roomId || !readerType) {
    return res.status(400).json({ success: false, message: 'roomId와 readerType이 필요합니다.' });
  }

  try {
    const [result] = await db.query(
      `UPDATE chat_messages
       SET is_read = 1
       WHERE room_id = ? AND sender_type != ? AND is_read = 0`,
      [roomId, readerType]
    );

    res.json({
      success: true,
      updatedCount: result.affectedRows
    });
  } catch (err) {
    console.error('[메시지 읽음 처리 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});


module.exports = router;