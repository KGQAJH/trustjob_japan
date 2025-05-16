const express = require('express');
const router = express.Router();
const db = require('./db');

// 유저 전용 채팅방 목록 조회 API
router.get('/user', async (req, res) => {
  const { userId } = req.query;

  if (!userId) {
    return res.status(400).json({ success: false, message: 'userId는 필수입니다.' });
  }

  try {
    const query = `
      SELECT 
        cr.id AS room_id,
        cr.corp_id,
        ci.corp_name,
        cr.created_at
      FROM chat_rooms cr
      JOIN corp_information ci ON cr.corp_id = ci.corp_id
      WHERE cr.user_id = ?
      ORDER BY cr.created_at DESC
    `;

    const [rows] = await db.query(query, [userId]);

    res.status(200).json({
      success: true,
      chatRooms: rows
    });
  } catch (err) {
    console.error('[유저 채팅방 조회 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;
