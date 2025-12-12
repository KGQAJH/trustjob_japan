// notice_board.js - 공지사항 & 이벤트 게시판 API
const express = require('express');
const router = express.Router();
const db = require('./db');

// ==================== 공지사항 목록 조회 ====================
// GET /notice-board?type=user&category=notice (또는 event)
router.get('/', async (req, res) => {
  try {
    const { type, category } = req.query; // type: 'user', 'corp', 또는 미지정 시 'all' / category: 'notice', 'event', 또는 미지정 시 전체

    let query = `
      SELECT
        id,
        title,
        content,
        target_type,
        category,
        view_count,
        display_order,
        DATE_FORMAT(created_at, '%Y-%m-%d %H:%i:%s') as created_at,
        DATE_FORMAT(updated_at, '%Y-%m-%d %H:%i:%s') as updated_at
      FROM notice_board
      WHERE is_active = 1
    `;

    const params = [];

    // type이 지정된 경우 (user 또는 corp)
    if (type && (type === 'user' || type === 'corp')) {
      query += ` AND (target_type = ? OR target_type = 'all')`;
      params.push(type);
    }

    // category 필터링 (notice 또는 event)
    if (category && (category === 'notice' || category === 'event')) {
      query += ` AND category = ?`;
      params.push(category);
    }

    query += ` ORDER BY display_order DESC, created_at DESC`;

    const [rows] = await db.query(query, params);

    res.json({
      success: true,
      count: rows.length,
      items: rows,
    });
  } catch (error) {
    console.error('❌ 공지사항 목록 조회 실패:', error);
    res.status(500).json({
      success: false,
      error: '공지사항 목록을 불러오는데 실패했습니다',
    });
  }
});

// ==================== 공지사항 상세 조회 ====================
// GET /notice-board/:id
router.get('/:id', async (req, res) => {
  try {
    const { id } = req.params;

    // 조회수 증가
    await db.query(
      'UPDATE notice_board SET view_count = view_count + 1 WHERE id = ? AND is_active = 1',
      [id]
    );

    // 상세 정보 조회
    const [rows] = await db.query(
      `SELECT
        id,
        title,
        content,
        target_type,
        category,
        view_count,
        display_order,
        DATE_FORMAT(created_at, '%Y-%m-%d %H:%i:%s') as created_at,
        DATE_FORMAT(updated_at, '%Y-%m-%d %H:%i:%s') as updated_at
      FROM notice_board
      WHERE id = ? AND is_active = 1`,
      [id]
    );

    if (rows.length === 0) {
      return res.status(404).json({
        success: false,
        error: '게시글을 찾을 수 없습니다',
      });
    }

    res.json({
      success: true,
      item: rows[0],
    });
  } catch (error) {
    console.error('❌ 공지사항 상세 조회 실패:', error);
    res.status(500).json({
      success: false,
      error: '게시글을 불러오는데 실패했습니다',
    });
  }
});

// ==================== 공지사항 생성 (관리자용) ====================
// POST /notice-board
router.post('/', async (req, res) => {
  try {
    const {
      title,
      content,
      target_type = 'all',
      category = 'notice', // 기본값: 공지사항
      display_order = 0,
    } = req.body;

    if (!title || !content) {
      return res.status(400).json({
        success: false,
        error: '제목과 내용은 필수입니다',
      });
    }

    const [result] = await db.query(
      `INSERT INTO notice_board (title, content, target_type, category, display_order)
       VALUES (?, ?, ?, ?, ?)`,
      [title, content, target_type, category, display_order]
    );

    res.json({
      success: true,
      id: result.insertId,
      message: category === 'event' ? '이벤트가 등록되었습니다' : '공지사항이 등록되었습니다',
    });
  } catch (error) {
    console.error('❌ 공지사항 생성 실패:', error);
    res.status(500).json({
      success: false,
      error: '등록에 실패했습니다',
    });
  }
});

// ==================== 공지사항 수정 (관리자용) ====================
// PUT /notice-board/:id
router.put('/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const {
      title,
      content,
      target_type,
      category,
      is_active,
      display_order,
    } = req.body;

    const updates = [];
    const params = [];

    if (title !== undefined) {
      updates.push('title = ?');
      params.push(title);
    }
    if (content !== undefined) {
      updates.push('content = ?');
      params.push(content);
    }
    if (target_type !== undefined) {
      updates.push('target_type = ?');
      params.push(target_type);
    }
    if (category !== undefined) {
      updates.push('category = ?');
      params.push(category);
    }
    if (is_active !== undefined) {
      updates.push('is_active = ?');
      params.push(is_active);
    }
    if (display_order !== undefined) {
      updates.push('display_order = ?');
      params.push(display_order);
    }

    if (updates.length === 0) {
      return res.status(400).json({
        success: false,
        error: '수정할 항목이 없습니다',
      });
    }

    params.push(id);

    const [result] = await db.query(
      `UPDATE notice_board SET ${updates.join(', ')} WHERE id = ?`,
      params
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        error: '게시글을 찾을 수 없습니다',
      });
    }

    res.json({
      success: true,
      message: '공지사항이 수정되었습니다',
    });
  } catch (error) {
    console.error('❌ 공지사항 수정 실패:', error);
    res.status(500).json({
      success: false,
      error: '공지사항 수정에 실패했습니다',
    });
  }
});

// ==================== 공지사항 삭제 (관리자용) ====================
// DELETE /notice-board/:id
router.delete('/:id', async (req, res) => {
  try {
    const { id } = req.params;

    // 실제 삭제가 아닌 is_active를 0으로 변경 (soft delete)
    const [result] = await db.query(
      'UPDATE notice_board SET is_active = 0 WHERE id = ?',
      [id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        error: '게시글을 찾을 수 없습니다',
      });
    }

    res.json({
      success: true,
      message: '공지사항이 삭제되었습니다',
    });
  } catch (error) {
    console.error('❌ 공지사항 삭제 실패:', error);
    res.status(500).json({
      success: false,
      error: '공지사항 삭제에 실패했습니다',
    });
  }
});

module.exports = router;
