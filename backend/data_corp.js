// express.js
const express = require("express");
const router = express.Router();
const pool = require("./db"); // mysql2/promise 기반 pool import

// 유저 학력 및 경력 데이터 조회 API (Promise/async-await 사용)
router.get("/", async (req, res) => {
  const corpId = req.query.corpId;
  console.log(`[REQUEST] corpId: ${corpId} | Time: ${new Date().toISOString()}`);

  // 유효한 corpId 아닌 경우
  if (!corpId || corpId === "-1") {
    console.error(`[ERROR] Invalid corpId received: ${corpId}`);
    return res.status(400).json({
      success: false,
      message: "유효하지 않은 유저 ID입니다."
    });
  }

  // SQL 쿼리
  const corpinformationQuery = "SELECT * FROM corp_information WHERE corp_id = ?";
  const companyQuery = "SELECT marketing_terms, proof_ok FROM company WHERE id = ?";
  // ✅ 프로필 완료 여부 확인용 쿼리 추가
  // corp_target: jobs, locations 필수
  const corpTargetQuery = `
    SELECT id FROM corp_target
    WHERE corp_id = ?
      AND jobs IS NOT NULL AND jobs != '' AND jobs != '[]'
      AND locations IS NOT NULL AND locations != '' AND locations != '[]'
  `;
  // corp_keywords: job_experience, mbti, appeal_status 필수
  const corpKeywordsQuery = `
    SELECT id FROM corp_keywords
    WHERE corp_id = ?
      AND job_experience IS NOT NULL AND job_experience != ''
      AND mbti IS NOT NULL AND mbti != ''
      AND appeal_status IS NOT NULL AND appeal_status != ''
  `;
  // ✅ 선택 프로필 완료 여부 확인용 쿼리
  // corp_target: work_types, period, date, pay (선택)
  const optionalCorpTargetQuery = `
    SELECT work_types, period, date, pay FROM corp_target
    WHERE corp_id = ?
  `;
  // corp_keywords: self_intro (선택)
  const optionalCorpKeywordsQuery = `
    SELECT self_intro FROM corp_keywords
    WHERE corp_id = ?
  `;
  // corp_intro: corp_introduce, corp_different (선택)
  const optionalCorpIntroQuery = `
    SELECT corp_introduce, corp_different FROM corp_intro
    WHERE corp_id = ?
  `;

  console.log(`[DB QUERY] orpinformationQuery: "${corpinformationQuery}", corpId: ${corpId}`);
  console.log(`[DB QUERY] companyQuery: "${companyQuery}", corpId: ${corpId}`);

  const start = Date.now();

  let corpinformationResults, companyResults, corpTargetResults, corpKeywordsResults;
  let optionalCorpTargetResults, optionalCorpKeywordsResults, optionalCorpIntroResults;
  try {
    // 첫 번째 쿼리
    const [corpinformationRows] = await pool.query(corpinformationQuery, [corpId]);
    console.log(`[DB RESULT] corpinformationRows.length: ${corpinformationRows.length}`);

    // 두 번째 쿼리 - 기업 정보 (marketing_terms)
    const [companyRows] = await pool.query(companyQuery, [corpId]);
    console.log(`[DB RESULT] companyResults.length: ${companyRows.length}`);

    // ✅ 세 번째 쿼리 - corp_target 필수 필드 확인 (jobs, locations)
    const [corpTargetRows] = await pool.query(corpTargetQuery, [corpId]);
    console.log(`[DB RESULT] corpTargetResults.length: ${corpTargetRows.length}`);

    // ✅ 네 번째 쿼리 - corp_keywords 필수 필드 확인 (job_experience, mbti, appeal_status)
    const [corpKeywordsRows] = await pool.query(corpKeywordsQuery, [corpId]);
    console.log(`[DB RESULT] corpKeywordsResults.length: ${corpKeywordsRows.length}`);

    // ✅ 다섯 번째 쿼리 - corp_target 선택 필드 확인
    const [optCorpTargetRows] = await pool.query(optionalCorpTargetQuery, [corpId]);
    console.log(`[DB RESULT] optionalCorpTargetResults.length: ${optCorpTargetRows.length}`);

    // ✅ 여섯 번째 쿼리 - corp_keywords 선택 필드 확인
    const [optCorpKeywordsRows] = await pool.query(optionalCorpKeywordsQuery, [corpId]);
    console.log(`[DB RESULT] optionalCorpKeywordsResults.length: ${optCorpKeywordsRows.length}`);

    // ✅ 일곱 번째 쿼리 - corp_intro 선택 필드 확인
    const [optCorpIntroRows] = await pool.query(optionalCorpIntroQuery, [corpId]);
    console.log(`[DB RESULT] optionalCorpIntroResults.length: ${optCorpIntroRows.length}`);

    corpinformationResults = corpinformationRows;
    companyResults = companyRows[0] || null;
    corpTargetResults = corpTargetRows;
    corpKeywordsResults = corpKeywordsRows;
    optionalCorpTargetResults = optCorpTargetRows[0] || null;
    optionalCorpKeywordsResults = optCorpKeywordsRows[0] || null;
    optionalCorpIntroResults = optCorpIntroRows[0] || null;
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
  // corp_target: jobs, locations 필수
  // corp_keywords: job_experience, mbti, appeal_status 필수
  const hasRequiredCorpTarget = corpTargetResults.length > 0;
  const hasRequiredCorpKeywords = corpKeywordsResults.length > 0;
  const isProfileComplete = hasRequiredCorpTarget && hasRequiredCorpKeywords;

  // ✅ 선택 프로필 완료 여부 판단:
  // corp_target: work_types, period, date, pay (선택)
  // corp_keywords: self_intro (선택)
  // corp_intro: corp_introduce, corp_different (선택)
  let isOptionalProfileComplete = false;
  if (optionalCorpTargetResults && optionalCorpKeywordsResults && optionalCorpIntroResults) {
    const hasWorkTypes = optionalCorpTargetResults.work_types && optionalCorpTargetResults.work_types.trim() !== '' && optionalCorpTargetResults.work_types !== '[]';
    const hasPeriod = optionalCorpTargetResults.period && optionalCorpTargetResults.period.trim() !== '';
    const hasDate = optionalCorpTargetResults.date && optionalCorpTargetResults.date.trim() !== '';
    const hasPay = optionalCorpTargetResults.pay && optionalCorpTargetResults.pay.trim() !== '';
    const hasSelfIntro = optionalCorpKeywordsResults.self_intro && optionalCorpKeywordsResults.self_intro.trim() !== '';
    const hasCorpIntroduce = optionalCorpIntroResults.corp_introduce && optionalCorpIntroResults.corp_introduce.trim() !== '';
    const hasCorpDifferent = optionalCorpIntroResults.corp_different && optionalCorpIntroResults.corp_different.trim() !== '';

    // 모든 선택 항목이 입력되어야 완료
    isOptionalProfileComplete = hasWorkTypes && hasPeriod && hasDate && hasPay && hasSelfIntro && hasCorpIntroduce && hasCorpDifferent;
  }

  console.log(`[INFO] hasRequiredCorpTarget: ${hasRequiredCorpTarget}, hasRequiredCorpKeywords: ${hasRequiredCorpKeywords}, isProfileComplete: ${isProfileComplete}, isOptionalProfileComplete: ${isOptionalProfileComplete}`);

  // 응답
  res.json({
    hasCorpinformation: corpinformationResults.length > 0 || isProfileComplete,
    corpinformationData: corpinformationResults,
    marketing_terms: companyResults ? companyResults.marketing_terms : 0,
    proof_ok: companyResults ? (companyResults.proof_ok || 0) : 0,
    isProfileComplete: isProfileComplete, // ✅ 필수 프로필 완료 여부
    isOptionalProfileComplete: isOptionalProfileComplete, // ✅ 선택 프로필 완료 여부
  });
  console.log(`[RESPONSE] corpId: ${corpId} | isProfileComplete: ${isProfileComplete} | isOptionalProfileComplete: ${isOptionalProfileComplete} | Time: ${new Date().toISOString()}\n`);
});

/*───────────────────────────────────────────────────────────────────┐
│ GET /all - 기업 프로필 전체 데이터 조회 (모든 테이블)               │
└───────────────────────────────────────────────────────────────────*/
router.get("/all", async (req, res) => {
  const corpId = req.query.corpId;
  console.log(`[REQUEST] /corp-data/all corpId: ${corpId}`);

  if (!corpId || corpId === "-1") {
    return res.status(400).json({ ok: false, message: "유효하지 않은 corpId" });
  }

  try {
    // 모든 테이블에서 데이터 조회
    const [informationRows] = await pool.query(
      "SELECT employee, sales, category FROM corp_information WHERE corp_id = ?",
      [corpId]
    );
    const [introRows] = await pool.query(
      "SELECT corp_introduce, corp_different FROM corp_intro WHERE corp_id = ?",
      [corpId]
    );
    const [targetRows] = await pool.query(
      `SELECT locations, gender, career, nationality, jobs, work_types, age, period, date, pay,
              work_positions, work_location, work_days, work_times, work_holidays, work_benefits
       FROM corp_target WHERE corp_id = ?`,
      [corpId]
    );
    const [keywordRows] = await pool.query(
      `SELECT job_experience, mbti, appeal_status, self_intro, self_intro2, self_intro3,
              height, body, face, smoke, drunk, religion, specialty
       FROM corp_keywords WHERE corp_id = ?`,
      [corpId]
    );

    // 쉼표로 구분된 문자열을 배열로 변환하는 헬퍼
    const csvToArray = (str) => {
      if (!str) return [];
      return str.split(',').map(s => s.trim()).filter(s => s);
    };

    // 응답 데이터 구성
    const information = informationRows[0] || {};
    const intro = introRows[0] || {};
    const target = targetRows[0] || {};
    const keyword = keywordRows[0] || {};

    res.json({
      ok: true,
      data: {
        // corp_information
        employee: information.employee || null,
        sales: information.sales || null,
        category: information.category || null,
        // corp_intro
        corp_introduce: intro.corp_introduce || null,
        corp_different: intro.corp_different || null,
        // corp_target (배열로 변환)
        locations: csvToArray(target.locations),
        gender: csvToArray(target.gender),
        career: csvToArray(target.career),
        nationality: csvToArray(target.nationality),
        jobs: csvToArray(target.jobs),
        work_types: csvToArray(target.work_types),
        age: csvToArray(target.age),
        period: target.period || null,
        date: target.date || null,
        pay: target.pay || null,
        work_positions: csvToArray(target.work_positions),
        work_location: csvToArray(target.work_location),
        work_days: csvToArray(target.work_days),
        work_times: csvToArray(target.work_times),
        work_holidays: csvToArray(target.work_holidays),
        work_benefits: csvToArray(target.work_benefits),
        // corp_keywords (배열로 변환)
        job_experience: csvToArray(keyword.job_experience),
        mbti: csvToArray(keyword.mbti),
        appeal_status: csvToArray(keyword.appeal_status),
        self_intro: keyword.self_intro || null,
        self_intro2: csvToArray(keyword.self_intro2),
        self_intro3: csvToArray(keyword.self_intro3),
        height: csvToArray(keyword.height),
        body: csvToArray(keyword.body),
        face: csvToArray(keyword.face),
        smoke: csvToArray(keyword.smoke),
        drunk: csvToArray(keyword.drunk),
        religion: csvToArray(keyword.religion),
        specialty: csvToArray(keyword.specialty),
      }
    });

    console.log(`[RESPONSE] /corp-data/all corpId: ${corpId} - 성공`);
  } catch (err) {
    console.error("[DB ERROR] /corp-data/all 오류:", err);
    res.status(500).json({ ok: false, message: "서버 오류" });
  }
});

module.exports = router;
