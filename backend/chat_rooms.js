const express = require('express');
const router = express.Router();
const db = require('./db');

// ✅ 기업 ID로 채팅방 조회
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
      ORDER BY updated_at DESC, cr.created_at DESC
    `, [corpId]);

    res.json({ success: true, chatRooms: rows });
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
      LEFT JOIN company c ON c.id = cr.corp_id
      WHERE cr.user_id = ?
      ORDER BY updated_at DESC, cr.created_at DESC
    `, [userId]);

    res.json({ success: true, chatRooms: rows });
  } catch (err) {
    console.error('[GET /chat_rooms/user] 오류:', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});


module.exports = router;
