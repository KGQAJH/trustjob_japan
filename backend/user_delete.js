// user_delete.js (발췌/추가)

// 필요 모듈
const express = require('express');
const pool = require('./db');
const router = express.Router();

// S3 삭제용 (외부 파일 먼저 지우고 DB 삭제)
const AWS = require('aws-sdk');
const s3 = new AWS.S3({ region: process.env.AWS_REGION || 'ap-northeast-2' });

// URL 또는 키 문자열에서 S3 key만 추출
function parseKey(urlOrKey = '') {
  if (!urlOrKey) return null;
  try {
    // presigned 또는 https URL인 경우
    if (urlOrKey.startsWith('http')) {
      const u = new URL(urlOrKey);
      // 버킷 다음 경로가 key
      return u.pathname.replace(/^\/+/, '');
    }
    // 이미 key라면 그대로
    return urlOrKey.replace(/^\/+/, '');
  } catch {
    return urlOrKey.replace(/^\/+/, '');
  }
}

// 1000개 단위로 묶어서 S3에서 일괄 삭제
async function deleteS3(keys = []) {
  const bucket = process.env.AWS_BUCKET;
  if (!bucket || !keys.length) return;
  const chunkSize = 1000;
  for (let i = 0; i < keys.length; i += chunkSize) {
    const Objects = keys.slice(i, i + chunkSize).map(k => ({ Key: k }));
    await s3.deleteObjects({ Bucket: bucket, Delete: { Objects } }).promise();
  }
}

// -------------------- 1) 삭제 요청 (유예 시작) --------------------
router.post('/delete-request/:id', async (req, res) => {
  const id = Number(req.params.id);
  if (!id) return res.status(400).json({ success: false, message: 'invalid id' });

  try {
    await pool.query(
      `UPDATE users
         SET delete_requested_at = NOW(),
             profile_hidden = 1
       WHERE id = ?`,
      [id]
    );
    // 클라이언트에서 7일 후 만기일을 참고할 수 있게 due_at도 함께 전달(프론트 표시용)
    return res.json({
      success: true,
      due_at: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000).toISOString(),
    });
  } catch (e) {
    console.error('[delete-request]', e);
    return res.status(500).json({ success: false, message: 'server error' });
  }
});

// -------------------- 2) 7일 후 하드 삭제 배치 --------------------
// 운영 시 보안: 사내 네트워크 제한 or 헤더 토큰 검증 추가 권장
router.post('/cron/deletion/run', async (req, res) => {
  const conn = await pool.getConnection();
  try {
    // 대상 추출: 유예 7일 경과 & 활성 광고 없음
    const [targets] = await conn.query(`
      SELECT u.id, u.delete_requested_at,
             (u.delete_requested_at + INTERVAL 7 DAY) AS due_at
        FROM users u
       WHERE u.delete_requested_at IS NOT NULL
         AND NOW() >= u.delete_requested_at + INTERVAL 7 DAY
         AND NOT EXISTS (
               SELECT 1 FROM user_active_ads a
                WHERE a.user_id = u.id AND a.expires_at > NOW()
             )
          AND NOT EXISTS (                 -- ✅ 이미 완료된 건 제외
            SELECT 1 FROM delete_complete dc
              WHERE dc.user_id = u.id
            )
       LIMIT 200
    `);

    let processed = 0;

    for (const t of targets) {
      const userId = t.id;

      // 1) S3 키 수집 (원본/압축본/파일/숏폼)
      const [imgRows] = await conn.query(
        `SELECT s3_key, compressed_s3_key FROM uploaded_images WHERE user_id=?`,
        [userId]
      );
      const [fileRows] = await conn.query(
        `SELECT original_s3_url, compressed_s3_url FROM user_files WHERE user_id=?`,
        [userId]
      );
      const [sfRows] = await conn.query(
        `SELECT s3_key, compressed_s3_key FROM uploaded_shortforms WHERE user_id=?`,
        [userId]
      );

      const keys = [];
      for (const r of imgRows) {
        if (r.s3_key) keys.push(parseKey(r.s3_key));
        if (r.compressed_s3_key) keys.push(parseKey(r.compressed_s3_key));
      }
      for (const r of fileRows) {
        if (r.original_s3_url) keys.push(parseKey(r.original_s3_url));
        if (r.compressed_s3_url) keys.push(parseKey(r.compressed_s3_url));
      }
      for (const r of sfRows) {
        if (r.s3_key) keys.push(parseKey(r.s3_key));
        if (r.compressed_s3_key) keys.push(parseKey(r.compressed_s3_key));
      }

      // 2) S3 파일 먼저 삭제(실패해도 다음 유저 처리 위해 try/catch 권장)
      try { await deleteS3(keys.filter(Boolean)); } catch (e) { console.warn('[S3 delete warn]', e); }

      await conn.beginTransaction();
      try {
        // 3) 삭제 전 집계(stats_json)
        const [aggRows] = await conn.query(`
          SELECT
            (SELECT COUNT(*) FROM user_files          WHERE user_id=?) AS user_files,
            (SELECT COUNT(*) FROM uploaded_images     WHERE user_id=?) AS uploaded_images,
            (SELECT COUNT(*) FROM uploaded_shortforms WHERE user_id=?) AS uploaded_shortforms,
            (SELECT COUNT(*) FROM user_education      WHERE user_id=?) AS user_education,
            (SELECT COUNT(*) FROM user_career         WHERE user_id=?) AS user_career,
            (SELECT COUNT(*) FROM job_preferences     WHERE user_id=?) AS job_preferences,
            (SELECT COUNT(*) FROM user_keywords       WHERE user_id=?) AS user_keywords,
            (SELECT COUNT(*) FROM user_consumable_purchases WHERE user_id=?) AS purchases
        `, [userId,userId,userId,userId,userId,userId,userId,userId]);

        const agg = aggRows[0] || {};
        // 4) delete_complete 기록
        await conn.query(`
          INSERT INTO delete_complete (user_id, requested_at, due_at, stats_json)
          VALUES (?, ?, ?, JSON_OBJECT(
            'user_files', ?, 'uploaded_images', ?, 'uploaded_shortforms', ?,
            'user_education', ?, 'user_career', ?, 'job_preferences', ?,
            'user_keywords', ?, 'purchases', ?
          ))
        `, [
          userId, t.delete_requested_at, t.due_at,
          agg.user_files || 0, agg.uploaded_images || 0, agg.uploaded_shortforms || 0,
          agg.user_education || 0, agg.user_career || 0, agg.job_preferences || 0,
          agg.user_keywords || 0, agg.purchases || 0
        ]);

        // 5) 거래/정산 데이터 가명화(보존 필요 시)
        await conn.query(`
          UPDATE user_consumable_purchases
             SET user_id_hash = UNHEX(SHA2(CONCAT(?, user_id), 256)),
                 user_id = NULL
           WHERE user_id = ?
        `, [process.env.USERID_HASH_SALT || 'salt', userId]);

        // 6) 부모 삭제 → (FK CASCADE가 걸려 있으면) 연쇄 삭제
        // FK가 없다면 여기서 자식 테이블 DELETE 순서대로 직접 실행
        await conn.query(`DELETE FROM users WHERE id = ?`, [userId]);

        await conn.commit();
        processed++;
      } catch (e) {
        await conn.rollback();
        console.error('[deletion] rollback user', userId, e);
      }
    }

    return res.json({ success: true, processed });
  } catch (e) {
    console.error('[cron/deletion/run]', e);
    return res.status(500).json({ success: false, error: String(e) });
  } finally {
    if (conn) conn.release();
  }
});

module.exports = router;
