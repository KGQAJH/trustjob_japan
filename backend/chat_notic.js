const express = require('express');
const router = express.Router();
const db = require('./db');

// GET /chat_notice/list?roomId=123&targetType=user
router.get('/list', async (req, res) => {
  const { roomId, targetType } = req.query;
  if (!roomId || !targetType) {
    return res.status(400).json({ success: false, message: 'roomId, targetType 필수' });
  }

  try {
    const [notices] = await db.query(`
      SELECT 
        cnt.id,
        cnt.type_code,
        cnt.created_at,
        ntype.default_message AS message,
        ntype.background_color,
        ntype.text_color,
        ntype.priority
      FROM chat_notice cnt
      JOIN chat_notice_type ntype
        ON cnt.type_code = ntype.type_code
      WHERE cnt.chat_room_id = ? 
        AND (cnt.target_type = ? OR ntype.target = 'all')
      ORDER BY ntype.priority ASC, cnt.created_at DESC
    `, [roomId, targetType]);

    return res.json({ success: true, data: notices });
  } catch (err) {
    console.error('🔴 chat_notice/list 오류:', err);
    return res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;
