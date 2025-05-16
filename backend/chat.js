const express = require('express');
const router = express.Router();
const db = require('./db'); // MySQL 연결 모듈 (mysql2 또는 sequelize 등 사용)
const admin = require('firebase-admin'); // Firebase 초기화 필요

// ✅ 채팅방 생성 (조건 충족 시에만)
router.post('/chat_rooms', async (req, res) => {
  const { userId, corpId } = req.body;
  try {
    // 조건 1: 유저가 기업에 지원했는지 확인
    const [applied] = await db.query(
      'SELECT 1 FROM favorites WHERE user_id = ? AND corp_id = ?',
      [userId, corpId]
    );

    // 조건 2: 기업이 유저를 찜했는지 확인
    const [bookmarked] = await db.query(
      'SELECT 1 FROM favorites_corp WHERE user_id = ? AND corp_id = ?',
      [userId, corpId]
    );

    if (!applied.length || !bookmarked.length) {
      return res.status(403).json({ message: '채팅 조건이 충족되지 않았습니다.' });
    }

    // 채팅방 생성 또는 중복 조회
    const [existingRoom] = await db.query(
      'SELECT * FROM chat_rooms WHERE corp_id = ? AND user_id = ?',
      [corpId, userId]
    );

    if (existingRoom.length) {
      return res.json({ success: true, roomId: existingRoom[0].id });
    }

    const [result] = await db.query(
      'INSERT INTO chat_rooms (corp_id, user_id, created_by_corp) VALUES (?, ?, true)',
      [corpId, userId]
    );

    res.json({ success: true, roomId: result.insertId });
  } catch (err) {
    console.error(err);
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

    // Firebase 알림 전송 (선택)
    // const token = await getOpponentFcmToken(roomId, senderType);
    // await sendPush(token, '새 메시지가 도착했습니다', message);

    res.json({ success: true, messageId: result.insertId });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: '서버 오류' });
  }
});

// ✅ 채팅방별 메시지 불러오기
router.get('/chat_messages', async (req, res) => {
  const roomId = req.query.roomId;
  try {
    const [rows] = await db.query(
      'SELECT * FROM chat_messages WHERE room_id = ? ORDER BY created_at ASC LIMIT 100',
      [roomId]
    );
    res.json(rows);
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: '서버 오류' });
  }
});

// ✅ 기업의 채팅방 목록 가져오기 (최근 메시지 포함)
router.get('/chat_rooms', async (req, res) => {
  const corpId = req.query.corpId;
  try {
    const [rooms] = await db.query(
      `SELECT r.*, 
              (SELECT message FROM chat_messages m 
               WHERE m.room_id = r.id 
               ORDER BY created_at DESC LIMIT 1) AS last_message,
              (SELECT created_at FROM chat_messages m 
               WHERE m.room_id = r.id 
               ORDER BY created_at DESC LIMIT 1) AS last_time
       FROM chat_rooms r WHERE r.corp_id = ?`,
      [corpId]
    );
    res.json(rooms);
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: '서버 오류' });
  }
});

module.exports = router;
