/*───────────────────────────────────────────────────────────*\
 * alluser.js ― 전체 유저 정보 반환
 * 2025-05-22 수정
 * 1) parseField() 유틸 추가 → JSON/Buffer/문자열 → 배열 변환
 * 2) jobs / work_types / locations 필드 변환
 * 3) address null-safe, birthdate null 체크
\*───────────────────────────────────────────────────────────*/

const express = require("express");
const router  = express.Router();
const pool    = require("./db");
const { getPresignedUrl } = require("./getPresignedUrl");

/* JSON·Buffer·String 어떤 타입이든 배열로 변환 */
function parseField(raw) {
  if (!raw) return [];                     // null, undefined
  if (Array.isArray(raw)) return raw;      // 이미 배열
  try {
    if (Buffer.isBuffer(raw)) return JSON.parse(raw.toString());
    if (typeof raw === "string")  return JSON.parse(raw);
  } catch (_) {
    /* JSON 파싱 실패 → 단일 문자열을 배열로 래핑 */
  }
  return [raw.toString()];
}

router.get("/", async (req, res) => {
  // ✅ corpId 파라미터 받기 (유저가 해당 기업에 지원했는지 확인용)
  const { corpId } = req.query;

  try {
    /* ──────────────────────────── 메인 SELECT */
    const [users] = await pool.query(`
      SELECT
        u.id, u.password, u.username, u.name, u.birthdate, u.address,
        u.gender, u.nationality,
        COALESCE(u.profile_hidden, 0) AS profile_hidden,
        k.job_experience, k.mbti, k.appeal_status,
        k.self_intro, k.self_intro2, k.self_intro3,
        k.height, k.body, k.face, k.smoke, k.drunk, k.religion, k.specialty,
        p.jobs, p.work_types, p.locations,
        p.period, p.date, p.pay
      FROM users u
      LEFT JOIN user_keywords  k ON u.id = k.user_id
      LEFT JOIN job_preferences p ON u.id = p.user_id
      WHERE COALESCE(u.profile_hidden, 0) = 0
    `);
      /* WHERE COALESCE(u.profile_hidden, 0) = 0  */

    for (const user of users) {
      const userId = user.id;

      /* 1️⃣ 직렬화 해제 */
      user.jobs        = parseField(user.jobs);
      user.work_types  = parseField(user.work_types);
      user.locations   = parseField(user.locations);

      /* 2️⃣ 학력 */
      const [education] = await pool.query(
        `SELECT level, state, school_name, duration
           FROM user_education WHERE user_id = ?`, [userId]);
      user.user_education = education; // 클라이언트에서 user_education 키를 사용하므로 변경

      /* 3️⃣ 경력 */
      const [career] = await pool.query(
           `SELECT company, task, duration
            FROM user_career
            WHERE user_id = ?
            ORDER BY created_at DESC`,
           [userId]
         );
        
          user.career      = career;
          user.hasCareer   = career.length ? "있음" : "없음";
          user.careerYears = career.reduce((sum, c) => sum + (c.duration ?? 0), 0) / 12;
          user.careerCount = career.length;              // ★ 추가

      /* 4️⃣ 이미지 (main 우선, 나머지는 업로드 순서대로) → presigned URL */
      const [images] = await pool.query(
        `SELECT s3_key, compressed_s3_key
           FROM uploaded_images
          WHERE user_id = ?
       ORDER BY 
         CASE WHEN type = 'main' THEN 0 ELSE 1 END,
         upload_date ASC
       LIMIT 3`, [userId]);

      user.images = images.map(img =>
        getPresignedUrl(img.compressed_s3_key || img.s3_key));

        // ✅ 관상 분석용 이미지 별도 전달 (client에서 userImage1로 사용)
      user.userImage1 = user.images.length > 0 ? user.images[0] : null;
      user.profile_hidden = user.profile_hidden ?? 0;

      /* 4️⃣ 숏폼 */
      const [shortforms] = await pool.query(`
        SELECT compressed_s3_key, s3_key
          FROM uploaded_shortforms
         WHERE user_id = ?
         ORDER BY id DESC LIMIT 1
      `, [userId]);
      
      const s3Key = shortforms.length ? shortforms[0].compressed_s3_key || shortforms[0].s3_key : null;
      user.corpShortformUrl = s3Key ? getPresignedUrl(s3Key) : null;

      /* 5️⃣ 나이대 */
      if (user.birthdate) {
        const birthYear   = new Date(user.birthdate).getFullYear();
        const currentYear = new Date().getFullYear();
        const age         = currentYear - birthYear;

        user.ageRange =
          age < 20 ? "10대 이하" :
          age < 30 ? "20대"     :
          age < 40 ? "30대"     :
          age < 50 ? "40대"     : "50대 이상";
      } else {
        user.ageRange = "-";
      }

      /* 6️⃣ 지역코드 */
      const addr = user.address || "";  // null-safe
      const m = addr.match(
        /(서울|경기|인천|부산|대구|대전|광주|울산|세종|강원|충북|충남|전북|전남|경북|경남|제주)/);
      user.region = m ? m[0] : "기타";

      /* 7️⃣ 유저가 해당 기업에 지원했는지 확인 (hasApplied) */
      if (corpId) {
        // user_id, corp_id가 문자열로 저장되어 있어 CAST 처리
        const [appliedRows] = await pool.query(
          'SELECT 1 FROM favorites WHERE CAST(user_id AS UNSIGNED) = ? AND CAST(corp_id AS UNSIGNED) = ? LIMIT 1',
          [userId, corpId]
        );
        user.hasApplied = appliedRows.length > 0;
      } else {
        user.hasApplied = false;  // corpId가 없으면 기본값 false
      }
    }

    res.json({ success: true, data: users });
  } catch (err) {
    console.error("[ERROR] 유저 정보 조회 실패:", err);
    res.status(500).json({ success: false, message: "서버 오류" });
  }
});

module.exports = router;
