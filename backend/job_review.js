// job_review.js - 리뷰 API
const express = require('express');
const router = express.Router();
const db = require('./db');
const dayjs = require('dayjs');
const utc = require('dayjs/plugin/utc');
const tz = require('dayjs/plugin/timezone');
dayjs.extend(utc);
dayjs.extend(tz);

// ✅ 리뷰 작성
router.post('/job_review', async (req, res) => {
  const {
    matchId,
    reviewerType,
    reviewerId,
    ratingKindness,
    ratingResponseSpeed,
    ratingDetail,
    ratingEnvironment,
    content
  } = req.body;

  try {
    // 입력 검증
    if (!matchId || !reviewerType || !reviewerId) {
      return res.status(400).json({
        success: false,
        error: '필수 파라미터가 누락되었습니다.'
      });
    }

    if (!['user', 'corp'].includes(reviewerType)) {
      return res.status(400).json({
        success: false,
        error: '잘못된 reviewerType입니다.'
      });
    }

    // 점수 범위 검증 (0-5)
    const ratings = [ratingKindness, ratingResponseSpeed, ratingDetail, ratingEnvironment];
    for (const rating of ratings) {
      if (rating !== undefined && rating !== null && (rating < 0 || rating > 5)) {
        return res.status(400).json({
          success: false,
          error: '평점은 0-5 사이여야 합니다.'
        });
      }
    }

    // 매칭 정보 조회 (본인이 참여한 매칭인지 확인)
    const [matchResult] = await db.query(
      `SELECT id, user_id, corp_id FROM job_match WHERE id = ?`,
      [matchId]
    );

    if (!matchResult.length) {
      return res.status(404).json({
        success: false,
        error: '매칭 정보를 찾을 수 없습니다.'
      });
    }

    const match = matchResult[0];

    // 본인이 참여한 매칭인지 확인
    if (reviewerType === 'user' && match.user_id !== parseInt(reviewerId)) {
      return res.status(403).json({
        success: false,
        error: '본인이 참여한 매칭만 리뷰를 작성할 수 있습니다.'
      });
    }

    if (reviewerType === 'corp' && match.corp_id !== parseInt(reviewerId)) {
      return res.status(403).json({
        success: false,
        error: '본인이 참여한 매칭만 리뷰를 작성할 수 있습니다.'
      });
    }

    // 이미 리뷰를 작성했는지 확인
    const [existingReview] = await db.query(
      `SELECT id FROM job_review WHERE match_id = ? AND reviewer_type = ?`,
      [matchId, reviewerType]
    );

    if (existingReview.length) {
      return res.status(409).json({
        success: false,
        error: '이미 리뷰를 작성하셨습니다.'
      });
    }

    // 상대방 정보 설정
    const targetType = reviewerType === 'user' ? 'corp' : 'user';
    const targetId = reviewerType === 'user' ? match.corp_id : match.user_id;

    // 평균 평점 계산
    const validRatings = [
      ratingKindness || 0,
      ratingResponseSpeed || 0,
      ratingDetail || 0,
      ratingEnvironment || 0
    ].filter(r => r > 0);

    const avgRating = validRatings.length > 0
      ? Math.round(validRatings.reduce((a, b) => a + b, 0) / validRatings.length)
      : 0;

    // 리뷰 작성
    const [result] = await db.query(
      `INSERT INTO job_review (
        match_id,
        reviewer_type,
        reviewer_id,
        target_type,
        target_id,
        rating,
        rating_kindness,
        rating_response_speed,
        rating_detail,
        rating_environment,
        content,
        created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        matchId,
        reviewerType,
        reviewerId,
        targetType,
        targetId,
        avgRating,
        ratingKindness || 0,
        ratingResponseSpeed || 0,
        ratingDetail || 0,
        ratingEnvironment || 0,
        content || '',
        dayjs().tz('Asia/Seoul').format('YYYY-MM-DD HH:mm:ss.SSS')
      ]
    );

    res.json({
      success: true,
      reviewId: result.insertId
    });

  } catch (err) {
    console.error('[리뷰 작성 오류]', err);
    res.status(500).json({
      success: false,
      error: '서버 오류가 발생했습니다.'
    });
  }
});

// ✅ 특정 매칭의 리뷰 조회
router.get('/job_review/:matchId', async (req, res) => {
  const { matchId } = req.params;

  try {
    const [reviews] = await db.query(
      `SELECT
        id,
        reviewer_type,
        reviewer_id,
        target_type,
        target_id,
        rating,
        rating_kindness,
        rating_response_speed,
        rating_detail,
        rating_environment,
        content,
        created_at
      FROM job_review
      WHERE match_id = ?`,
      [matchId]
    );

    const userReview = reviews.find(r => r.reviewer_type === 'user') || null;
    const corpReview = reviews.find(r => r.reviewer_type === 'corp') || null;

    res.json({
      success: true,
      userReview,
      corpReview
    });

  } catch (err) {
    console.error('[리뷰 조회 오류]', err);
    res.status(500).json({
      success: false,
      error: '서버 오류가 발생했습니다.'
    });
  }
});

// ✅ 유저가 받은 리뷰 목록 조회
router.get('/job_review/user/:userId', async (req, res) => {
  const { userId } = req.params;
  const { page = 1, limit = 10 } = req.query;
  const offset = (page - 1) * limit;

  try {
    const [reviews] = await db.query(
      `SELECT
        jr.id,
        jr.match_id,
        jr.rating,
        jr.rating_kindness,
        jr.rating_response_speed,
        jr.rating_detail,
        jr.rating_environment,
        jr.content,
        jr.created_at,
        c.corp_name as reviewer_name
      FROM job_review jr
      LEFT JOIN company c ON jr.reviewer_id = c.corp_id
      WHERE jr.target_type = 'user' AND jr.target_id = ?
      ORDER BY jr.created_at DESC
      LIMIT ? OFFSET ?`,
      [userId, parseInt(limit), parseInt(offset)]
    );

    // 총 개수 조회
    const [countResult] = await db.query(
      `SELECT COUNT(*) as total FROM job_review
       WHERE target_type = 'user' AND target_id = ?`,
      [userId]
    );

    res.json({
      success: true,
      reviews,
      total: countResult[0].total,
      page: parseInt(page),
      limit: parseInt(limit)
    });

  } catch (err) {
    console.error('[유저 리뷰 조회 오류]', err);
    res.status(500).json({
      success: false,
      error: '서버 오류가 발생했습니다.'
    });
  }
});

// ✅ 기업이 받은 리뷰 목록 조회
router.get('/job_review/corp/:corpId', async (req, res) => {
  const { corpId } = req.params;
  const { page = 1, limit = 10 } = req.query;
  const offset = (page - 1) * limit;

  try {
    const [reviews] = await db.query(
      `SELECT
        jr.id,
        jr.match_id,
        jr.rating,
        jr.rating_kindness,
        jr.rating_response_speed,
        jr.rating_detail,
        jr.rating_environment,
        jr.content,
        jr.created_at,
        u.name as reviewer_name
      FROM job_review jr
      LEFT JOIN users u ON jr.reviewer_id = u.id
      WHERE jr.target_type = 'corp' AND jr.target_id = ?
      ORDER BY jr.created_at DESC
      LIMIT ? OFFSET ?`,
      [corpId, parseInt(limit), parseInt(offset)]
    );

    // 총 개수 조회
    const [countResult] = await db.query(
      `SELECT COUNT(*) as total FROM job_review
       WHERE target_type = 'corp' AND target_id = ?`,
      [corpId]
    );

    res.json({
      success: true,
      reviews,
      total: countResult[0].total,
      page: parseInt(page),
      limit: parseInt(limit)
    });

  } catch (err) {
    console.error('[기업 리뷰 조회 오류]', err);
    res.status(500).json({
      success: false,
      error: '서버 오류가 발생했습니다.'
    });
  }
});

// ✅ 리뷰 작성 가능 여부 확인
router.get('/job_review/check/:matchId/:reviewerType', async (req, res) => {
  const { matchId, reviewerType } = req.params;

  try {
    const [existingReview] = await db.query(
      `SELECT id FROM job_review WHERE match_id = ? AND reviewer_type = ?`,
      [matchId, reviewerType]
    );

    res.json({
      success: true,
      canWrite: existingReview.length === 0,
      hasReview: existingReview.length > 0
    });

  } catch (err) {
    console.error('[리뷰 확인 오류]', err);
    res.status(500).json({
      success: false,
      error: '서버 오류가 발생했습니다.'
    });
  }
});

module.exports = router;
