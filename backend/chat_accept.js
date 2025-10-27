// chat_accept.js
const express = require('express');
const router = express.Router();
const db = require('./db');
const { sendNotification } = require('./utils/notify');

// ✅ 유저가 채팅을 수락 → 채팅방 생성 및 알림 전송
router.post('/accept-invite', async (req, res) => {
  const { corp_id, user_id } = req.body;

  if (!corp_id || !user_id) {
    return res.status(400).json({ success: false, message: 'corp_id, user_id는 필수입니다.' });
  }

  try {
    // 양방향 찜 여부 확인
    const [applied] = await db.query(
      'SELECT 1 FROM favorites WHERE user_id = ? AND corp_id = ?',
      [user_id, corp_id]
    );
    const [bookmarked] = await db.query(
      'SELECT 1 FROM favorites_corp WHERE corp_id = ? AND user_id = ?',
      [corp_id, user_id]
    );

    if (!applied.length || !bookmarked.length) {
      return res.status(403).json({
        success: false,
        message: '채팅 조건이 충족되지 않았습니다.',
      });
    }

    // 기존 채팅방 확인 (매칭 기반 채팅방만)
    const [existingRoom] = await db.query(
      'SELECT id FROM chat_rooms WHERE corp_id = ? AND user_id = ? AND job_post_id IS NULL',
      [corp_id, user_id]
    );
    if (existingRoom.length > 0) {
      return res.json({ success: true, message: '이미 채팅방이 존재합니다.', room_id: existingRoom[0].id });
    }

    // 채팅방 생성
    const [roomResult] = await db.query(
      'INSERT INTO chat_rooms (corp_id, user_id, job_post_id, created_at) VALUES (?, ?, NULL, NOW())',
      [corp_id, user_id]
    );
    const room_id = roomResult.insertId;

    // ✅ chat_room_status 테이블 초기화 (양쪽 모두 퇴장하지 않은 상태로)
    await db.query(`
      INSERT INTO chat_room_status (room_id, user_type, user_id, is_online, has_exited, last_read_at)
      VALUES 
      (?, 'user', ?, 0, 0, NOW()),
      (?, 'corp', ?, 0, 0, NOW())
    `, [room_id, user_id, room_id, corp_id]);

    // 유저명 / 기업명 조회
    const [[user]] = await db.query('SELECT name FROM users WHERE id = ?', [user_id]);
    const [[corp]] = await db.query('SELECT corp_name FROM company WHERE corp_id = ?', [corp_id]);
    const userName = user?.name || '유저';
    const corpName = corp?.corp_name || '기업';

    // ✅ 자동 공지 연결 (환영 메시지)
    await db.query(
      'INSERT INTO chat_notice (chat_room_id, type_code, target_type) VALUES (?, ?, ?)',
      [room_id, 'greeting', 'all']
    );

    // ✅ 알림 전송 (기업 → 유저)
    await sendNotification({
      typeCode: 'chat_start',
      targetType: 'user',
      targetId: user_id,
      senderType: 'corp',
      senderId: corp_id,
      variables: { corp: corpName },
      linkUrl: `/chat_detail?corp_id=${corp_id}&user_id=${user_id}`
    });

    // ✅ 알림 전송 (유저 → 기업)
    await sendNotification({
      typeCode: 'chat_start',
      targetType: 'corp',
      targetId: corp_id,
      senderType: 'user',
      senderId: user_id,
      variables: { user: userName },
      linkUrl: `/chat_detail?corp_id=${corp_id}&user_id=${user_id}`
    });

    res.status(200).json({
      success: true,
      message: '채팅방이 생성되고 알림이 전송되었습니다.',
      room_id,
    });
  } catch (err) {
    console.error('[채팅 수락 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;