// express.js
const express = require("express");
const router = express.Router();
const pool = require("./db"); // mysql2/promise 기반 pool import

// 유저 학력 및 경력 데이터 조회 API (Promise/async-await 사용)
router.get("/", async (req, res) => {
  const userId = req.query.userId;
  console.log(`[REQUEST] userId: ${userId} | Time: ${new Date().toISOString()}`);

  // 유효한 userId가 아닌 경우
  if (!userId || userId === "-1") {
    console.error(`[ERROR] Invalid userId received: ${userId}`);
    return res.status(400).json({
      success: false,
      message: "유효하지 않은 유저 ID입니다."
    });
  }

  // SQL 쿼리
  const careerQuery = "SELECT * FROM user_career WHERE user_id = ?";
  const educationQuery = "SELECT * FROM user_education WHERE user_id = ?";
  const userQuery = "SELECT marketing_terms FROM users WHERE id = ?";
  // ✅ 프로필 완료 여부 확인용 쿼리 추가
  // job_preferences: jobs, locations 필수
  const jobPreferencesQuery = `
    SELECT id FROM job_preferences
    WHERE user_id = ?
      AND jobs IS NOT NULL AND jobs != '' AND jobs != '[]'
      AND locations IS NOT NULL AND locations != '' AND locations != '[]'
  `;
  // user_keywords: job_experience, mbti, appeal_status 필수
  const userKeywordsQuery = `
    SELECT id FROM user_keywords
    WHERE user_id = ?
      AND job_experience IS NOT NULL AND job_experience != ''
      AND mbti IS NOT NULL AND mbti != ''
      AND appeal_status IS NOT NULL AND appeal_status != ''
  `;
  // ✅ 선택 프로필 완료 여부 확인용 쿼리
  // job_preferences: work_types, period, date, pay (선택)
  const optionalJobPrefQuery = `
    SELECT work_types, period, date, pay FROM job_preferences
    WHERE user_id = ?
  `;
  // user_keywords: self_intro (선택)
  const optionalKeywordsQuery = `
    SELECT self_intro FROM user_keywords
    WHERE user_id = ?
  `;

  console.log(`[DB QUERY] careerQuery: "${careerQuery}", userId: ${userId}`);
  console.log(`[DB QUERY] educationQuery: "${educationQuery}", userId: ${userId}`);
  console.log(`[DB QUERY] userQuery: "${userQuery}", userId: ${userId}`);

  const start = Date.now();

  let careerResults, educationResults, userResults, jobPreferencesResults, userKeywordsResults;
  let optionalJobPrefResults, optionalKeywordsResults;
  try {
    // 첫 번째 쿼리
    const [careerRows] = await pool.query(careerQuery, [userId]);
    console.log(`[DB RESULT] careerResults.length: ${careerRows.length}`);

    // 두 번째 쿼리
    const [educationRows] = await pool.query(educationQuery, [userId]);
    console.log(`[DB RESULT] educationResults.length: ${educationRows.length}`);

    // 세 번째 쿼리 - 사용자 정보 (marketing_terms)
    const [userRows] = await pool.query(userQuery, [userId]);
    console.log(`[DB RESULT] userResults.length: ${userRows.length}`);

    // ✅ 네 번째 쿼리 - job_preferences 필수 필드 확인 (jobs, locations)
    const [jobPrefRows] = await pool.query(jobPreferencesQuery, [userId]);
    console.log(`[DB RESULT] jobPreferencesResults.length: ${jobPrefRows.length}`);

    // ✅ 다섯 번째 쿼리 - user_keywords 필수 필드 확인 (job_experience, mbti, appeal_status)
    const [keywordsRows] = await pool.query(userKeywordsQuery, [userId]);
    console.log(`[DB RESULT] userKeywordsResults.length: ${keywordsRows.length}`);

    // ✅ 여섯 번째 쿼리 - job_preferences 선택 필드 확인 (work_types, period, date, pay)
    const [optJobPrefRows] = await pool.query(optionalJobPrefQuery, [userId]);
    console.log(`[DB RESULT] optionalJobPrefResults.length: ${optJobPrefRows.length}`);

    // ✅ 일곱 번째 쿼리 - user_keywords 선택 필드 확인 (self_intro)
    const [optKeywordsRows] = await pool.query(optionalKeywordsQuery, [userId]);
    console.log(`[DB RESULT] optionalKeywordsResults.length: ${optKeywordsRows.length}`);

    careerResults = careerRows;
    educationResults = educationRows;
    userResults = userRows[0] || null;
    jobPreferencesResults = jobPrefRows;
    userKeywordsResults = keywordsRows;
    optionalJobPrefResults = optJobPrefRows[0] || null;
    optionalKeywordsResults = optKeywordsRows[0] || null;
  } catch (err) {
    console.error("[DB ERROR] 쿼리 수행 중 오류 발생:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류 (DB 조회 실패)",
    });
  }

  const duration = Date.now() - start;
  console.log(`[INFO] 모든 DB 쿼리 완료, 소요 시간: ${duration}ms`);

  // ✅ 프로필 완료 여부 판단:
  // job_preferences: jobs, locations 필수
  // user_keywords: job_experience, mbti, appeal_status 필수
  const hasRequiredJobPreferences = jobPreferencesResults.length > 0;
  const hasRequiredUserKeywords = userKeywordsResults.length > 0;
  const isProfileComplete = hasRequiredJobPreferences && hasRequiredUserKeywords;

  // ✅ 선택 프로필 완료 여부 판단:
  // job_preferences: work_types, period, date, pay (선택)
  // user_keywords: self_intro (선택)
  let isOptionalProfileComplete = false;
  if (optionalJobPrefResults && optionalKeywordsResults) {
    const hasWorkTypes = optionalJobPrefResults.work_types && optionalJobPrefResults.work_types.trim() !== '' && optionalJobPrefResults.work_types !== '[]';
    const hasPeriod = optionalJobPrefResults.period && optionalJobPrefResults.period.trim() !== '';
    const hasDate = optionalJobPrefResults.date && optionalJobPrefResults.date.trim() !== '';
    const hasPay = optionalJobPrefResults.pay && optionalJobPrefResults.pay.trim() !== '';
    const hasSelfIntro = optionalKeywordsResults.self_intro && optionalKeywordsResults.self_intro.trim() !== '';

    // 모든 선택 항목이 입력되어야 완료
    isOptionalProfileComplete = hasWorkTypes && hasPeriod && hasDate && hasPay && hasSelfIntro;
  }

  console.log(`[INFO] hasRequiredJobPreferences: ${hasRequiredJobPreferences}, hasRequiredUserKeywords: ${hasRequiredUserKeywords}, isProfileComplete: ${isProfileComplete}, isOptionalProfileComplete: ${isOptionalProfileComplete}`);

  // 응답
  res.json({
    // ✅ 프로필이 완료된 경우 hasCareer, hasEducation을 true로 반환 (생략하기로 완료한 경우 대응)
    hasCareer: careerResults.length > 0 || isProfileComplete,
    hasEducation: educationResults.length > 0 || isProfileComplete,
    careerData: careerResults,
    educationData: educationResults,
    marketing_terms: userResults ? userResults.marketing_terms : 0,
    isProfileComplete: isProfileComplete, // ✅ 필수 프로필 완료 여부
    isOptionalProfileComplete: isOptionalProfileComplete, // ✅ 선택 프로필 완료 여부
  });
  console.log(`[RESPONSE] userId: ${userId} | isProfileComplete: ${isProfileComplete} | isOptionalProfileComplete: ${isOptionalProfileComplete} | Time: ${new Date().toISOString()}\n`);
});

module.exports = router;
