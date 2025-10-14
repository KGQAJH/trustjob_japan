const express = require('express');
const router = express.Router();
const db = require('./db');

// GET /job_posts - 목록
router.get('/', async (req, res) => {
  try {
    const { page = 1, size = 20, type, q } = req.query;
    const limit = Math.min(parseInt(size, 10) || 20, 100);
    const offset = Math.max(((parseInt(page, 10) || 1) - 1) * limit, 0);

    const filters = [];
    const params = [];

    if (type) {
      filters.push('type = ?');
      params.push(type);
    }
    if (q) {
      filters.push('(title LIKE ? OR content LIKE ?)');
      params.push(`%${q}%`, `%${q}%`);
    }
    filters.push("status = 'open'");

    const where = filters.length ? `WHERE ${filters.join(' AND ')}` : '';
    const sql = `
      SELECT id, author_type, author_corp_id, author_user_id, type, title, location_text,
             pay_amount, pay_unit, work_date_from, work_date_to, slots, views, created_at
      FROM job_post
      ${where}
      ORDER BY created_at DESC
      LIMIT ? OFFSET ?`;

    const rows = await db.query(sql, [...params, limit, offset]);
    res.json(rows[0] || []);
  } catch (e) {
    console.error('[job_posts][list] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// GET /job_posts/:id - 상세
router.get('/:id', async (req, res) => {
  try {
    const { id } = req.params;
    
    // 조회수 증가
    await db.query(
      `UPDATE job_post SET views = views + 1 WHERE id = ?`,
      [id]
    );
    
    // 게시글 조회
    const [rows] = await db.query(
      `SELECT * FROM job_post WHERE id = ? LIMIT 1`,
      [id]
    );
    if (!rows.length) return res.status(404).json({ error: 'not_found' });
    res.json(rows[0]);
  } catch (e) {
    console.error('[job_posts][detail] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// POST /job_posts - 생성 (corp 또는 user)
router.post('/', async (req, res) => {
  try {
    const {
      author_type = 'corp',
      author_corp_id = null,
      author_user_id = null,
      type,
      title,
      content,
      category_id = null,
      location_text = null,
      latitude = null,
      longitude = null,
      pay_amount = null,
      pay_unit = null,
      work_date_from = null,
      work_date_to = null,
      slots = 1
    } = req.body || {};

    if (!type || !title || !content) {
      return res.status(400).json({ error: 'missing_required_fields' });
    }

    // 간단한 작성자 유효성
    if (author_type === 'corp' && !author_corp_id) {
      return res.status(400).json({ error: 'author_corp_id_required' });
    }
    if (author_type === 'user' && !author_user_id) {
      return res.status(400).json({ error: 'author_user_id_required' });
    }

    const [result] = await db.query(
      `INSERT INTO job_post (
        author_type, author_corp_id, author_user_id, type, title, content, category_id,
        location_text, latitude, longitude, pay_amount, pay_unit, work_date_from, work_date_to,
        slots, status
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'open')`,
      [
        author_type, author_corp_id, author_user_id, type, title, content, category_id,
        location_text, latitude, longitude, pay_amount, pay_unit, work_date_from, work_date_to,
        slots
      ]
    );

    res.status(201).json({ id: result.insertId });
  } catch (e) {
    console.error('[job_posts][create] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// POST /job_posts/:id/apply - 지원 (user)
router.post('/:id/apply', async (req, res) => {
  try {
    const { id } = req.params; // post_id
    const { user_id, message = null } = req.body || {};
    if (!user_id) return res.status(400).json({ error: 'user_id_required' });

    try {
      const [result] = await db.query(
        `INSERT INTO job_apply (post_id, user_id, message, status)
         VALUES (?, ?, ?, 'applied')`,
        [id, user_id, message]
      );
      return res.status(201).json({ id: result.insertId });
    } catch (err) {
      if (err && err.code === 'ER_DUP_ENTRY') {
        return res.status(409).json({ error: 'already_applied' });
      }
      throw err;
    }
  } catch (e) {
    console.error('[job_posts][apply] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

module.exports = router;


