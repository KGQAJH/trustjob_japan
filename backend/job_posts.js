const express = require('express');
const router = express.Router();
const db = require('./db');
const AWS = require('aws-sdk');
const multer = require('multer');
const sharp = require('sharp');
const crypto = require('crypto');
const uuidv4 = () => crypto.randomUUID();
const { sendNotification } = require('./utils/notify');

// S3 설정
const s3 = new AWS.S3({
  accessKeyId: process.env.AWS_ACCESS_KEY_ID,
  secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY,
  region: process.env.AWS_REGION,
});

const S3_BUCKET_NAME = process.env.S3_BUCKET_NAME3;

// Multer 설정 (메모리 스토리지)
const allowedExtensions = ['.jpg', '.jpeg', '.png', '.gif'];
const fileFilter = (req, file, cb) => {
  const ext = require('path').extname(file.originalname).toLowerCase();
  if (allowedExtensions.includes(ext)) cb(null, true);
  else cb(new Error('허용되지 않는 파일 형식입니다.'));
};

const upload = multer({
  storage: multer.memoryStorage(),
  fileFilter,
  limits: { fileSize: 10 * 1024 * 1024 }, // 10MB
});

// GET /job_post - 목록
router.get('/', async (req, res) => {
  try {
    const { page = 1, size = 20, type, post_mode, q, user_id, user_type, author_id, author_type, history_mode } = req.query;
    const limit = Math.min(parseInt(size, 10) || 20, 100);
    const offset = Math.max(((parseInt(page, 10) || 1) - 1) * limit, 0);

    const filters = [];
    const params = [];

    if (type) {
      filters.push('jp.type = ?');
      params.push(type);
    }
    if (post_mode) {
      filters.push('jp.post_mode = ?');
      params.push(post_mode);
    }
    if (q) {
      filters.push('(jp.title LIKE ? OR jp.content LIKE ?)');
      params.push(`%${q}%`, `%${q}%`);
    }

    // 내 작성글 필터링
    if (author_id && author_type) {
      if (author_type === 'corp') {
        filters.push("jp.author_type = 'corp' AND jp.author_corp_id = ?");
        params.push(author_id);
      } else if (author_type === 'user') {
        filters.push("jp.author_type = 'user' AND jp.author_user_id = ?");
        params.push(author_id);
      }
    } else if (user_id && user_type) {
      // ✅ 히스토리 탭: 지원한 게시물 OR 작성자가 수락한 지원이 있는 게시물은 status 관계없이 표시
      filters.push("(jp.status = 'open' OR ja.id IS NOT NULL OR ja_author.id IS NOT NULL)");
    } else {
      // 내 작성글이 아니면 'open' 상태만 표시
      filters.push("jp.status = 'open'");
    }

    // 숨김 처리된 게시물 제외 (is_hidden = 1인 게시물)
    // 단, 내 작성글 조회 또는 내가 작성한 게시물은 숨김 상태여도 표시
    if (author_id && author_type) {
      // 내 작성글 조회 시에는 숨김 게시물도 표시 (필터 추가 안함)
    } else if (user_id && user_type) {
      // 로그인한 경우: 내가 작성한 게시물은 숨김이어도 표시, 나머지는 숨김 제외
      if (user_type === 'user') {
        filters.push("(jp.is_hidden IS NULL OR jp.is_hidden = 0 OR (jp.author_type = 'user' AND jp.author_user_id = ?))");
        params.push(user_id);
      } else {
        filters.push("(jp.is_hidden IS NULL OR jp.is_hidden = 0 OR (jp.author_type = 'corp' AND jp.author_corp_id = ?))");
        params.push(user_id);
      }
    } else {
      // 비로그인: 숨김 게시물 제외
      filters.push("(jp.is_hidden IS NULL OR jp.is_hidden = 0)");
    }

    // user_id가 있는 경우 지원 상태 정보도 함께 조회
    let joinClause = '';
    let selectClause = 'jp.id, jp.author_type, jp.author_corp_id, jp.author_user_id, jp.type, jp.title, jp.location_text, jp.pay_amount, jp.pay_unit, jp.work_date_from, jp.work_date_to, jp.slots, jp.views, jp.created_at, jp.image_url, jp.image_key, jp.post_mode, jp.status, jp.is_hidden';
    let joinParams = [];

    if (user_id && user_type) {
      // 1. 내가 지원한 게시물 조회
      joinClause = `LEFT JOIN job_apply ja ON jp.id = ja.post_id AND ja.user_id = ? AND ja.user_type = ?`;
      // 2. 내가 작성한 게시물에 수락된 지원이 있는지 조회
      joinClause += ` LEFT JOIN job_apply ja_author ON jp.id = ja_author.post_id AND ja_author.status = 'accepted'
                      AND ((jp.author_type = 'corp' AND jp.author_corp_id = ? AND ? = 'corp')
                        OR (jp.author_type = 'user' AND jp.author_user_id = ? AND ? = 'user'))`;
      selectClause += ', ja.id as apply_id, ja.status as application_status, ja.transaction_status as transaction_status';
      selectClause += ', ja_author.id as author_accepted_apply_id, ja_author.status as author_accepted_status, ja_author.transaction_status as author_transaction_status';
      selectClause += ', ja.updated_at as apply_updated_at, ja_author.updated_at as author_apply_updated_at';
      joinParams = [user_id, user_type, user_id, user_type, user_id, user_type];
    }

    const where = filters.length ? `WHERE ${filters.join(' AND ')}` : '';

    // 히스토리 모드: 거래 상태 우선순위로 정렬 (1.거래중, 2.진행중, 3.거래완료)
    // 일반 모드: 게시물 생성 시간 기준 정렬
    let orderBy = 'jp.created_at DESC';
    if (history_mode === 'true' && user_id && user_type) {
      // 거래 상태 우선순위: 거래중(1) > 진행중(2) > 거래완료(3) > 취소(4)
      // 같은 우선순위 내에서는 최신 변경순
      orderBy = `
        CASE
          WHEN COALESCE(ja.transaction_status, ja_author.transaction_status) IN ('in_progress', 'payment_requested', 'payment_confirmed') THEN 1
          WHEN COALESCE(ja.status, ja_author.status) IN ('pending', 'accepted') AND COALESCE(ja.transaction_status, ja_author.transaction_status) IS NULL THEN 2
          WHEN COALESCE(ja.transaction_status, ja_author.transaction_status) = 'completed' THEN 3
          WHEN COALESCE(ja.status, ja_author.status) = 'rejected' OR COALESCE(ja.transaction_status, ja_author.transaction_status) = 'cancelled' THEN 4
          ELSE 5
        END ASC,
        GREATEST(COALESCE(ja.updated_at, jp.created_at), COALESCE(ja_author.updated_at, jp.created_at)) DESC`;
    }

    const sql = `
      SELECT ${selectClause}
      FROM job_post jp
      ${joinClause}
      ${where}
      ORDER BY ${orderBy}
      LIMIT ? OFFSET ?`;

    const rows = await db.query(sql, [...joinParams, ...params, limit, offset]);
    console.log('[job_post][list] 조회된 게시글 수:', rows[0]?.length || 0);
    if (rows[0] && rows[0].length > 0) {
      console.log('[job_post][list] 첫 번째 게시글 데이터:', JSON.stringify(rows[0][0], null, 2));
    }
    res.json(rows[0] || []);
  } catch (e) {
    console.error('[job_post][list] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// GET /job_post/:id - 상세
router.get('/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { user_id, user_type } = req.query; // 현재 사용자 정보 (선택적)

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

    const post = rows[0];

    // 작성자의 리뷰 통계 조회
    let reviewStats = null;
    if (post.author_type === 'corp' && post.author_corp_id) {
      // 기업 작성자 - 구매자로서 받은 리뷰 (판매자가 남긴 리뷰)
      const [stats] = await db.query(
        `SELECT
          SUM(seller_detailed) as sellerDetailed,
          SUM(seller_response) as sellerResponse,
          SUM(seller_payment) as sellerPayment,
          SUM(seller_kind) as sellerKind,
          SUM(seller_timekeeping) as sellerTimekeeping,
          COUNT(*) as totalReviews
        FROM job_review
        WHERE target_type = 'corp' AND target_id = ?`,
        [post.author_corp_id]
      );

      const result = stats[0] || {};
      reviewStats = {
        sellerDetailed: parseInt(result.sellerDetailed) || 0,
        sellerResponse: parseInt(result.sellerResponse) || 0,
        sellerPayment: parseInt(result.sellerPayment) || 0,
        sellerKind: parseInt(result.sellerKind) || 0,
        sellerTimekeeping: parseInt(result.sellerTimekeeping) || 0,
        totalReviews: parseInt(result.totalReviews) || 0
      };
    } else if (post.author_type === 'user' && post.author_user_id) {
      // 유저 작성자 - 판매자로서 받은 리뷰 (구매자가 남긴 리뷰)
      const [stats] = await db.query(
        `SELECT
          SUM(buyer_kind) as buyerKind,
          SUM(buyer_response) as buyerResponse,
          SUM(buyer_skilled) as buyerSkilled,
          SUM(buyer_punctual) as buyerPunctual,
          SUM(buyer_rehire) as buyerRehire,
          COUNT(*) as totalReviews
        FROM job_review
        WHERE target_type = 'user' AND target_id = ?`,
        [post.author_user_id]
      );

      const result = stats[0] || {};
      reviewStats = {
        buyerKind: parseInt(result.buyerKind) || 0,
        buyerResponse: parseInt(result.buyerResponse) || 0,
        buyerSkilled: parseInt(result.buyerSkilled) || 0,
        buyerPunctual: parseInt(result.buyerPunctual) || 0,
        buyerRehire: parseInt(result.buyerRehire) || 0,
        totalReviews: parseInt(result.totalReviews) || 0
      };
    }

    // 현재 사용자의 지원 상태 조회 (user_id와 user_type이 제공된 경우)
    let applyInfo = null;
    if (user_id && user_type) {
      // 작성자인 경우: 자신이 작성한 게시물에 지원한 사람의 정보를 조회
      // 지원자인 경우: 자신이 지원한 정보를 조회
      const isAuthor = (post.author_type === 'user' && post.author_user_id == user_id && user_type === 'user') ||
                       (post.author_type === 'corp' && post.author_corp_id == user_id && user_type === 'corp');
      
      let query;
      let params;
      
      if (isAuthor) {
        // 작성자인 경우: 자신의 게시물에 지원한 사람의 정보 조회
        // 작성자가 user인 경우: 지원한 corp의 정보
        // 작성자가 corp인 경우: 지원한 user의 정보
        query = `SELECT id, status, payment_requested_by_worker, payment_confirmed_by_employer,
                 cancel_requested_by_worker, cancel_requested_by_employer, transaction_status,
                 worker_review_completed, employer_review_completed, cancel_requested_at
                 FROM job_apply
                 WHERE post_id = ? AND status = 'accepted'
                 ORDER BY created_at DESC LIMIT 1`;
        params = [id];
      } else {
        // 지원자인 경우: 자신이 지원한 정보 조회
        // job_apply 테이블에는 corp_id 컬럼이 없고, user_id와 user_type만 있음
        // user_type이 'corp'인 경우에도 user_id에 corp_id가 저장되어 있음
        query = `SELECT id, status, payment_requested_by_worker, payment_confirmed_by_employer,
                 cancel_requested_by_worker, cancel_requested_by_employer, transaction_status,
                 worker_review_completed, employer_review_completed, cancel_requested_at
                 FROM job_apply
                 WHERE post_id = ? AND user_id = ? AND user_type = ?
                 ORDER BY created_at DESC LIMIT 1`;
        params = [id, user_id, user_type];
      }

      const [applyRows] = await db.query(query, params);
      if (applyRows.length > 0) {
        const row = applyRows[0];

        // 24시간 경과 시 취소 요청 자동 초기화
        let cancelRequestedByWorker = row.cancel_requested_by_worker === 1;
        let cancelRequestedByEmployer = row.cancel_requested_by_employer === 1;

        if (row.cancel_requested_at && (cancelRequestedByWorker || cancelRequestedByEmployer)) {
          const cancelRequestedAt = new Date(row.cancel_requested_at);
          const now = new Date();
          const hoursDiff = (now - cancelRequestedAt) / (1000 * 60 * 60);

          if (hoursDiff >= 24) {
            // 24시간 경과 - 취소 요청 초기화
            await db.query(
              `UPDATE job_apply SET
                cancel_requested_by_worker = 0,
                cancel_requested_by_employer = 0,
                cancel_requested_at = NULL
              WHERE id = ?`,
              [row.id]
            );
            cancelRequestedByWorker = false;
            cancelRequestedByEmployer = false;
            console.log(`🔔 [상세조회] 24시간 경과로 취소 요청 자동 초기화 - applyId: ${row.id}`);
          }
        }

        applyInfo = {
          id: row.id,
          status: row.status,
          paymentRequestedByWorker: row.payment_requested_by_worker === 1,
          paymentConfirmedByEmployer: row.payment_confirmed_by_employer === 1,
          cancelRequestedByWorker: cancelRequestedByWorker,
          cancelRequestedByEmployer: cancelRequestedByEmployer,
          transactionStatus: row.transaction_status,
          workerReviewCompleted: row.worker_review_completed === 1,
          employerReviewCompleted: row.employer_review_completed === 1
        };
      }
    }

    res.json({
      ...post,
      reviewStats,
      applyInfo
    });
  } catch (e) {
    console.error('[job_post][detail] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// POST /job_post - 생성 (corp 또는 user)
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
      slots = 1,
      image_url = null,
      image_key = null,
      post_mode = '도와드림'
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

    console.log('[job_post][create] 요청 데이터:', {
      author_type, author_corp_id, author_user_id, type, title, 
      location_text, pay_amount, pay_unit, image_url, image_key
    });

    // 먼저 기본 필드만으로 INSERT 시도 (컬럼 존재 여부와 관계없이)
    let insertQuery = `INSERT INTO job_post (
      author_type, author_corp_id, author_user_id, type, title, content, category_id,
      location_text, latitude, longitude, pay_amount, pay_unit, work_date_from, work_date_to,
      slots, post_mode, status
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'open')`;

    let insertParams = [
      author_type, author_corp_id, author_user_id, type, title, content, category_id,
      location_text, latitude, longitude, pay_amount, pay_unit, work_date_from, work_date_to,
      slots, post_mode
    ];

    // image_url과 image_key가 있으면 쿼리에 추가
    if (image_url || image_key) {
      insertQuery = `INSERT INTO job_post (
        author_type, author_corp_id, author_user_id, type, title, content, category_id,
        location_text, latitude, longitude, pay_amount, pay_unit, work_date_from, work_date_to,
        slots, image_url, image_key, post_mode, status
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'open')`;

      insertParams = [
        author_type, author_corp_id, author_user_id, type, title, content, category_id,
        location_text, latitude, longitude, pay_amount, pay_unit, work_date_from, work_date_to,
        slots, image_url, image_key, post_mode
      ];
    }

    console.log('[job_post][create] SQL 실행:', insertQuery);
    console.log('[job_post][create] Parameters:', insertParams);

    const [result] = await db.query(insertQuery, insertParams);

    console.log('[job_post][create] 게시글 생성 완료, ID:', result.insertId);

    res.status(201).json({ id: result.insertId });
  } catch (e) {
    console.error('[job_post][create] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// PUT /job_post/:id - 게시글 수정
router.put('/:id', async (req, res) => {
  try {
    const postId = req.params.id;
    const {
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
      slots = 1,
      image_url = null,
      image_key = null,
      work_style = null,
      work_days = null
    } = req.body || {};

    if (!type || !title || !content) {
      return res.status(400).json({ error: 'missing_required_fields' });
    }

    console.log('[job_post][update] 게시글 수정 요청 - ID:', postId);
    console.log('[job_post][update] 요청 데이터:', {
      type, title, location_text, pay_amount, pay_unit,
      image_url, image_key, work_style, work_days
    });

    // 기존 게시글 정보 조회 (이미지 삭제를 위해)
    const [existingPosts] = await db.query(
      'SELECT image_key FROM job_post WHERE id = ?',
      [postId]
    );

    if (existingPosts.length === 0) {
      return res.status(404).json({ error: 'post_not_found' });
    }

    const existingPost = existingPosts[0];

    // 활성 지원자가 있는지 확인 (rejected가 아닌 지원자가 있으면 수정 불가)
    const [activeApplications] = await db.query(
      `SELECT id FROM job_apply WHERE post_id = ? AND status != 'rejected'`,
      [postId]
    );

    if (activeApplications.length > 0) {
      console.log('[job_post][update] 활성 지원자가 있는 게시글 수정 시도 차단 - ID:', postId);
      return res.status(403).json({ error: 'cannot_edit_with_applicants', message: '지원자가 있는 게시글은 수정할 수 없습니다.' });
    }

    // 새 이미지가 업로드되었고, 기존 이미지가 있으면 S3에서 삭제
    if (image_key && existingPost.image_key && image_key !== existingPost.image_key) {
      try {
        console.log('[job_post][update] 기존 이미지 삭제 시도 - Key:', existingPost.image_key);
        await s3.deleteObject({
          Bucket: S3_BUCKET_NAME,
          Key: existingPost.image_key
        }).promise();
        console.log('[job_post][update] 기존 이미지 삭제 완료');
      } catch (deleteErr) {
        console.error('[job_post][update] 기존 이미지 삭제 실패:', deleteErr);
        // 이미지 삭제 실패해도 업데이트는 계속 진행
      }
    }

    // UPDATE 쿼리 구성
    const updateFields = [];
    const updateParams = [];

    updateFields.push('type = ?', 'title = ?', 'content = ?');
    updateParams.push(type, title, content);

    if (category_id !== null) {
      updateFields.push('category_id = ?');
      updateParams.push(category_id);
    }

    if (location_text !== null) {
      updateFields.push('location_text = ?');
      updateParams.push(location_text);
    }

    if (latitude !== null) {
      updateFields.push('latitude = ?');
      updateParams.push(latitude);
    }

    if (longitude !== null) {
      updateFields.push('longitude = ?');
      updateParams.push(longitude);
    }

    if (pay_amount !== null) {
      updateFields.push('pay_amount = ?');
      updateParams.push(pay_amount);
    }

    if (pay_unit !== null) {
      updateFields.push('pay_unit = ?');
      updateParams.push(pay_unit);
    }

    if (work_date_from !== null) {
      updateFields.push('work_date_from = ?');
      updateParams.push(work_date_from);
    }

    if (work_date_to !== null) {
      updateFields.push('work_date_to = ?');
      updateParams.push(work_date_to);
    }

    if (slots !== null) {
      updateFields.push('slots = ?');
      updateParams.push(slots);
    }

    if (work_style !== null) {
      updateFields.push('work_style = ?');
      updateParams.push(work_style);
    }

    if (work_days !== null) {
      updateFields.push('work_days = ?');
      updateParams.push(work_days);
    }

    // 이미지 필드 업데이트 (새 이미지가 있을 때만)
    if (image_url !== null) {
      updateFields.push('image_url = ?');
      updateParams.push(image_url);
    }

    if (image_key !== null) {
      updateFields.push('image_key = ?');
      updateParams.push(image_key);
    }

    // WHERE 절에 사용할 postId 추가
    updateParams.push(postId);

    const updateQuery = `UPDATE job_post SET ${updateFields.join(', ')} WHERE id = ?`;

    console.log('[job_post][update] SQL 실행:', updateQuery);
    console.log('[job_post][update] Parameters:', updateParams);

    await db.query(updateQuery, updateParams);

    console.log('[job_post][update] 게시글 수정 완료 - ID:', postId);

    res.status(200).json({ success: true, id: postId });
  } catch (e) {
    console.error('[job_post][update] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// POST /job_post/upload-image - 이미지 업로드
router.post('/upload-image', (req, res) => {
  console.log('[job_post][upload-image] ===== 요청 시작 =====');
  
  // multer 미들웨어를 명시적으로 호출
  upload.single('image')(req, res, async (err) => {
    try {
      // multer 에러 처리
      if (err) {
        console.error('[job_post][upload-image] Multer 에러:', err.message);
        return res.status(400).json({ error: 'upload_error', message: err.message });
      }

      console.log('[job_post][upload-image] Multer 처리 완료');
      console.log('[job_post][upload-image] req.body:', req.body);
      console.log('[job_post][upload-image] req.file:', req.file ? {
        fieldname: req.file.fieldname,
        originalname: req.file.originalname,
        mimetype: req.file.mimetype,
        size: req.file.size
      } : 'null');
      
      const file = req.file;
      if (!file) {
        console.log('[job_post][upload-image] ❌ 파일 없음');
        return res.status(400).json({ error: 'image_file_required' });
      }

      const { author_id, author_type = 'user' } = req.body;
      if (!author_id) {
        console.log('[job_post][upload-image] ❌ author_id 없음');
        return res.status(400).json({ error: 'author_id_required' });
      }

      // 파일 키 생성
      const timestamp = Date.now();
      const uuid = uuidv4();
      const ext = file.originalname.split('.').pop().toLowerCase();
      const baseName = `job_post/${author_type}/${author_id}/${timestamp}-${uuid}`;
      const originalKey = `${baseName}-original.${ext}`;
      const compressedKey = `${baseName}-compressed.jpg`;

      console.log('[job_post][upload-image] 원본 파일 업로드 시작:', originalKey);

      // 원본 업로드
      const originalS3 = await s3.upload({
        Bucket: S3_BUCKET_NAME,
        Key: originalKey,
        Body: file.buffer,
        ContentType: file.mimetype,
      }).promise();

      console.log('[job_post][upload-image] 원본 업로드 완료:', originalS3.Location);
      console.log('[job_post][upload-image] 이미지 압축 시작');

      // 이미지 압축
      const compressedBuffer = await sharp(file.buffer)
        .resize({ width: 1280, withoutEnlargement: true })
        .jpeg({ quality: 80 })
        .toBuffer();

      console.log('[job_post][upload-image] 압축 완료, S3 업로드 시작');

      // 압축 파일 업로드
      const compressedS3 = await s3.upload({
        Bucket: S3_BUCKET_NAME,
        Key: compressedKey,
        Body: compressedBuffer,
        ContentType: 'image/jpeg',
      }).promise();

      console.log('[job_post][upload-image] 압축본 업로드 완료:', compressedS3.Location);

      res.status(200).json({
        success: true,
        originalUrl: originalS3.Location,
        compressedUrl: compressedS3.Location,
        originalKey,
        compressedKey,
      });
    } catch (e) {
      console.error('[job_post][upload-image] S3 업로드 에러:', e);
      res.status(500).json({ error: 'internal_error', message: e.message });
    }
  });
});

// POST /job_post/upload-image-base64 - Base64 이미지 업로드
router.post('/upload-image-base64', async (req, res) => {
  try {
    console.log('[job_post][upload-image-base64] 요청 도착');
    
    const { author_id, author_type = 'user', image_base64, filename } = req.body;
    
    if (!author_id || !image_base64 || !filename) {
      console.log('[job_post][upload-image-base64] ❌ 필수 파라미터 누락');
      return res.status(400).json({ error: 'missing_parameters' });
    }

    console.log('[job_post][upload-image-base64] author_id:', author_id, 'author_type:', author_type, 'filename:', filename);

    // Base64 디코딩
    const buffer = Buffer.from(image_base64, 'base64');
    console.log('[job_post][upload-image-base64] Buffer 크기:', buffer.length);

    // 파일 키 생성
    const timestamp = Date.now();
    const uuid = uuidv4();
    const ext = filename.split('.').pop().toLowerCase();
    const baseName = `job_post/${author_type}/${author_id}/${timestamp}-${uuid}`;
    const originalKey = `${baseName}-original.${ext}`;
    const compressedKey = `${baseName}-compressed.jpg`;

    console.log('[job_post][upload-image-base64] 원본 파일 업로드 시작:', originalKey);

    // 원본 업로드
    const originalS3 = await s3.upload({
      Bucket: S3_BUCKET_NAME,
      Key: originalKey,
      Body: buffer,
      ContentType: `image/${ext}`,
    }).promise();

    console.log('[job_post][upload-image-base64] 원본 업로드 완료:', originalS3.Location);
    console.log('[job_post][upload-image-base64] 이미지 압축 시작');

    // 이미지 압축
    const compressedBuffer = await sharp(buffer)
      .resize({ width: 1280, withoutEnlargement: true })
      .jpeg({ quality: 80 })
      .toBuffer();

    console.log('[job_post][upload-image-base64] 압축 완료, S3 업로드 시작');

    // 압축 파일 업로드
    const compressedS3 = await s3.upload({
      Bucket: S3_BUCKET_NAME,
      Key: compressedKey,
      Body: compressedBuffer,
      ContentType: 'image/jpeg',
    }).promise();

    console.log('[job_post][upload-image-base64] 압축본 업로드 완료:', compressedS3.Location);

    res.status(200).json({
      success: true,
      originalUrl: originalS3.Location,
      compressedUrl: compressedS3.Location,
      originalKey,
      compressedKey,
    });
  } catch (e) {
    console.error('[job_post][upload-image-base64] 에러:', e);
    res.status(500).json({ error: 'internal_error', message: e.message });
  }
});

// GET /job_post/image/:key - 이미지 프록시 (S3 권한 문제 해결용)
router.get('/image/:key', async (req, res) => {
  try {
    // URL에서 이미지 키 추출 및 디코딩
    const key = decodeURIComponent(req.params.key);
    console.log('[job_post][image-proxy] 요청된 이미지 키:', key);
    
    // S3에서 이미지 가져오기
    const s3Object = await s3.getObject({
      Bucket: S3_BUCKET_NAME,
      Key: key,
    }).promise();
    
    // Content-Type 설정
    const contentType = s3Object.ContentType || 'image/jpeg';
    
    // CORS 헤더 설정
    res.set({
      'Content-Type': contentType,
      'Cache-Control': 'public, max-age=31536000', // 1년 캐시
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET',
      'Access-Control-Allow-Headers': 'Content-Type',
    });
    
    // 이미지 데이터 전송
    res.send(s3Object.Body);
  } catch (e) {
    console.error('[job_post][image-proxy] 에러:', e);
    res.status(404).json({ error: 'image_not_found' });
  }
});

// POST /job_post/:id/apply - 지원 (user)
router.post('/:id/apply', async (req, res) => {
  try {
    const { id } = req.params; // post_id
    const { user_id, corp_id, message = null } = req.body || {};
    if (!user_id && !corp_id) return res.status(400).json({ error: 'user_id_or_corp_id_required' });
    
    // 지원자 정보 설정
    const applicantId = user_id ? String(user_id) : String(corp_id);
    const applicantType = user_id ? 'user' : 'corp';

    try {
      const [result] = await db.query(
        `INSERT INTO job_apply (post_id, user_id, user_type, message, status)
         VALUES (?, ?, ?, ?, 'applied')`,
        [id, applicantId, applicantType, message]
      );

      // 지원 성공 시 게시물 작성자에게 알림 전송
      try {
        // 게시물 정보 조회
        const [postRows] = await db.query(
          `SELECT title, author_user_id, author_corp_id FROM job_post WHERE id = ?`,
          [id]
        );
        
        if (postRows.length > 0) {
          const post = postRows[0];
          const postTitle = post.title || '게시물';
          
          // 지원자 정보 조회 (사용자명 마스킹 처리)
          let applicantName = '지원자';
          let userType = applicantType;
          
          if (applicantType === 'user') {
            // 일반 사용자 - users 테이블에서 name 조회
            const [userRows] = await db.query(
              `SELECT name FROM users WHERE id = ?`,
              [applicantId]
            );
            
            if (userRows.length > 0) {
              const name = userRows[0].name;
              // 첫 글자만 표시하고 나머지는 ** 처리 (예: 신**)
              applicantName = name.length > 0 ? name[0] + '**' : name;
            }
          } else if (applicantType === 'corp') {
            // 기업 - company 테이블에서 business_name 조회
            const [corpRows] = await db.query(
              `SELECT business_name FROM company WHERE id = ?`,
              [applicantId]
            );
            
            if (corpRows.length > 0) {
              applicantName = corpRows[0].business_name; // 기업명 전체 노출
            }
          }
          
          // 게시물 작성자 타입 확인 및 알림 전송 (하나만)
          console.log(`🔔 [게시물 작성자 확인] author_user_id:${post.author_user_id}, author_corp_id:${post.author_corp_id}`);
          
          if (post.author_user_id) {
            // 게시물 작성자가 user인 경우
            console.log(`🔔 [알림 전송 시작] user → user:${post.author_user_id}, sender:${userType}:${applicantId}`);
            await sendNotification({
              typeCode: 'job_apply',
              targetType: 'user',
              targetId: post.author_user_id,
              senderType: userType,
              senderId: applicantId,
              variables: { user: applicantName, postTitle: postTitle, job_post_id: id },
              linkUrl: `/job_post_detail?postId=${id}`
            });
            console.log(`🔔 [알림 전송 완료] user → user:${post.author_user_id}`);
          } else if (post.author_corp_id) {
            // 게시물 작성자가 corp인 경우
            console.log(`🔔 [알림 전송 시작] corp → corp:${post.author_corp_id}, sender:${userType}:${applicantId}`);
            await sendNotification({
              typeCode: 'job_apply',
              targetType: 'corp',
              targetId: post.author_corp_id,
              senderType: userType,
              senderId: applicantId,
              variables: { user: applicantName, postTitle: postTitle, job_post_id: id },
              linkUrl: `/job_post_detail?postId=${id}`
            });
            console.log(`🔔 [알림 전송 완료] corp → corp:${post.author_corp_id}`);
          }
          
          console.log(`🔔 지원 알림 전송 완료: ${applicantName}(${userType})이 ${postTitle}에 지원`);

          // ✅ WebSocket으로 실시간 지원 상태 업데이트 전송
          try {
            const io = req.app.get('io');
            if (io) {
              // 지원자에게 전송
              io.emit('job_application_updated', {
                userId: applicantType === 'user' ? applicantId : null,
                corpId: applicantType === 'corp' ? applicantId : null,
                postId: id,
                status: 'applied'
              });

              // 게시물 작성자에게도 전송
              io.emit('job_application_updated', {
                userId: post.author_user_id || null,
                corpId: post.author_corp_id || null,
                postId: id,
                status: 'applied'
              });

              console.log(`📡 [WebSocket] 지원 상태 업데이트 전송 완료 - postId: ${id}`);
            }
          } catch (wsError) {
            console.error('📡 [WebSocket] 지원 상태 업데이트 전송 실패:', wsError);
          }
        }
      } catch (notificationError) {
        console.error('🔔 지원 알림 전송 실패:', notificationError);
        // 알림 실패해도 지원은 성공으로 처리
      }

      return res.status(201).json({ id: result.insertId });
    } catch (err) {
      if (err && err.code === 'ER_DUP_ENTRY') {
        return res.status(409).json({ error: 'already_applied' });
      }
      throw err;
    }
  } catch (e) {
    console.error('[job_post][apply] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// POST /job_post/:id/hide - 게시물 숨기기 (작성자만 가능, 모든 사람에게 숨김)
router.post('/:id/hide', async (req, res) => {
  try {
    const postId = req.params.id;
    const { user_id, user_type } = req.body;

    if (!user_id || !user_type) {
      return res.status(400).json({ error: 'user_id and user_type are required' });
    }

    if (!['user', 'corp'].includes(user_type)) {
      return res.status(400).json({ error: 'invalid user_type' });
    }

    // 게시물 존재 여부 및 작성자 확인
    const [postCheck] = await db.query(
      'SELECT id, author_type, author_user_id, author_corp_id, is_hidden FROM job_post WHERE id = ?',
      [postId]
    );

    if (postCheck.length === 0) {
      return res.status(404).json({ error: 'post_not_found' });
    }

    const post = postCheck[0];

    // 작성자 확인
    const isAuthor = (post.author_type === 'user' && post.author_user_id == user_id && user_type === 'user') ||
                     (post.author_type === 'corp' && post.author_corp_id == user_id && user_type === 'corp');

    if (!isAuthor) {
      return res.status(403).json({ error: 'not_author', message: '작성자만 게시글을 숨길 수 있습니다.' });
    }

    // 이미 숨김 처리된 게시물인지 확인
    if (post.is_hidden === 1) {
      return res.status(409).json({ error: 'already_hidden' });
    }

    // 숨김 처리 (is_hidden 컬럼 업데이트)
    await db.query(
      'UPDATE job_post SET is_hidden = 1 WHERE id = ?',
      [postId]
    );

    console.log(`[job_post][hide] 게시물 ${postId} 숨김 처리 완료 (${user_type}:${user_id})`);
    res.json({ success: true, message: 'Post hidden successfully' });

  } catch (e) {
    console.error('[job_post][hide] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// DELETE /job_post/:id/hide - 게시물 숨김 해제 (작성자만 가능)
router.delete('/:id/hide', async (req, res) => {
  try {
    const postId = req.params.id;
    const { user_id, user_type } = req.body;

    if (!user_id || !user_type) {
      return res.status(400).json({ error: 'user_id and user_type are required' });
    }

    if (!['user', 'corp'].includes(user_type)) {
      return res.status(400).json({ error: 'invalid user_type' });
    }

    // 게시물 존재 여부 및 작성자 확인
    const [postCheck] = await db.query(
      'SELECT id, author_type, author_user_id, author_corp_id, is_hidden FROM job_post WHERE id = ?',
      [postId]
    );

    if (postCheck.length === 0) {
      return res.status(404).json({ error: 'post_not_found' });
    }

    const post = postCheck[0];

    // 작성자 확인
    const isAuthor = (post.author_type === 'user' && post.author_user_id == user_id && user_type === 'user') ||
                     (post.author_type === 'corp' && post.author_corp_id == user_id && user_type === 'corp');

    if (!isAuthor) {
      return res.status(403).json({ error: 'not_author', message: '작성자만 게시글 숨김을 해제할 수 있습니다.' });
    }

    // 숨김 상태가 아닌 경우
    if (post.is_hidden !== 1) {
      return res.status(409).json({ error: 'not_hidden' });
    }

    // 숨김 해제 (is_hidden 컬럼 업데이트)
    await db.query(
      'UPDATE job_post SET is_hidden = 0 WHERE id = ?',
      [postId]
    );

    console.log(`[job_post][unhide] 게시물 ${postId} 숨김 해제 완료 (${user_type}:${user_id})`);
    res.json({ success: true, message: 'Post unhidden successfully' });

  } catch (e) {
    console.error('[job_post][unhide] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// DELETE /job_post/:id - 게시물 삭제 (작성자만, 지원자가 없을 때만 가능)
router.delete('/:id', async (req, res) => {
  try {
    const postId = req.params.id;
    // body 또는 query에서 파라미터 받기
    const user_id = req.body?.user_id || req.query?.user_id;
    const user_type = req.body?.user_type || req.query?.user_type;

    if (!user_id || !user_type) {
      return res.status(400).json({ error: 'user_id and user_type are required' });
    }

    if (!['user', 'corp'].includes(user_type)) {
      return res.status(400).json({ error: 'invalid user_type' });
    }

    // 게시물 존재 여부 및 작성자 확인
    const [postCheck] = await db.query(
      'SELECT id, author_type, author_user_id, author_corp_id, image_key FROM job_post WHERE id = ?',
      [postId]
    );

    if (postCheck.length === 0) {
      return res.status(404).json({ error: 'post_not_found' });
    }

    const post = postCheck[0];

    // 작성자 확인
    const isAuthor = (post.author_type === 'user' && post.author_user_id == user_id && user_type === 'user') ||
                     (post.author_type === 'corp' && post.author_corp_id == user_id && user_type === 'corp');

    if (!isAuthor) {
      return res.status(403).json({ error: 'not_author', message: '작성자만 게시물을 삭제할 수 있습니다.' });
    }

    // 지원자가 있는지 확인 (rejected 상태 제외)
    const [applicants] = await db.query(
      "SELECT id FROM job_apply WHERE post_id = ? AND status != 'rejected'",
      [postId]
    );

    if (applicants.length > 0) {
      return res.status(400).json({ error: 'has_applicants', message: '지원자가 있는 게시물은 삭제할 수 없습니다.' });
    }

    // S3 이미지 삭제 (image_key가 있는 경우)
    if (post.image_key) {
      try {
        await s3.deleteObject({
          Bucket: S3_BUCKET_NAME,
          Key: post.image_key,
        }).promise();
        console.log(`[job_post][delete] S3 이미지 삭제 완료: ${post.image_key}`);
      } catch (s3Err) {
        console.error('[job_post][delete] S3 이미지 삭제 실패:', s3Err);
        // S3 삭제 실패해도 게시물 삭제는 진행
      }
    }

    // 관련 지원 기록 삭제 (rejected 상태의 지원만 남아있을 수 있음)
    await db.query('DELETE FROM job_apply WHERE post_id = ?', [postId]);

    // 게시물 삭제
    await db.query('DELETE FROM job_post WHERE id = ?', [postId]);

    console.log(`[job_post][delete] 게시물 ${postId} 삭제 완료 (${user_type}:${user_id})`);
    res.json({ success: true, message: 'Post deleted successfully' });

  } catch (e) {
    console.error('[job_post][delete] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// GET /job_post/hidden - 내가 숨긴 게시물 목록 조회 (작성자 본인의 숨긴 게시물)
router.get('/hidden', async (req, res) => {
  try {
    const { user_id, user_type, page = 1, size = 20 } = req.query;

    if (!user_id || !user_type) {
      return res.status(400).json({ error: 'user_id and user_type are required' });
    }

    if (!['user', 'corp'].includes(user_type)) {
      return res.status(400).json({ error: 'invalid user_type' });
    }

    const limit = Math.min(parseInt(size, 10) || 20, 100);
    const offset = Math.max(((parseInt(page, 10) || 1) - 1) * limit, 0);

    // 내가 작성한 숨긴 게시물 조회
    let whereClause = '';
    const params = [];

    if (user_type === 'user') {
      whereClause = "jp.author_type = 'user' AND jp.author_user_id = ?";
      params.push(user_id);
    } else {
      whereClause = "jp.author_type = 'corp' AND jp.author_corp_id = ?";
      params.push(user_id);
    }

    const sql = `
      SELECT jp.id, jp.author_type, jp.author_corp_id, jp.author_user_id, jp.type, jp.title,
             jp.location_text, jp.pay_amount, jp.pay_unit, jp.work_date_from, jp.work_date_to,
             jp.slots, jp.views, jp.created_at, jp.image_url, jp.image_key, jp.is_hidden
      FROM job_post jp
      WHERE ${whereClause} AND jp.is_hidden = 1
      ORDER BY jp.created_at DESC
      LIMIT ? OFFSET ?
    `;

    params.push(limit, offset);

    const [rows] = await db.query(sql, params);
    console.log(`[job_post][hidden] 조회된 숨긴 게시물 수: ${rows.length}`);

    res.json(rows);

  } catch (e) {
    console.error('[job_post][hidden] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// ✅ 페이 요청 (지원자) - 새 플로우: 페이 요청 후 리뷰 페이지로 이동
router.post('/apply/:applyId/request-payment', async (req, res) => {
  try {
    const { applyId } = req.params;
    const { user_id, user_type } = req.body;

    // 지원 정보 확인 (user_type과 user_id로 조회)
    const [[apply]] = await db.query(
      'SELECT * FROM job_apply WHERE id = ? AND user_id = ? AND user_type = ? AND status = ?',
      [applyId, user_id, user_type, 'accepted']
    );

    if (!apply) {
      return res.status(404).json({ error: '승인된 지원 정보를 찾을 수 없습니다.' });
    }

    // 페이 요청 업데이트
    await db.query(
      'UPDATE job_apply SET payment_requested_by_worker = 1 WHERE id = ?',
      [applyId]
    );

    // 알림 전송 (작성자에게)
    try {
      const [[post]] = await db.query('SELECT * FROM job_post WHERE id = ?', [apply.post_id]);
      if (post) {
        console.log(`🔔 [페이 요청 알림 전송 시작] post_id: ${post.id}, author_type: ${post.author_type}, author_corp_id: ${post.author_corp_id}, author_user_id: ${post.author_user_id}, post_mode: ${post.post_mode}`);

        // 작성자 타입과 ID 결정 (author_type 기반으로 정확하게 판단)
        const authorType = post.author_type;
        const authorId = authorType === 'corp' ? post.author_corp_id : post.author_user_id;

        if (authorId) {
          // 발신자 이름 조회
          let senderName = '';
          if (user_type === 'user') {
            const [[userRow]] = await db.query('SELECT name FROM users WHERE id = ?', [user_id]);
            senderName = userRow?.name ? (userRow.name.length > 0 ? userRow.name[0] + '**' : userRow.name) : '지원자';
          } else {
            const [[corpRow]] = await db.query('SELECT business_name FROM company WHERE id = ?', [user_id]);
            senderName = corpRow?.business_name || '지원자';
          }

          console.log(`🔔 [페이 요청 알림] ${authorType}:${authorId}에게 전송, sender:${user_type}:${user_id}`);
          await sendNotification({
            typeCode: 'payment_requested',
            targetType: authorType,
            targetId: authorId,
            senderType: user_type,
            senderId: user_id,
            variables: { post_title: post.title, senderName: senderName, job_post_id: post.id },
            linkUrl: `/job_post_detail?postId=${post.id}`
          });
          console.log(`🔔 [페이 요청 알림 전송 완료] ${authorType}:${authorId}`);
        } else {
          console.error(`❌ [페이 요청 알림 실패] 작성자 ID가 없음`);
        }
      } else {
        console.error(`❌ [페이 요청 알림 실패] 게시물을 찾을 수 없음: post_id=${apply.post_id}`);
      }
    } catch (notificationError) {
      console.error('🔔 [페이 요청 알림 전송 실패]', notificationError);
      // 알림 실패해도 페이 요청은 성공으로 처리
    }

    // 새 플로우: 페이 요청 후 리뷰 페이지로 이동해야 함
    res.json({ success: true, goToReview: true });

  } catch (e) {
    console.error('[job_post][request-payment] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// ✅ 지원자 리뷰 완료 처리
router.post('/apply/:applyId/complete-worker-review', async (req, res) => {
  try {
    const { applyId } = req.params;
    const { user_id, user_type } = req.body;

    // 지원 정보 확인
    const [[apply]] = await db.query(
      'SELECT * FROM job_apply WHERE id = ? AND user_id = ? AND user_type = ? AND status = ?',
      [applyId, user_id, user_type, 'accepted']
    );

    if (!apply) {
      return res.status(404).json({ error: '승인된 지원 정보를 찾을 수 없습니다.' });
    }

    // 페이 요청을 먼저 했는지 확인
    if (!apply.payment_requested_by_worker) {
      return res.status(400).json({ error: '먼저 페이 요청을 해야 합니다.' });
    }

    // 리뷰 완료 업데이트
    await db.query(
      'UPDATE job_apply SET worker_review_completed = 1 WHERE id = ?',
      [applyId]
    );

    res.json({ success: true });

  } catch (e) {
    console.error('[job_post][complete-worker-review] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// ✅ 페이 지급 확인 (게시자) - 새 플로우: 지원자가 페이 요청 + 리뷰 완료 후에만 활성화
router.post('/apply/:applyId/confirm-payment', async (req, res) => {
  try {
    const { applyId } = req.params;
    const { user_id, user_type } = req.body;

    // 지원 정보 확인 (작성자인지 확인)
    const [[apply]] = await db.query(
      `SELECT ja.*, jp.author_corp_id, jp.author_user_id, jp.author_type
       FROM job_apply ja
       JOIN job_post jp ON ja.post_id = jp.id
       WHERE ja.id = ? AND ja.status = ?`,
      [applyId, 'accepted']
    );

    if (!apply) {
      return res.status(404).json({ error: '승인된 지원 정보를 찾을 수 없습니다.' });
    }

    // 작성자인지 확인
    const isAuthor = (apply.author_type === 'user' && apply.author_user_id == user_id && user_type === 'user') ||
                     (apply.author_type === 'corp' && apply.author_corp_id == user_id && user_type === 'corp');

    if (!isAuthor) {
      return res.status(403).json({ error: '게시물 작성자만 페이 지급 확인할 수 있습니다.' });
    }

    // 새 플로우: 지원자가 페이 요청 + 리뷰 완료했는지 확인
    if (!apply.payment_requested_by_worker || !apply.worker_review_completed) {
      return res.status(400).json({ error: '지원자가 페이 요청과 리뷰를 완료해야 페이 지급이 가능합니다.' });
    }

    // 페이 지급 확인 업데이트
    await db.query(
      'UPDATE job_apply SET payment_confirmed_by_employer = 1 WHERE id = ?',
      [applyId]
    );

    // 알림 전송 (지원자에게)
    try {
      const [[post]] = await db.query('SELECT * FROM job_post WHERE id = ?', [apply.post_id]);
      if (post) {
        // 발신자(게시자) 이름 조회
        let senderName = '';
        if (user_type === 'user') {
          const [[userRow]] = await db.query('SELECT name FROM users WHERE id = ?', [user_id]);
          senderName = userRow?.name ? (userRow.name.length > 0 ? userRow.name[0] + '**' : userRow.name) : '게시자';
        } else {
          const [[corpRow]] = await db.query('SELECT business_name FROM company WHERE id = ?', [user_id]);
          senderName = corpRow?.business_name || '게시자';
        }

        // 지원자 타입에 따라 알림 전송
        const applicantType = apply.user_type; // job_apply 테이블의 user_type이 지원자 타입
        console.log(`🔔 [페이 지급 확인 알림 전송 시작] applicant:${applicantType}:${apply.user_id}, sender:${user_type}:${user_id}`);
        await sendNotification({
          typeCode: 'payment_confirmed',
          targetType: applicantType,
          targetId: apply.user_id,
          senderType: user_type,
          senderId: user_id,
          variables: { post_title: post.title, senderName: senderName, job_post_id: post.id },
          linkUrl: `/job_post_detail?postId=${post.id}`
        });
        console.log(`🔔 [페이 지급 확인 알림 전송 완료] ${applicantType}:${apply.user_id}`);
      } else {
        console.error(`❌ [페이 지급 확인 알림 실패] 게시물을 찾을 수 없음: post_id=${apply.post_id}`);
      }
    } catch (notificationError) {
      console.error('🔔 [페이 지급 확인 알림 전송 실패]', notificationError);
      // 알림 실패해도 페이 지급 확인은 성공으로 처리
    }

    // 새 플로우: 페이 지급 후 리뷰 페이지로 이동해야 함
    res.json({ success: true, goToReview: true });

  } catch (e) {
    console.error('[job_post][confirm-payment] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// ✅ 게시자 리뷰 완료 처리
router.post('/apply/:applyId/complete-employer-review', async (req, res) => {
  try {
    const { applyId } = req.params;
    const { user_id, user_type } = req.body;

    // 지원 정보 확인 (작성자인지 확인)
    const [[apply]] = await db.query(
      `SELECT ja.*, jp.author_corp_id, jp.author_user_id, jp.author_type
       FROM job_apply ja
       JOIN job_post jp ON ja.post_id = jp.id
       WHERE ja.id = ? AND ja.status = ?`,
      [applyId, 'accepted']
    );

    if (!apply) {
      return res.status(404).json({ error: '승인된 지원 정보를 찾을 수 없습니다.' });
    }

    // 작성자인지 확인
    const isAuthor = (apply.author_type === 'user' && apply.author_user_id == user_id && user_type === 'user') ||
                     (apply.author_type === 'corp' && apply.author_corp_id == user_id && user_type === 'corp');

    if (!isAuthor) {
      return res.status(403).json({ error: '게시물 작성자만 리뷰를 완료할 수 있습니다.' });
    }

    // 페이 지급을 먼저 했는지 확인
    if (!apply.payment_confirmed_by_employer) {
      return res.status(400).json({ error: '먼저 페이 지급을 해야 합니다.' });
    }

    // 리뷰 완료 업데이트
    await db.query(
      'UPDATE job_apply SET employer_review_completed = 1 WHERE id = ?',
      [applyId]
    );

    res.json({ success: true });

  } catch (e) {
    console.error('[job_post][complete-employer-review] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// ✅ 거래 완료 (지원자가 최종 완료)
router.post('/apply/:applyId/complete-transaction', async (req, res) => {
  try {
    const { applyId } = req.params;
    const { user_id, user_type } = req.body;

    // 지원 정보 확인 (게시자 정보도 함께 조회)
    const [[apply]] = await db.query(
      `SELECT ja.*, jp.id as post_id, jp.title as post_title,
              jp.author_type, jp.author_user_id, jp.author_corp_id
       FROM job_apply ja
       JOIN job_post jp ON ja.post_id = jp.id
       WHERE ja.id = ? AND ja.user_id = ? AND ja.user_type = ? AND ja.status = ?`,
      [applyId, user_id, user_type, 'accepted']
    );

    if (!apply) {
      return res.status(404).json({ error: '승인된 지원 정보를 찾을 수 없습니다.' });
    }

    // 새 플로우: 게시자가 페이 지급을 완료했는지 확인
    if (!apply.payment_confirmed_by_employer) {
      return res.status(400).json({ error: '게시자가 페이 지급을 완료해야 거래 완료가 가능합니다.' });
    }

    // 지원자가 리뷰를 완료했는지 확인
    if (!apply.worker_review_completed) {
      return res.status(400).json({ error: '리뷰를 완료해야 거래 완료가 가능합니다.' });
    }

    // 거래 완료 처리
    await db.query(
      'UPDATE job_apply SET transaction_status = ?, completed_at = NOW() WHERE id = ?',
      ['completed', applyId]
    );

    // 게시글 상태도 완료로 변경
    await db.query(
      'UPDATE job_post SET status = ? WHERE id = ?',
      ['completed', apply.post_id]
    );

    // 게시자에게 거래 완료 알림 전송
    try {
      const authorType = apply.author_type;
      const authorId = authorType === 'corp' ? apply.author_corp_id : apply.author_user_id;

      if (authorId) {
        console.log(`🔔 [거래 완료 알림 전송 시작] 게시자: ${authorType}:${authorId}`);
        await sendNotification({
          typeCode: 'transaction_completed',
          targetType: authorType,
          targetId: authorId,
          senderType: user_type,
          senderId: user_id,
          variables: { post_title: apply.post_title, job_post_id: apply.post_id },
          linkUrl: `/job_post_detail?postId=${apply.post_id}`
        });
        console.log(`🔔 [거래 완료 알림 전송 완료] ${authorType}:${authorId}`);
      }
    } catch (notificationError) {
      console.error('🔔 [거래 완료 알림 전송 실패]', notificationError);
      // 알림 실패해도 거래 완료는 성공으로 처리
    }

    res.json({ success: true, completed: true });

  } catch (e) {
    console.error('[job_post][complete-transaction] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// ✅ 거래 취소 요청
router.post('/apply/:applyId/cancel-transaction', async (req, res) => {
  try {
    const { applyId } = req.params;
    const { user_id, user_type } = req.body;

    console.log(`🔔 [거래 취소 요청] applyId: ${applyId}, user_id: ${user_id}, user_type: ${user_type}`);

    if (!['user', 'corp'].includes(user_type)) {
      return res.status(400).json({ error: 'invalid user_type' });
    }

    // 지원 정보 확인 (게시자 정보도 함께 조회)
    const [[apply]] = await db.query(
      `SELECT ja.*, jp.author_corp_id, jp.author_user_id, jp.author_type, jp.title as post_title
       FROM job_apply ja
       JOIN job_post jp ON ja.post_id = jp.id
       WHERE ja.id = ? AND ja.status = ?`,
      [applyId, 'accepted']
    );

    if (!apply) {
      console.log(`❌ [거래 취소 요청] 승인된 지원 정보 없음`);
      return res.status(404).json({ error: '승인된 지원 정보를 찾을 수 없습니다.' });
    }

    console.log(`🔔 [거래 취소 요청] apply 정보:`, {
      apply_user_id: apply.user_id,
      apply_user_type: apply.user_type,
      author_type: apply.author_type,
      author_user_id: apply.author_user_id,
      author_corp_id: apply.author_corp_id
    });

    // 24시간 경과 여부 확인 - 경과했으면 취소 요청 초기화
    if (apply.cancel_requested_at) {
      const cancelRequestedAt = new Date(apply.cancel_requested_at);
      const now = new Date();
      const hoursDiff = (now - cancelRequestedAt) / (1000 * 60 * 60);

      if (hoursDiff >= 24) {
        console.log(`🔔 [거래 취소 요청] 24시간 경과로 취소 요청 초기화`);
        await db.query(
          `UPDATE job_apply SET
            cancel_requested_by_worker = 0,
            cancel_requested_by_employer = 0,
            cancel_requested_at = NULL
          WHERE id = ?`,
          [applyId]
        );
        // 초기화된 상태로 다시 조회
        apply.cancel_requested_by_worker = 0;
        apply.cancel_requested_by_employer = 0;
        apply.cancel_requested_at = null;
      }
    }

    // 권한 확인: 지원자이거나 게시자인 경우만 허용
    const isApplicant = String(apply.user_id) === String(user_id) && apply.user_type === user_type;
    const isAuthor = (apply.author_type === 'user' && String(apply.author_user_id) === String(user_id) && user_type === 'user') ||
                     (apply.author_type === 'corp' && String(apply.author_corp_id) === String(user_id) && user_type === 'corp');

    console.log(`🔔 [거래 취소 요청] 권한 확인: isApplicant=${isApplicant}, isAuthor=${isAuthor}`);

    if (!isApplicant && !isAuthor) {
      console.log(`❌ [거래 취소 요청] 권한 없음`);
      return res.status(403).json({ error: '권한이 없습니다.' });
    }

    // 취소 요청 업데이트 (지원자면 worker, 게시자면 employer)
    const field = isApplicant ? 'cancel_requested_by_worker' : 'cancel_requested_by_employer';
    console.log(`🔔 [거래 취소 요청] 업데이트 필드: ${field}`);

    // 첫 번째 취소 요청인 경우 타임스탬프도 저장
    const isFirstCancelRequest = !apply.cancel_requested_by_worker && !apply.cancel_requested_by_employer;

    if (isFirstCancelRequest) {
      await db.query(
        `UPDATE job_apply SET ${field} = 1, cancel_requested_at = NOW() WHERE id = ?`,
        [applyId]
      );
    } else {
      await db.query(
        `UPDATE job_apply SET ${field} = 1 WHERE id = ?`,
        [applyId]
      );
    }

    // 양측 모두 취소 요청했는지 체크
    const [[updated]] = await db.query(
      'SELECT cancel_requested_by_worker, cancel_requested_by_employer FROM job_apply WHERE id = ?',
      [applyId]
    );

    console.log(`🔔 [거래 취소 요청] 현재 상태: worker=${updated.cancel_requested_by_worker}, employer=${updated.cancel_requested_by_employer}`);

    let cancelled = false;
    if (updated.cancel_requested_by_worker && updated.cancel_requested_by_employer) {
      // 거래 취소 처리 - 지원 레코드 완전 삭제 (지원 전 상태로 되돌림)
      await db.query('DELETE FROM job_apply WHERE id = ?', [applyId]);
      cancelled = true;
      console.log(`✅ [거래 취소 완료] 양측 동의로 지원 레코드 삭제됨 (applyId: ${applyId})`);
    }

    // 알림 전송 (상대방에게)
    try {
      // 상대방 결정
      let targetType, targetId;
      if (isApplicant) {
        // 지원자가 취소 요청 → 게시자에게 알림
        targetType = apply.author_type;
        targetId = apply.author_type === 'corp' ? apply.author_corp_id : apply.author_user_id;
      } else {
        // 게시자가 취소 요청 → 지원자에게 알림
        targetType = apply.user_type;
        targetId = apply.user_id;
      }

      if (targetId) {
        await sendNotification({
          typeCode: 'cancel_requested',
          targetType,
          targetId,
          senderType: user_type,
          senderId: user_id,
          variables: { post_title: apply.post_title, job_post_id: apply.post_id },
          linkUrl: `/job_post_detail?postId=${apply.post_id}`
        });
        console.log(`🔔 [거래 취소 알림 전송] ${targetType}:${targetId}`);
      }
    } catch (notificationError) {
      console.error('🔔 [거래 취소 알림 전송 실패]', notificationError);
    }

    res.json({ success: true, cancelled });

  } catch (e) {
    console.error('[job_post][cancel-transaction] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// ✅ 지원 상태 조회 (거래 진행 상태 포함)
router.get('/apply/:applyId/status', async (req, res) => {
  try {
    const { applyId } = req.params;

    const [[apply]] = await db.query(
      `SELECT
        ja.*,
        jp.title as post_title,
        jp.author_corp_id,
        jp.author_user_id
      FROM job_apply ja
      JOIN job_post jp ON ja.post_id = jp.id
      WHERE ja.id = ?`,
      [applyId]
    );

    if (!apply) {
      return res.status(404).json({ error: '지원 정보를 찾을 수 없습니다.' });
    }

    res.json({
      success: true,
      apply: {
        id: apply.id,
        post_id: apply.post_id,
        post_title: apply.post_title,
        user_id: apply.user_id,
        status: apply.status,
        transaction_status: apply.transaction_status,
        payment_requested_by_worker: apply.payment_requested_by_worker,
        payment_confirmed_by_employer: apply.payment_confirmed_by_employer,
        cancel_requested_by_worker: apply.cancel_requested_by_worker,
        cancel_requested_by_employer: apply.cancel_requested_by_employer,
        completed_at: apply.completed_at,
        created_at: apply.created_at
      }
    });

  } catch (e) {
    console.error('[job_post][apply-status] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

// ✅ 게시물별 지원 상태 조회 (지원자 ID/타입으로 조회)
router.get('/:postId/apply_status', async (req, res) => {
  try {
    const { postId } = req.params;
    const { user_id, user_type } = req.query;

    if (!user_id || !user_type) {
      return res.status(400).json({ success: false, error: 'user_id와 user_type이 필요합니다.' });
    }

    const [[apply]] = await db.query(
      `SELECT status FROM job_apply WHERE post_id = ? AND user_id = ? AND user_type = ?`,
      [postId, user_id, user_type]
    );

    res.json({
      success: true,
      status: apply ? apply.status : null // 'applied', 'accepted', 'rejected', null
    });

  } catch (e) {
    console.error('[job_post][apply_status] error', e);
    res.status(500).json({ success: false, error: 'internal_error' });
  }
});

// PATCH /:id/status - 게시글 상태 변경 (작성자만 가능)
router.patch('/:id/status', async (req, res) => {
  try {
    const postId = req.params.id;
    const { status } = req.body;

    // 상태 값 검증
    const validStatuses = ['open', 'closed', 'completed'];
    if (!status || !validStatuses.includes(status)) {
      return res.status(400).json({ error: 'invalid_status' });
    }

    // 게시글 상태 업데이트
    await db.execute(
      'UPDATE job_posts SET status = ?, updated_at = NOW() WHERE id = ?',
      [status, postId]
    );

    res.json({
      success: true,
      status: status,
      message: '상태가 변경되었습니다.'
    });

  } catch (e) {
    console.error('[job_post][status] error', e);
    res.status(500).json({ error: 'internal_error' });
  }
});

module.exports = router;


