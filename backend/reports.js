const express = require('express');
const router = express.Router();
const db = require('./db');

/**
 * 신고하기 API
 * POST /reports
 * Body: {
 *   reporter_type: 'user' | 'corp',
 *   reporter_id: string,
 *   reported_type: 'user' | 'corp' | 'job_post',
 *   reported_id: string,
 *   reason: string
 * }
 */
router.post('/reports', async (req, res) => {
  const { reporter_type, reporter_id, reported_type, reported_id, reason } = req.body;

  // 입력값 검증
  if (!reporter_type || !reporter_id || !reported_type || !reported_id || !reason) {
    return res.status(400).json({
      success: false,
      message: '모든 필드를 입력해주세요.',
    });
  }

  // 타입 검증
  if (!['user', 'corp'].includes(reporter_type)) {
    return res.status(400).json({
      success: false,
      message: '잘못된 신고자 타입입니다.',
    });
  }

  if (!['user', 'corp', 'job_post'].includes(reported_type)) {
    return res.status(400).json({
      success: false,
      message: '잘못된 신고 대상 타입입니다.',
    });
  }

  // 자기 자신을 신고하는 경우 방지 (유저/기업 신고에만 적용)
  if (reported_type !== 'job_post' && reporter_type === reported_type && reporter_id === reported_id) {
    return res.status(400).json({
      success: false,
      message: '자기 자신을 신고할 수 없습니다.',
    });
  }

  try {
    // 하루 이내 신고 내역 확인
    const [recentReports] = await db.query(
      `SELECT report_id, created_at
       FROM reports
       WHERE reporter_type = ? AND reporter_id = ?
       AND created_at >= DATE_SUB(NOW(), INTERVAL 1 DAY)
       ORDER BY created_at DESC
       LIMIT 1`,
      [reporter_type, reporter_id]
    );

    if (recentReports.length > 0) {
      const lastReportTime = new Date(recentReports[0].created_at);
      const now = new Date();
      const diffMs = 24 * 60 * 60 * 1000 - (now - lastReportTime);
      const hoursLeft = Math.floor(diffMs / (1000 * 60 * 60));
      const minutesLeft = Math.floor((diffMs % (1000 * 60 * 60)) / (1000 * 60));

      return res.status(429).json({
        success: false,
        message: `하루에 한 번만 신고할 수 있습니다. ${hoursLeft}시간 ${minutesLeft}분 후에 다시 시도해주세요.`,
        data: {
          last_report_time: lastReportTime,
          retry_after_hours: hoursLeft,
          retry_after_minutes: minutesLeft,
        },
      });
    }

    // user_id, corp_id 결정
    let user_id = null;
    let corp_id = null;

    if (reported_type === 'job_post') {
      // 게시물 신고: 신고자 정보만 저장
      if (reporter_type === 'user') {
        user_id = reporter_id;
      } else {
        corp_id = reporter_id;
      }
    } else if (reporter_type === 'user' && reported_type === 'corp') {
      // 유저가 기업을 신고
      user_id = reporter_id;
      corp_id = reported_id;
    } else if (reporter_type === 'corp' && reported_type === 'user') {
      // 기업이 유저를 신고
      corp_id = reporter_id;
      user_id = reported_id;
    }

    // 신고 데이터 삽입 (중복 신고는 UNIQUE KEY로 방지)
    const [result] = await db.query(
      `INSERT INTO reports (reporter_type, reporter_id, reported_type, reported_id, user_id, corp_id, reason)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [reporter_type, reporter_id, reported_type, reported_id, user_id, corp_id, reason]
    );

    // 신고 횟수 업데이트 (report_counts 테이블)
    await db.query(
      `INSERT INTO report_counts (target_type, target_id, user_id, corp_id, report_count, is_hidden)
       VALUES (?, ?, ?, ?, 1, FALSE)
       ON DUPLICATE KEY UPDATE
         report_count = report_count + 1,
         is_hidden = IF(report_count + 1 >= 5, TRUE, is_hidden),
         hidden_at = IF(report_count + 1 >= 5 AND hidden_at IS NULL, NOW(), hidden_at)`,
      [reported_type, reported_id, user_id, corp_id]
    );

    // 신고 횟수 확인
    const [counts] = await db.query(
      `SELECT report_count, is_hidden
       FROM report_counts
       WHERE target_type = ? AND target_id = ?`,
      [reported_type, reported_id]
    );

    const reportCount = counts[0]?.report_count || 0;
    const isHidden = counts[0]?.is_hidden || false;

    // 게시글인 경우 job_post 테이블의 is_hidden도 업데이트
    if (reported_type === 'job_post' && isHidden) {
      await db.query(
        `UPDATE job_post SET is_hidden = 1 WHERE id = ?`,
        [reported_id]
      );
      console.log(`[신고] 게시글 ${reported_id} 자동 숨김 처리 (신고 ${reportCount}회)`);
    }

    return res.status(201).json({
      success: true,
      message: '신고가 접수되었습니다.',
      data: {
        report_id: result.insertId,
        report_count: reportCount,
        is_hidden: isHidden,
      },
    });
  } catch (error) {
    // 중복 신고 에러 처리
    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({
        success: false,
        message: '이미 신고한 대상입니다.',
      });
    }

    console.error('[신고 등록 오류]:', error);
    return res.status(500).json({
      success: false,
      message: '신고 처리 중 오류가 발생했습니다.',
      error: error.message,
    });
  }
});

/**
 * 신고 횟수 조회 API
 * GET /reports/count?target_type=user&target_id=U001
 */
router.get('/reports/count', async (req, res) => {
  const { target_type, target_id } = req.query;

  if (!target_type || !target_id) {
    return res.status(400).json({
      success: false,
      message: 'target_type과 target_id를 입력해주세요.',
    });
  }

  try {
    const [rows] = await db.query(
      `SELECT target_type, target_id, user_id, corp_id, report_count, is_hidden, hidden_at
       FROM report_counts
       WHERE target_type = ? AND target_id = ?`,
      [target_type, target_id]
    );

    if (rows.length === 0) {
      return res.json({
        success: true,
        data: {
          target_type,
          target_id,
          user_id: target_type === 'user' ? target_id : null,
          corp_id: target_type === 'corp' ? target_id : null,
          report_count: 0,
          is_hidden: false,
          hidden_at: null,
        },
      });
    }

    return res.json({
      success: true,
      data: rows[0],
    });
  } catch (error) {
    console.error('[신고 횟수 조회 오류]:', error);
    return res.status(500).json({
      success: false,
      message: '조회 중 오류가 발생했습니다.',
      error: error.message,
    });
  }
});

/**
 * 숨김 처리된 대상 목록 조회 API (관리자용)
 * GET /reports/hidden?type=user
 */
router.get('/reports/hidden', async (req, res) => {
  const { type } = req.query; // 'user' or 'corp' or undefined (전체)

  try {
    let query = `
      SELECT target_type, target_id, user_id, corp_id, report_count, is_hidden, hidden_at
      FROM report_counts
      WHERE is_hidden = TRUE
    `;
    const params = [];

    if (type && ['user', 'corp'].includes(type)) {
      query += ' AND target_type = ?';
      params.push(type);
    }

    query += ' ORDER BY hidden_at DESC';

    const [rows] = await db.query(query, params);

    return res.json({
      success: true,
      count: rows.length,
      data: rows,
    });
  } catch (error) {
    console.error('[숨김 목록 조회 오류]:', error);
    return res.status(500).json({
      success: false,
      message: '조회 중 오류가 발생했습니다.',
      error: error.message,
    });
  }
});

/**
 * 신고 내역 조회 API (특정 대상에 대한 신고 목록 또는 전체 목록)
 * GET /reports?target_type=user&target_id=U001 (특정 대상)
 * GET /reports?limit=100 (전체 최근 목록)
 */
router.get('/reports', async (req, res) => {
  const { target_type, target_id, limit } = req.query;

  try {
    let query = `SELECT
      report_id,
      reporter_type,
      reporter_id,
      reported_type,
      reported_id,
      user_id,
      corp_id,
      reason,
      created_at
     FROM reports`;

    const params = [];

    // 특정 대상 신고 조회
    if (target_type && target_id) {
      query += ` WHERE reported_type = ? AND reported_id = ?`;
      params.push(target_type, target_id);
    }

    query += ` ORDER BY created_at DESC`;

    // 개수 제한
    if (limit) {
      query += ` LIMIT ?`;
      params.push(parseInt(limit));
    }

    const [rows] = await db.query(query, params);

    return res.json({
      success: true,
      count: rows.length,
      data: rows,
    });
  } catch (error) {
    console.error('[신고 내역 조회 오류]:', error);
    return res.status(500).json({
      success: false,
      message: '조회 중 오류가 발생했습니다.',
      error: error.message,
    });
  }
});

/**
 * 신고 취소 API (관리자용)
 * DELETE /reports/:report_id
 */
router.delete('/reports/:report_id', async (req, res) => {
  const { report_id } = req.params;

  try {
    const [result] = await db.query(
      `DELETE FROM reports WHERE report_id = ?`,
      [report_id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: '해당 신고를 찾을 수 없습니다.',
      });
    }

    return res.json({
      success: true,
      message: '신고가 취소되었습니다.',
    });
  } catch (error) {
    console.error('[신고 취소 오류]:', error);
    return res.status(500).json({
      success: false,
      message: '신고 취소 중 오류가 발생했습니다.',
      error: error.message,
    });
  }
});

/**
 * 숨김 해제 API (관리자용)
 * POST /reports/unhide
 * Body: { target_type: 'user', target_id: 'U001' }
 */
router.post('/reports/unhide', async (req, res) => {
  const { target_type, target_id } = req.body;

  if (!target_type || !target_id) {
    return res.status(400).json({
      success: false,
      message: 'target_type과 target_id를 입력해주세요.',
    });
  }

  try {
    const [result] = await db.query(
      `UPDATE report_counts
       SET is_hidden = FALSE, hidden_at = NULL
       WHERE target_type = ? AND target_id = ?`,
      [target_type, target_id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: '해당 대상을 찾을 수 없습니다.',
      });
    }

    return res.json({
      success: true,
      message: '숨김이 해제되었습니다.',
    });
  } catch (error) {
    console.error('[숨김 해제 오류]:', error);
    return res.status(500).json({
      success: false,
      message: '숨김 해제 중 오류가 발생했습니다.',
      error: error.message,
    });
  }
});

/**
 * 신고 통계 조회 API
 * GET /reports/statistics
 */
router.get('/reports/statistics', async (req, res) => {
  try {
    const [reportStats] = await db.query(`
      SELECT
        COUNT(*) as total_reports,
        COUNT(DISTINCT CONCAT(reporter_type, ':', reporter_id)) as total_reporters
      FROM reports
    `);

    const [countStats] = await db.query(`
      SELECT
        COUNT(DISTINCT CONCAT(target_type, ':', target_id)) as total_reported,
        SUM(CASE WHEN is_hidden = TRUE THEN 1 ELSE 0 END) as hidden_count
      FROM report_counts
    `);

    const [byType] = await db.query(`
      SELECT
        target_type,
        COUNT(*) as count,
        SUM(report_count) as total_reports,
        SUM(CASE WHEN is_hidden = TRUE THEN 1 ELSE 0 END) as hidden_count
      FROM report_counts
      GROUP BY target_type
    `);

    return res.json({
      success: true,
      data: {
        summary: {
          total_reports: reportStats[0].total_reports,
          total_reporters: reportStats[0].total_reporters,
          total_reported: countStats[0].total_reported,
          hidden_count: countStats[0].hidden_count,
        },
        by_type: byType,
      },
    });
  } catch (error) {
    console.error('[통계 조회 오류]:', error);
    return res.status(500).json({
      success: false,
      message: '통계 조회 중 오류가 발생했습니다.',
      error: error.message,
    });
  }
});

module.exports = router;
