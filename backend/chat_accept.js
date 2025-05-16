const express = require('express');
const router = express.Router();
const db = require('./db');

// 유저가 채팅 수락 시: 채팅방 생성 및 알림
router.post('/accept-invite', async (req, res) => {
  const { corp_id, user_id } = req.body;

  if (!corp_id || !user_id) {
    return res.status(400).json({ success: false, message: 'corp_id, user_id는 필수입니다.' });
  }

  try {
    // 조건 검사: 유저가 기업에 지원했는지 (favorites)
    const [applied] = await db.query(
      'SELECT 1 FROM favorites WHERE user_id = ? AND corp_id = ?',
      [user_id, corp_id]
    );

    // 조건 검사: 기업이 유저를 찜했는지 (favorites_corp)
    const [bookmarked] = await db.query(
      'SELECT 1 FROM favorites_corp WHERE corp_id = ? AND user_id = ?',
      [corp_id, user_id]
    );

    if (!applied.length || !bookmarked.length) {
      return res.status(403).json({
        success: false,
        message: '채팅 조건이 충족되지 않았습니다. (지원/찜 미일치)',
      });
    }

    // 기존 채팅방 존재 여부 확인
    const checkQuery = `
      SELECT id FROM chat_rooms WHERE corp_id = ? AND user_id = ?
    `;
    const [exist] = await db.query(checkQuery, [corp_id, user_id]);
    if (exist.length > 0) {
      return res.json({ success: true, message: '이미 채팅방이 존재합니다.', room_id: exist[0].id });
    }

    // 채팅방 생성
    const insertRoomQuery = `
      INSERT INTO chat_rooms (corp_id, user_id, created_by_corp, created_at)
      VALUES (?, ?, 0, NOW())
    `;
    const [roomResult] = await db.query(insertRoomQuery, [corp_id, user_id]);
    const room_id = roomResult.insertId;

    // 회사명과 유저명 조회
    const [[corp]] = await db.query(`SELECT corp_name FROM corp_information WHERE corp_id = ?`, [corp_id]);
    const [[user]] = await db.query(`SELECT name FROM users WHERE id = ?`, [user_id]);
    const corpName = corp?.corp_name || '기업';
    const userName = user?.name || '유저';

    // 기업에게 알림 전송
    const notifyCorp = `
      INSERT INTO corp_notifications (corp_id, user_id, message, created_at)
      VALUES (?, ?, ?, NOW())
    `;
    const corpMsg = `[${userName}]님과의 대화가 활성화되었습니다!`;
    await db.query(notifyCorp, [corp_id, user_id, corpMsg]);

    // 유저에게도 알림 전송 (추후 user_notifications 테이블 분리 권장)
    const notifyUser = `
      INSERT INTO corp_notifications (corp_id, user_id, message, created_at)
      VALUES (?, ?, ?, NOW())
    `;
    const userMsg = `[${corpName}]님과의 대화가 활성화되었습니다!`;
    await db.query(notifyUser, [corp_id, user_id, userMsg]);

    res.status(200).json({
      success: true,
      message: '채팅방이 성공적으로 생성되고 알림이 전송되었습니다.',
      room_id
    });
  } catch (err) {
    console.error('[유저 채팅 수락 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;