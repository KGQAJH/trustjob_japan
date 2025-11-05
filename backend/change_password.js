/**
 * change_password.js
 * [POST] /change_password
 * 사용자가 기존 비밀번호를 확인한 뒤 새 비밀번호로 변경
 *
 * ▸ 요청 JSON
 *    {
 *      "userId"      : 42,                // 필수: 정수 또는 문자열
 *      "oldPassword" : "1234",            // 필수
 *      "newPassword" : "Pa$$w0rd!"        // 필수 (6자 이상 권장)
 *    }
 */

const express = require('express');
const router  = express.Router();
const pool    = require('./db');           // ← DB 커넥션 풀
const bcrypt  = require('bcrypt');         // 평문 저장 시엔 생략 가능

/* 환경 설정 */
const SALT_ROUNDS = 12;

/* 비밀번호 변경 */
router.post('/', async (req, res) => {
  const { userId, oldPassword, newPassword } = req.body || {};

  console.log('[CHANGE_PW] ▶︎ body:', req.body);

  /* ───── 1) 입력 검증 ───── */
  if (!userId || !oldPassword || !newPassword) {
    console.warn('[CHANGE_PW] ❌ 필수 값 누락');
    return res.status(400).json({ success: false, message: '필수 값 누락' });
  }
  if (newPassword.length < 3) {
    console.warn('[CHANGE_PW] ❌ 새 비밀번호 6자 미만');
    return res.status(400).json({ success: false, message: '새 비밀번호는 최소 3자 이상이어야 합니다.' });
  }

  try {
    /* ───── 2) 기존 비밀번호 확인 ───── */
    console.log('[CHANGE_PW] 🔍 유저 조회 userId =', userId);
    const [rows] = await pool.query(
      'SELECT password FROM users WHERE id = ? LIMIT 1',
      [userId],
    );
    if (rows.length === 0) {
      console.warn('[CHANGE_PW] ❌ 유저 없음');
      return res.status(404).json({ success: false, message: '사용자를 찾을 수 없습니다.' });
    }
    const storedPw = rows[0].password;

    // ① 해시 방식
    let isMatch;
    if (typeof storedPw === 'string' && storedPw.startsWith('$2')) {
      // ⬅️ 과거에 해시로 저장된 경우만 해시 비교
      isMatch = await bcrypt.compare(oldPassword, storedPw);
    } else {
      // 평문 저장 레코드
      isMatch = (oldPassword === storedPw);
    }
    console.log('[CHANGE_PW] 🔑 비밀번호 일치 여부 =', isMatch);

    // ② 평문 방식(비권장)일 경우에는 다음 한 줄로 대체
    // const isMatch = (oldPassword === storedPw);

    if (!isMatch) {
      return res.status(401).json({ success: false, message: '현재 비밀번호가 일치하지 않습니다.' });
    }

    /* ───── 3) 새 비밀번호로 업데이트 ───── */
    // ✅ 새 비밀번호 해시화
    const hashedNewPassword = await bcrypt.hash(newPassword, 10);
    console.log('[CHANGE_PW] 🔐 새 비밀번호 해시화 완료');

    await pool.query(
          'UPDATE users SET password = ? WHERE id = ?',
          [hashedNewPassword, userId],    // ✅ 해시화된 비밀번호 저장
        );
        console.log('[CHANGE_PW] 📝 해시 비밀번호로 업데이트 완료 (userId:', userId, ')');

    return res.json({ success: true, message: '비밀번호가 정상적으로 변경되었습니다.' });
  } catch (err) {
    console.error('[ERROR] change_password:', err);
    return res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;
