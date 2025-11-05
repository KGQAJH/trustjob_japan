// /backend/routes/community_posts.js
const express = require('express');
const router = express.Router();
const db = require('../db');

// 모든 커뮤니티 게시글 조회 (타입별)
router.get('/', async (req, res) => {
  try {
    const { type } = req.query; // 'user' 또는 'corp'

    let query = 'SELECT * FROM community_posts WHERE is_active = TRUE';
    const params = [];

    if (type) {
      query += ' AND post_type = ?';
      params.push(type);
    }

    query += ' ORDER BY display_order ASC, created_at DESC';

    const [posts] = await db.execute(query, params);
    res.json(posts);
  } catch (error) {
    console.error('[GET /community_posts] 오류:', error);
    res.status(500).json({ error: '게시글 조회 실패' });
  }
});

// 관리자용: 모든 게시글 조회 (비활성화 포함)
router.get('/admin', async (req, res) => {
  try {
    const query = 'SELECT * FROM community_posts ORDER BY post_type ASC, display_order ASC, created_at DESC';
    const [posts] = await db.execute(query);
    res.json(posts);
  } catch (error) {
    console.error('[GET /community_posts/admin] 오류:', error);
    res.status(500).json({ error: '게시글 조회 실패' });
  }
});

// 특정 게시글 조회
router.get('/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const [posts] = await db.execute(
      'SELECT * FROM community_posts WHERE id = ?',
      [id]
    );

    if (posts.length === 0) {
      return res.status(404).json({ error: '게시글을 찾을 수 없습니다' });
    }

    res.json(posts[0]);
  } catch (error) {
    console.error('[GET /community_posts/:id] 오류:', error);
    res.status(500).json({ error: '게시글 조회 실패' });
  }
});

// 게시글 생성
router.post('/', async (req, res) => {
  try {
    const { post_type, title, snippet, display_order = 0, is_active = true } = req.body;

    if (!post_type || !title || !snippet) {
      return res.status(400).json({ error: '필수 항목을 입력해주세요' });
    }

    if (!['user', 'corp'].includes(post_type)) {
      return res.status(400).json({ error: 'post_type은 user 또는 corp여야 합니다' });
    }

    const [result] = await db.execute(
      'INSERT INTO community_posts (post_type, title, snippet, display_order, is_active) VALUES (?, ?, ?, ?, ?)',
      [post_type, title, snippet, display_order, is_active]
    );

    res.json({
      success: true,
      id: result.insertId,
      message: '게시글이 생성되었습니다'
    });
  } catch (error) {
    console.error('[POST /community_posts] 오류:', error);
    res.status(500).json({ error: '게시글 생성 실패' });
  }
});

// 게시글 수정
router.put('/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { post_type, title, snippet, display_order, is_active } = req.body;

    const updates = [];
    const params = [];

    if (post_type) {
      if (!['user', 'corp'].includes(post_type)) {
        return res.status(400).json({ error: 'post_type은 user 또는 corp여야 합니다' });
      }
      updates.push('post_type = ?');
      params.push(post_type);
    }
    if (title !== undefined) {
      updates.push('title = ?');
      params.push(title);
    }
    if (snippet !== undefined) {
      updates.push('snippet = ?');
      params.push(snippet);
    }
    if (display_order !== undefined) {
      updates.push('display_order = ?');
      params.push(display_order);
    }
    if (is_active !== undefined) {
      updates.push('is_active = ?');
      params.push(is_active);
    }

    if (updates.length === 0) {
      return res.status(400).json({ error: '수정할 항목이 없습니다' });
    }

    params.push(id);

    const [result] = await db.execute(
      `UPDATE community_posts SET ${updates.join(', ')} WHERE id = ?`,
      params
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ error: '게시글을 찾을 수 없습니다' });
    }

    res.json({
      success: true,
      message: '게시글이 수정되었습니다'
    });
  } catch (error) {
    console.error('[PUT /community_posts/:id] 오류:', error);
    res.status(500).json({ error: '게시글 수정 실패' });
  }
});

// 게시글 삭제
router.delete('/:id', async (req, res) => {
  try {
    const { id } = req.params;

    const [result] = await db.execute(
      'DELETE FROM community_posts WHERE id = ?',
      [id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ error: '게시글을 찾을 수 없습니다' });
    }

    res.json({
      success: true,
      message: '게시글이 삭제되었습니다'
    });
  } catch (error) {
    console.error('[DELETE /community_posts/:id] 오류:', error);
    res.status(500).json({ error: '게시글 삭제 실패' });
  }
});

module.exports = router;
