const express = require('express');
const router = express.Router();
const pool = require('./db');

// 통계 조회
router.get('/stats', async (req, res) => {
  try {
    const [totalResult] = await pool.query('SELECT COUNT(*) as count FROM job_post');
    const [helpResult] = await pool.query('SELECT COUNT(*) as count FROM job_post WHERE post_mode = "도와드림"');
    const [togetherResult] = await pool.query('SELECT COUNT(*) as count FROM job_post WHERE post_mode = "함께해요"');
    const [applyResult] = await pool.query('SELECT COUNT(*) as count FROM job_apply');
    const [matchedResult] = await pool.query('SELECT COUNT(*) as count FROM job_apply WHERE status = "accepted"');
    const [completedResult] = await pool.query('SELECT COUNT(*) as count FROM job_apply WHERE transaction_status = "completed"');

    res.json({
      total: totalResult[0].count,
      help: helpResult[0].count,
      together: togetherResult[0].count,
      applications: applyResult[0].count,
      matched: matchedResult[0].count,
      completed: completedResult[0].count
    });
  } catch (error) {
    console.error('통계 조회 실패:', error);
    res.status(500).json({ error: '통계 조회 실패' });
  }
});

// 게시물 목록 조회
router.get('/', async (req, res) => {
  try {
    const { search, mode, type } = req.query;
    let query = `
      SELECT jp.*, u.name as author_user_name, c.business_name as author_corp_name
      FROM job_post jp
      LEFT JOIN users u ON jp.author_user_id = u.id
      LEFT JOIN company c ON jp.author_corp_id = c.id
      WHERE 1=1
    `;
    const params = [];

    if (search) {
      query += ' AND (jp.title LIKE ? OR u.name LIKE ? OR c.business_name LIKE ?)';
      const searchParam = `%${search}%`;
      params.push(searchParam, searchParam, searchParam);
    }
    if (mode) {
      query += ' AND jp.post_mode = ?';
      params.push(mode);
    }
    if (type) {
      query += ' AND jp.type = ?';
      params.push(type);
    }

    query += ' ORDER BY jp.created_at DESC LIMIT 100';

    const [posts] = await pool.query(query, params);
    res.json(posts);
  } catch (error) {
    console.error('목록 조회 실패:', error);
    res.status(500).json({ error: '목록 조회 실패' });
  }
});

// 게시물 삭제
router.delete('/:id', async (req, res) => {
  try {
    await pool.query('DELETE FROM job_post WHERE id = ?', [req.params.id]);
    res.json({ message: '게시물 삭제 완료' });
  } catch (error) {
    console.error('삭제 실패:', error);
    res.status(500).json({ error: '삭제 실패' });
  }
});

// 지원 현황 조회
router.get('/applications', async (req, res) => {
  try {
    const { status, transaction } = req.query;
    let query = `
      SELECT
        ja.*,
        jp.title as post_title,
        CASE
          WHEN ja.user_type = 'user' THEN u.name
          WHEN ja.user_type = 'corp' THEN c.business_name
        END as applicant_name,
        ja.user_type as applicant_type
      FROM job_apply ja
      LEFT JOIN job_post jp ON ja.post_id = jp.id
      LEFT JOIN users u ON ja.user_type = 'user' AND ja.user_id = u.id
      LEFT JOIN company c ON ja.user_type = 'corp' AND ja.user_id = c.id
      WHERE 1=1
    `;
    const params = [];

    if (status) {
      query += ' AND ja.status = ?';
      params.push(status);
    }
    if (transaction) {
      query += ' AND ja.transaction_status = ?';
      params.push(transaction);
    }

    query += ' ORDER BY ja.created_at DESC LIMIT 200';

    const [applications] = await pool.query(query, params);
    res.json(applications);
  } catch (error) {
    console.error('지원 현황 조회 실패:', error);
    res.status(500).json({ error: '지원 현황 조회 실패' });
  }
});

// 신고된 게시물 조회 (작성자가 신고된 경우)
router.get('/reported', async (req, res) => {
  try {
    const query = `
      SELECT
        jp.id as post_id,
        jp.title as post_title,
        jp.author_type,
        COUNT(DISTINCT r.report_id) as report_count,
        GROUP_CONCAT(DISTINCT r.reason SEPARATOR ', ') as reasons,
        MAX(r.created_at) as latest_report_date
      FROM job_post jp
      INNER JOIN reports r ON (
        (jp.author_type = 'user' AND r.reported_type = 'user' AND r.user_id = jp.author_user_id)
        OR (jp.author_type = 'corp' AND r.reported_type = 'corp' AND r.corp_id = jp.author_corp_id)
      )
      GROUP BY jp.id, jp.title, jp.author_type
      HAVING report_count > 0
      ORDER BY report_count DESC, latest_report_date DESC
      LIMIT 100
    `;

    const [reported] = await pool.query(query);
    res.json(reported);
  } catch (error) {
    console.error('신고된 게시물 조회 실패:', error);
    res.status(500).json({ error: '신고된 게시물 조회 실패' });
  }
});

module.exports = router;
