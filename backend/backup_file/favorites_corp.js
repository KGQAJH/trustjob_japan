// favorites.js
const express = require('express');
const router = express.Router();
const pool = require('./db'); // db.js 파일에서 내보낸 MySQL connection pool


// 찜 추가 API
router.post('/', async (req, res) => {
  try {
    const { user_id, corp_id } = req.body;
    console.log(`[POST /favorites_corp] Received request with user_id: ${user_id}, corp_id: ${corp_id}`);
    if (!user_id || !corp_id) {
      console.log('[POST /favorites_corp] Missing user_id or corp_id');
      return res.status(400).json({ error: 'user_id와 corp_id는 필수입니다.' });
    }

    const sql = `
      INSERT INTO favorites_corp (user_id, corp_id)
      VALUES (?, ?)
      ON DUPLICATE KEY UPDATE created_at = CURRENT_TIMESTAMP
    `;
    console.log(`[POST /favorite_corp] Executing SQL: ${sql.trim()} with params: ${user_id}, ${corp_id}`);
    const [result] = await pool.query(sql, [user_id, corp_id]);
    console.log(`[POST /favorites_corp] Query result: ${JSON.stringify(result)}`);
    res.status(200).json({ message: '찜이 저장되었습니다.', favoriteId: result.insertId });
  } catch (error) {
    console.error('[POST /favorites_corp] Error occurred:', error);
    res.status(500).json({ error: '서버 내부 오류가 발생했습니다.' });
  }
});

// 찜 삭제 API
router.delete('/', async (req, res) => {
  try {
    const { user_id, corp_id } = req.body;
    console.log(`[DELETE /favorites_corp] Received request with user_id: ${user_id}, corp_id: ${corp_id}`);
    if (!user_id || !corp_id) {
      console.log('[DELETE /favorites_corp] Missing user_id or corp_id');
      return res.status(400).json({ error: 'user_id와 corp_id는 필수입니다.' });
    }

    const sql = 'DELETE FROM favorites_corp WHERE user_id = ? AND corp_id = ?';
    console.log(`[DELETE /favorites_corp] Executing SQL: ${sql} with params: ${user_id}, ${corp_id}`);
    const [result] = await pool.query(sql, [user_id, corp_id]);
    console.log(`[DELETE /favorites_corp] Query result: ${JSON.stringify(result)}`);
    if (result.affectedRows > 0) {
      res.status(200).json({ message: '찜이 삭제되었습니다.' });
    } else {
      res.status(404).json({ message: '해당 찜 정보를 찾을 수 없습니다.' });
    }
  } catch (error) {
    console.error('[DELETE /favorites_corp] Error occurred:', error);
    res.status(500).json({ error: '서버 내부 오류가 발생했습니다.' });
  }
});

// 특정 사용자의 찜 목록 조회 API
router.get('/', async (req, res) => {
  try {
    const { user_id } = req.query;
    console.log(`[GET /favorites_corp] Received request with user_id: ${user_id}`);
    if (!user_id) {
      console.log('[GET /favorites_corp] Missing user_id');
      return res.status(400).json({ error: 'user_id가 필요합니다.' });
    }
    const sql = 'SELECT * FROM favorites_corp WHERE user_id = ?';
    console.log(`[GET /favorites_corp] Executing SQL: ${sql} with param: ${user_id}`);
    const [rows] = await pool.query(sql, [user_id]);
    console.log(`[GET /favorites_corp] Retrieved rows: ${JSON.stringify(rows)}`);
    res.status(200).json({ favorites_corp: rows });
  } catch (error) {
    console.error('[GET /favorites_corp] Error occurred:', error);
    res.status(500).json({ error: '서버 내부 오류가 발생했습니다.' });
  }
});

// 특정 기업의 찜 목록 조회 API
router.get('/corp', async (req, res) => {
  try {
    const { corp_id } = req.query;
    console.log(`[GET /favorites_corp/corp] Received request with corp_id: ${corp_id}`);
    if (!corp_id) {
      console.log('[GET /favorites_corp/corp] Missing corp_id');
      return res.status(400).json({ error: 'corp_id가 필요합니다.' });
    }

    const sql = `
    SELECT f.*, u.name AS user_name
    FROM favorites_corp f
    LEFT JOIN users u ON u.id = f.user_id
    WHERE f.corp_id = ?
  `;
    console.log(`[GET /favorites_corp/corp] Executing SQL: ${sql} with param: ${corp_id}`);
    const [rows] = await pool.query(sql, [corp_id]);
    console.log(`[GET /favorites_corp/corp] Retrieved rows: ${JSON.stringify(rows)}`);

    // 응답 구조는 기존과 맞추거나, 원하는 대로 변경 가능합니다.
    return res.status(200).json({ favorites_corp: rows });
  } catch (error) {
    console.error('[GET /favorites_corp/corp] Error occurred:', error);
    res.status(500).json({ error: '서버 내부 오류가 발생했습니다.' });
  }
});

module.exports = router;
