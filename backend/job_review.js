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
    content,
    // 구매자(기업) 평가 항목
    buyerKind,
    buyerResponse,
    buyerSkilled,
    buyerPunctual,
    buyerRehire,
    // 판매자(유저) 평가 항목
    sellerDetailed,
    sellerResponse,
    sellerPayment,
    sellerKind,
    sellerTimekeeping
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

    // 체크박스 항목이 최소 1개 이상 선택되었는지 확인
    const hasBuyerSelection = buyerKind || buyerResponse || buyerSkilled || buyerPunctual || buyerRehire;
    const hasSellerSelection = sellerDetailed || sellerResponse || sellerPayment || sellerKind || sellerTimekeeping;
    
    if (!hasBuyerSelection && !hasSellerSelection) {
      return res.status(400).json({
        success: false,
        error: '최소 1개 이상의 항목을 선택해주세요.'
      });
    }

    // job_apply 정보 조회 (본인이 참여한 지원인지 확인)
    const [applyResult] = await db.query(
      `SELECT id, post_id, user_id, user_type, status FROM job_apply WHERE id = ?`,
      [matchId]
    );

    if (!applyResult.length) {
      return res.status(404).json({
        success: false,
        error: '지원 정보를 찾을 수 없습니다.'
      });
    }

    const apply = applyResult[0];

    // 게시물 정보 조회 (참여자 확인 및 상대방 정보 확인용)
    const [postResult] = await db.query(
      `SELECT author_type, author_user_id, author_corp_id FROM job_post WHERE id = ?`,
      [apply.post_id]
    );

    if (!postResult.length) {
      return res.status(404).json({
        success: false,
        error: '게시물 정보를 찾을 수 없습니다.'
      });
    }

    const post = postResult[0];

    // ✅ 본인이 참여한 거래인지 확인 (지원자 또는 게시물 작성자)
    const isApplicant = apply.user_type === reviewerType && parseInt(apply.user_id) === parseInt(reviewerId);
    const isPostAuthor = (post.author_type === reviewerType) &&
                         ((post.author_type === 'user' && parseInt(post.author_user_id) === parseInt(reviewerId)) ||
                          (post.author_type === 'corp' && parseInt(post.author_corp_id) === parseInt(reviewerId)));

    if (!isApplicant && !isPostAuthor) {
      return res.status(403).json({
        success: false,
        error: '본인이 참여한 거래만 리뷰를 작성할 수 있습니다.'
      });
    }

    // 디버깅 로그
    console.log('[리뷰 작성] 매칭 정보 확인:', {
      reviewerType,
      reviewerId,
      isApplicant,
      isPostAuthor,
      apply_user_type: apply.user_type,
      apply_user_id: apply.user_id,
      post_author_type: post.author_type,
      post_author_user_id: post.author_user_id,
      post_author_corp_id: post.author_corp_id
    });

    // user-user 매칭의 경우 job_match를 생성해야 합니다.
    // 하지만 job_match.corp_id는 company.id를 참조하는 외래 키 제약이 있어서,
    // user-user 매칭의 경우 corp_id에 user_id를 넣을 수 없습니다.
    // 해결 방법: user-user 매칭의 경우 corp_id에 더미 company id를 넣거나,
    // 외래 키 제약 조건을 수정해야 합니다.
    // 일단 user-user 매칭의 경우에도 job_match를 생성하되,
    // corp_id에 실제 company id를 넣을 수 없으므로, 임시로 0을 넣고 시도합니다.
    // (외래 키 제약 조건이 있다면 실패할 수 있으므로, 이 경우 외래 키 제약 조건 수정이 필요합니다)
    const isUserUserMatch = apply.user_type === 'user' && post.author_type === 'user';
    
    let actualMatchId;
    if (isUserUserMatch) {
      // user-user 매칭: job_match를 생성하되, corp_id에 더미 값 사용
      // 주의: 외래 키 제약 조건이 있다면 실패할 수 있으므로, 외래 키 제약 조건 수정이 필요할 수 있습니다.
      const [userUserMatchResult] = await db.query(
        `SELECT id FROM job_match WHERE apply_id = ?`,
        [matchId]
      );

      if (userUserMatchResult.length > 0) {
        actualMatchId = userUserMatchResult[0].id;
      } else {
        // user-user 매칭의 경우 job_match 생성 시도
        // corp_id에 0을 넣으면 외래 키 제약 조건 위반이 발생할 수 있으므로,
        // 실제 company 테이블에 존재하는 id를 찾아서 넣거나, 외래 키 제약 조건을 수정해야 합니다.
        try {
          // 일단 user_id와 corp_id에 지원자와 작성자 user_id를 넣어봅니다.
          // 하지만 외래 키 제약 조건 때문에 실패할 수 있습니다.
          const [matchInsertResult] = await db.query(
            `INSERT INTO job_match (post_id, user_id, corp_id, apply_id, state, created_at)
             VALUES (?, ?, ?, ?, 'completed', NOW())`,
            [apply.post_id, apply.user_id, post.author_user_id, matchId]
          );
          actualMatchId = matchInsertResult.insertId;
        } catch (matchError) {
          // 외래 키 제약 조건 위반인 경우
          if (matchError.code === 'ER_NO_REFERENCED_ROW_2') {
            console.error('[리뷰 작성 오류] user-user 매칭 시 job_match 생성 실패 (외래 키 제약 조건):', matchError.message);
            return res.status(500).json({
              success: false,
              error: 'user-user 매칭을 위한 job_match 생성에 실패했습니다. 외래 키 제약 조건을 확인해주세요.'
            });
          }
          throw matchError;
        }
      }
    } else {
      // user-corp 또는 corp-user 매칭: job_match 조회 또는 생성
      const [matchResult] = await db.query(
        `SELECT id FROM job_match WHERE apply_id = ?`,
        [matchId]
      );

      if (matchResult.length > 0) {
        // job_match가 이미 존재하는 경우
        actualMatchId = matchResult[0].id;
      } else {
        // job_match가 없는 경우 생성
        // user_id와 corp_id 결정:
        // - 지원자가 user이고 게시물 작성자가 corp: user_id = apply.user_id, corp_id = post.author_corp_id
        // - 지원자가 corp이고 게시물 작성자가 user: user_id = post.author_user_id, corp_id = apply.user_id
        let userId, corpId;
        if (apply.user_type === 'user' && post.author_type === 'corp') {
          // user → corp 매칭
          userId = apply.user_id;
          corpId = post.author_corp_id;
        } else if (apply.user_type === 'corp' && post.author_type === 'user') {
          // corp → user 매칭
          userId = post.author_user_id;
          corpId = apply.user_id;
        } else if (apply.user_type === 'corp' && post.author_type === 'corp') {
          // corp → corp 매칭은 현재 지원하지 않음 (user_id가 NOT NULL이고 외래 키 제약이 있음)
          console.error('[리뷰 작성 오류] corp-corp 매칭은 현재 지원하지 않습니다:', {
            apply_user_type: apply.user_type,
            post_author_type: post.author_type,
            apply_id: matchId,
            post_id: apply.post_id
          });
          return res.status(400).json({
            success: false,
            error: '리뷰를 작성할 수 없습니다. (corp-corp 매칭은 현재 지원하지 않습니다.)'
          });
        } else {
          // 예외 상황
          console.error('[리뷰 작성 오류] 알 수 없는 매칭 타입 조합:', {
            apply_user_type: apply.user_type,
            post_author_type: post.author_type,
            apply_id: matchId,
            post_id: apply.post_id
          });
          return res.status(400).json({
            success: false,
            error: '리뷰를 작성할 수 없습니다. (알 수 없는 매칭 타입입니다.)'
          });
        }
        
        // NULL 체크 및 타입 변환
        userId = userId ? parseInt(userId) : null;
        corpId = corpId ? parseInt(corpId) : null;
        
        if (!userId || !corpId || isNaN(userId) || isNaN(corpId)) {
          console.error('[리뷰 작성 오류] user_id 또는 corp_id가 NULL이거나 유효하지 않습니다.', {
            apply_user_type: apply.user_type,
            post_author_type: post.author_type,
            userId,
            corpId,
            apply_user_id: apply.user_id,
            post_author_user_id: post.author_user_id,
            post_author_corp_id: post.author_corp_id
          });
          return res.status(400).json({
            success: false,
            error: '매칭 정보를 생성할 수 없습니다. (필수 정보가 누락되었습니다.)'
          });
        }
        
        // job_match 생성
        const [matchInsertResult] = await db.query(
          `INSERT INTO job_match (post_id, user_id, corp_id, apply_id, state, created_at)
           VALUES (?, ?, ?, ?, 'completed', NOW())`,
          [apply.post_id, userId, corpId, matchId]
        );
        
        actualMatchId = matchInsertResult.insertId;
      }
    }

    // 이미 리뷰를 작성했는지 확인
    // user-user 매칭의 경우 job_apply.id를 match_id로 사용하므로,
    // job_review 테이블의 외래 키 제약 조건을 확인해야 합니다.
    const [existingReview] = await db.query(
      `SELECT id FROM job_review WHERE match_id = ? AND reviewer_type = ?`,
      [actualMatchId, reviewerType]
    );

    if (existingReview.length) {
      return res.status(409).json({
        success: false,
        error: '이미 리뷰를 작성하셨습니다.'
      });
    }

    // ✅ 상대방 정보 설정 (리뷰어가 지원자면 → 작성자, 리뷰어가 작성자면 → 지원자)
    let targetType, targetId;
    if (isPostAuthor) {
      // 게시물 작성자가 리뷰 작성 → 대상은 지원자
      targetType = apply.user_type;
      targetId = apply.user_id;
    } else {
      // 지원자가 리뷰 작성 → 대상은 게시물 작성자
      targetType = post.author_type;
      targetId = post.author_type === 'user' ? post.author_user_id : post.author_corp_id;
    }

    // 평균 평점 계산 (체크박스 선택 개수 기반)
    let selectedCount = 0;
    if (reviewerType === 'corp') {
      // 구매자(기업) → 판매자(유저) 평가
      selectedCount = [buyerKind, buyerResponse, buyerSkilled, buyerPunctual, buyerRehire]
        .filter(v => v).length;
    } else {
      // 판매자(유저) → 구매자(기업) 평가
      selectedCount = [sellerDetailed, sellerResponse, sellerPayment, sellerKind, sellerTimekeeping]
        .filter(v => v).length;
    }
    
    // 선택된 항목 수를 기반으로 평점 계산 (최대 5점)
    const avgRating = Math.min(selectedCount, 5);

    // 리뷰 작성
    const [result] = await db.query(
      `INSERT INTO job_review (
        match_id,
        reviewer_type,
        reviewer_id,
        target_type,
        target_id,
        rating,
        content,
        buyer_kind,
        buyer_response,
        buyer_skilled,
        buyer_punctual,
        buyer_rehire,
        seller_detailed,
        seller_response,
        seller_payment,
        seller_kind,
        seller_timekeeping,
        created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        actualMatchId,
        reviewerType,
        reviewerId,
        targetType,
        targetId,
        avgRating,
        content || '',
        buyerKind ? 1 : 0,
        buyerResponse ? 1 : 0,
        buyerSkilled ? 1 : 0,
        buyerPunctual ? 1 : 0,
        buyerRehire ? 1 : 0,
        sellerDetailed ? 1 : 0,
        sellerResponse ? 1 : 0,
        sellerPayment ? 1 : 0,
        sellerKind ? 1 : 0,
        sellerTimekeeping ? 1 : 0,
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
        content,
        buyer_kind,
        buyer_response,
        buyer_skilled,
        buyer_punctual,
        buyer_rehire,
        seller_detailed,
        seller_response,
        seller_payment,
        seller_kind,
        seller_timekeeping,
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
        jr.content,
        jr.buyer_kind,
        jr.buyer_response,
        jr.buyer_skilled,
        jr.buyer_punctual,
        jr.buyer_rehire,
        jr.seller_detailed,
        jr.seller_response,
        jr.seller_payment,
        jr.seller_kind,
        jr.seller_timekeeping,
        jr.created_at,
        c.business_name as reviewer_name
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
        jr.content,
        jr.buyer_kind,
        jr.buyer_response,
        jr.buyer_skilled,
        jr.buyer_punctual,
        jr.buyer_rehire,
        jr.seller_detailed,
        jr.seller_response,
        jr.seller_payment,
        jr.seller_kind,
        jr.seller_timekeeping,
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

// ✅ 리뷰 작성 가능 여부 확인 (apply_id로 조회)
router.get('/job_review/check/:applyId/:reviewerType', async (req, res) => {
  const { applyId, reviewerType } = req.params;

  try {
    // apply_id로 job_match 조회
    const [matchResult] = await db.query(
      `SELECT id FROM job_match WHERE apply_id = ?`,
      [applyId]
    );

    if (matchResult.length === 0) {
      // job_match가 없으면 리뷰도 없음
      return res.json({
        success: true,
        canWrite: true,
        hasReview: false
      });
    }

    const matchId = matchResult[0].id;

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

// ✅ 리뷰 통계 조회 (체크박스 항목별 카운트)
router.get('/job_review/stats/:targetType/:targetId', async (req, res) => {
  const { targetType, targetId } = req.params;

  try {
    // 입력 검증
    if (!['user', 'corp'].includes(targetType)) {
      return res.status(400).json({
        success: false,
        error: '잘못된 targetType입니다.'
      });
    }

    // 체크박스 항목별 카운트 조회
    const [stats] = await db.query(
      `SELECT
        SUM(buyer_kind) as buyerKind,
        SUM(buyer_response) as buyerResponse,
        SUM(buyer_skilled) as buyerSkilled,
        SUM(buyer_punctual) as buyerPunctual,
        SUM(buyer_rehire) as buyerRehire,
        SUM(seller_detailed) as sellerDetailed,
        SUM(seller_response) as sellerResponse,
        SUM(seller_payment) as sellerPayment,
        SUM(seller_kind) as sellerKind,
        SUM(seller_timekeeping) as sellerTimekeeping,
        COUNT(*) as totalReviews
      FROM job_review
      WHERE target_type = ? AND target_id = ?`,
      [targetType, targetId]
    );

    const result = stats[0] || {
      buyerKind: 0,
      buyerResponse: 0,
      buyerSkilled: 0,
      buyerPunctual: 0,
      buyerRehire: 0,
      sellerDetailed: 0,
      sellerResponse: 0,
      sellerPayment: 0,
      sellerKind: 0,
      sellerTimekeeping: 0,
      totalReviews: 0
    };

    res.json({
      success: true,
      stats: {
        buyerKind: parseInt(result.buyerKind) || 0,
        buyerResponse: parseInt(result.buyerResponse) || 0,
        buyerSkilled: parseInt(result.buyerSkilled) || 0,
        buyerPunctual: parseInt(result.buyerPunctual) || 0,
        buyerRehire: parseInt(result.buyerRehire) || 0,
        sellerDetailed: parseInt(result.sellerDetailed) || 0,
        sellerResponse: parseInt(result.sellerResponse) || 0,
        sellerPayment: parseInt(result.sellerPayment) || 0,
        sellerKind: parseInt(result.sellerKind) || 0,
        sellerTimekeeping: parseInt(result.sellerTimekeeping) || 0,
        totalReviews: parseInt(result.totalReviews) || 0
      }
    });

  } catch (err) {
    console.error('[리뷰 통계 조회 오류]', err);
    res.status(500).json({
      success: false,
      error: '서버 오류가 발생했습니다.'
    });
  }
});

module.exports = router;
