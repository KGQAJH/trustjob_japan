/**
 * routes/user_delete.js
 * --------------------------------------------
 * ① [POST] /user_delete          : 탈퇴 요청 — delete_requested_at = NOW()
 * ② pruneStaleUsers()            : 7일 경과 사용자 deleted_at 갱신 (크론·수동 호출)
 *    → 선택적으로 [GET] /user_delete/prune 로도 실행 가능
 */

const express = require('express');
const router  = express.Router();
const pool    = require('./db');           // ← DB 커넥션 풀

/* ────────────────────────────────────────────
 * ① 탈퇴 요청: 회원이 '예' 버튼을 누르면 호출
 * ------------------------------------------*/
router.post('/', async (req, res) => {
  const { userId } = req.body || {};
  console.log('[DELETE_REQ] body =', req.body);

  if (!userId) {
    return res.status(400).json({ success: false, message: 'userId 누락' });
  }
  try {
        // ✅ 활성 광고 존재 여부(KST 기준) 확인
    const [ads] = await pool.query(
      `
      SELECT COUNT(*) AS cnt
        FROM user_active_ads
       WHERE user_id = ?
         AND expires_at IS NOT NULL
         AND expires_at > CONVERT_TZ(UTC_TIMESTAMP(), '+00:00', '+09:00')
      `,
      [userId]
    );
    if (ads[0]?.cnt > 0) {
      return res.status(409).json({
        success: false,
        code: 'ACTIVE_AD',
        message: '유효기간이 남은 광고가 있어 탈퇴를 요청할 수 없습니다.',
      });
    }
    // ✅ 즉시 비노출 처리까지 원자적으로 수행 (트랜잭션)
    const conn = await pool.getConnection();
    try {
      await conn.beginTransaction();
      // 1) 탈퇴 요청 시각 기록
      await conn.query(
        'UPDATE users SET delete_requested_at = NOW() WHERE id = ?',
        [userId],
      );
      // 2) 즉시 비노출 (카드/매칭 리스트에서 안 보이도록)
      await conn.query(
        'UPDATE users SET profile_hidden = 1 WHERE id = ?',
        [userId],
      );
      await conn.commit();
    } catch (e) {
      await conn.rollback();
      throw e;
    } finally {
      conn.release();
    }
    return res.json({
      success : true,
      message : '탈퇴 요청이 등록되었습니다. 프로필은 즉시 비노출 처리되며, 7일 후 계정이 삭제됩니다.',
    });
  } catch (err) {
    console.error('[ERROR] 탈퇴 요청:', err);
    return res.status(500).json({ success: false, message: '서버 오류' });
  }
});

/* ────────────────────────────────────────────
 * ② 7일 경과 사용자 삭제(prune 함수)
 * ------------------------------------------*/
async function pruneStaleUsers() {
  try {
    const [rows] = await pool.query(`
      SELECT u.id
        FROM users u
       WHERE u.delete_requested_at IS NOT NULL
         AND u.deleted_at IS NULL
         AND TIMESTAMPDIFF(DAY, u.delete_requested_at, NOW()) >= 7
         AND NOT EXISTS (
               SELECT 1
                 FROM user_active_ads a
                WHERE a.user_id = u.id
                  AND a.expires_at IS NOT NULL
                  AND a.expires_at > CONVERT_TZ(UTC_TIMESTAMP(), '+00:00', '+09:00')
             )
    `);
    if (!rows.length) {
      console.log('[PRUNE] 삭제 대상 없음');
      return { deleted: 0 };
    }

    const ids = rows.map((r) => r.id);
    await pool.query(
      'UPDATE users SET deleted_at = NOW() WHERE id IN (?)',
      [ids],
    );
    console.log('[PRUNE] ✅ deleted_at 갱신 →', ids);
    // 실제 물리 삭제를 원하면 위 UPDATE 대신 DELETE FROM users WHERE id IN (ids);

    return { deleted: ids.length, ids };
  } catch (err) {
    console.error('[PRUNE] 오류:', err);
    throw err;
  }
}

/* 선택 사항: GET /user_delete/prune 로 수동 실행 */
router.get('/prune', async (_req, res) => {
  try {
    const result = await pruneStaleUsers();
    return res.json({ success: true, ...result });
  } catch (_) {
    return res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;
/* 크론탭 또는 다른 모듈에서 직접 호출하려면 아래처럼 export */
module.exports.pruneStaleUsers = pruneStaleUsers;
