const express = require('express');
const router  = express.Router();
const pool    = require('./db'); // 기존 DB 커넥션
const multer  = require('multer');
const sharp   = require('sharp');
const AWS     = require('aws-sdk');
const path    = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') }); // .env 강제 로드

const upload  = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 10 * 1024 * 1024, files: 5 },
});

const {
  AWS_ACCESS_KEY_ID,
  AWS_SECRET_ACCESS_KEY,
  AWS_REGION,
  S3_BUCKET_NAME,
} = process.env;

if (!AWS_ACCESS_KEY_ID || !AWS_SECRET_ACCESS_KEY || !AWS_REGION || !S3_BUCKET_NAME) {
  console.error('❌ 필수 환경변수가 누락되었습니다:', {
    AWS_ACCESS_KEY_ID: !!AWS_ACCESS_KEY_ID,
    AWS_SECRET_ACCESS_KEY: !!AWS_SECRET_ACCESS_KEY,
    AWS_REGION: !!AWS_REGION,
    S3_BUCKET_NAME: !!S3_BUCKET_NAME,
  });
  process.exit(1);
}

AWS.config.update({
  accessKeyId: AWS_ACCESS_KEY_ID,
  secretAccessKey: AWS_SECRET_ACCESS_KEY,
  region: AWS_REGION,
});
const s3 = new AWS.S3();
console.log('[S3] region=', AWS_REGION, ' bucket=', S3_BUCKET_NAME);

// POST /questions  ────────────── 여기부터 (교체) ──────────────
router.post('/', (req, res, next) => {
  console.log('[questions] Request received:', {
    contentType: req.headers['content-type'],
    contentLength: req.headers['content-length'],
    method: req.method,
    url: req.url
  });

  upload.array('images', 5)(req, res, (err) => {
    if (err) {
      console.error('[questions] multer error:', {
        message: err.message,
        code: err.code,
        name: err.name,
        stack: err.stack
      });
      if (err instanceof multer.MulterError) {
        if (err.code === 'LIMIT_FILE_SIZE') {
          return res.status(400).json({ success: false, message: 'File too large (max 10MB)' });
        }
        if (err.code === 'LIMIT_FILE_COUNT') {
          return res.status(400).json({ success: false, message: 'Too many files (max 5)' });
        }
        return res.status(400).json({ success: false, message: `Upload error: ${err.message}` });
      }
      return res.status(500).json({ success: false, message: 'Server error during file upload' });
    }
    console.log('[questions] Multer parsing successful, files:', req.files?.length || 0);
    next();
  });
}, async (req, res) => {
  // 1) 입력 정규화
  const rawUserId = (req.body?.userId ?? '').toString().trim();
  const rawCorpId = (req.body?.corpId ?? '').toString().trim();
  const message   = (req.body?.message ?? '').toString().trim();
  const email     = (req.body?.email ?? '').toString().trim();
  const inquiryType = (req.body?.inquiryType ?? '일반문의').toString().trim(); // ✅ 문의 유형 추가
  const userIdStr = rawUserId.length ? rawUserId : null;   // questions.user_id  ← VARCHAR(100)
  const corpIdStr = rawCorpId.length ? rawCorpId : null;   // questions.corp_id  ← VARCHAR(100)
  const userIdInt = /^\d+$/.test(rawUserId) ? parseInt(rawUserId, 10) : null; // uploaded_images_question.user_id ← INT
  const corpIdInt = /^\d+$/.test(rawCorpId) ? parseInt(rawCorpId, 10) : null; // uploaded_images_question.corp_id ← INT
  const MAX_LEN = 200;

  console.log('[questions][REQ]', {
    userIdStr, corpIdStr, userIdInt, corpIdInt, msgLen: message.length, inquiryType, files: req.files?.length || 0
  });

  if ((!userIdStr && !corpIdStr) || !message || message.length > MAX_LEN) {
    return res.status(400).json({ success: false, message: 'Invalid data' });
  }

  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();

    // 2) 질문 저장 (VARCHAR 컬럼) - 이메일, 문의 유형도 함께 저장
    const [insQ] = await conn.query(
      'INSERT INTO questions (user_id, corp_id, message, email, inquiry_type) VALUES (?, ?, ?, ?, ?)',
      [userIdStr, corpIdStr, message, email || null, inquiryType]
    );
    const questionId = insQ.insertId;

    // 3) 이미지 업로드 & 메타 저장 (INT 컬럼)
    const files = req.files || [];
    for (const f of files) {
      const ext = (f.originalname.split('.').pop() || 'jpg').toLowerCase();
      const base = `${Date.now()}-${Math.round(Math.random() * 1e9)}`;
      const keyOriginal   = `questions/${questionId}/${base}.${ext}`;
      const keyCompressed = `questions/${questionId}/${base}-cmp.jpg`;

      const originalS3 = await s3.upload({
        Bucket: S3_BUCKET_NAME, Key: keyOriginal, Body: f.buffer, ContentType: f.mimetype
      }).promise();
      const s3UrlOriginal = originalS3.Location;

      const compressed = await sharp(f.buffer)
        .rotate()
        .resize({ width: 1280, withoutEnlargement: true })
        .jpeg({ quality: 78 })
        .toBuffer();
      const compressedS3 = await s3.upload({
        Bucket: S3_BUCKET_NAME, Key: keyCompressed, Body: compressed, ContentType: 'image/jpeg'
      }).promise();
      const s3UrlCompressed = compressedS3.Location;

      await conn.query(
        `INSERT INTO uploaded_images_question
         (corp_id, user_id, question_id, email,
          original_name, s3_key, s3_url, compressed_s3_key, compressed_s3_url, saved_name, compressed_path)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          corpIdInt,                     // INT or NULL
          userIdInt,                     // INT or NULL
          questionId,                    // INT
          email || null,                 // email
          f.originalname,
          keyOriginal,                   // s3_key
          s3UrlOriginal,                 // s3_url
          keyCompressed,                 // compressed_s3_key
          s3UrlCompressed,               // compressed_s3_url
          `${base}.${ext}`,              // saved_name
          keyCompressed                  // compressed_path
        ]
      );
    }

    await conn.commit();
    return res.json({ success: true, questionId, uploaded: files.length });
  } catch (err) {
    console.error('[questions] error:', {
      code: err.code, errno: err.errno, sqlState: err.sqlState, sqlMessage: err.sqlMessage, sql: err.sql
    });
    await conn.rollback();
    return res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});

module.exports = router;
