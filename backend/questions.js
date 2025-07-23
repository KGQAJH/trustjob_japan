const express = require('express');
const router  = express.Router();
const pool    = require('./db');   // ↔ 기존 db 연결 모듈

// POST /inquiry
router.post('/', async (req, res) => {
  const { userId, message } = req.body;
  if (!userId || !message || message.length > 200) {
    return res.status(400).json({ success: false, message: 'Invalid data' });
  }
  try {
    await pool.query(
      'INSERT INTO questions (user_id, message) VALUES (?, ?)',
      [userId, message]
    );
    res.json({ success: true });
  } catch (err) {
    console.error(err);
    res.status(500).json({ success: false, message: 'DB error' });
  }
});

module.exports = router;
