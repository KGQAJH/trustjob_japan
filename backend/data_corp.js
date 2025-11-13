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
  const companyQuery = "SELECT marketing_terms FROM company WHERE id = ?";

  console.log(`[DB QUERY] orpinformationQuery: "${corpinformationQuery}", corpId: ${corpId}`);
  console.log(`[DB QUERY] companyQuery: "${companyQuery}", corpId: ${corpId}`);

  const start = Date.now();

  let corpinformationResults, companyResults;
  try {
    // 첫 번째 쿼리
    const [corpinformationRows] = await pool.query(corpinformationQuery, [corpId]);
    console.log(`[DB RESULT] corpinformationRows.length: ${corpinformationRows.length}`);

    // 두 번째 쿼리 - 기업 정보 (marketing_terms)
    const [companyRows] = await pool.query(companyQuery, [corpId]);
    console.log(`[DB RESULT] companyResults.length: ${companyRows.length}`);

    corpinformationResults = corpinformationRows;
    companyResults = companyRows[0] || null;
  } catch (err) {
    console.error("[DB ERROR] 쿼리 수행 중 오류 발생:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류 (DB 조회 실패)",
    });
  }

  const duration = Date.now() - start;
  console.log(`[INFO] 모든 DB 쿼리 완료, 소요 시간: ${duration}ms`);

  // 응답
  res.json({
    hasCorpinformation: corpinformationResults.length > 0,
    corpinformationData: corpinformationResults,
    marketing_terms: companyResults ? companyResults.marketing_terms : 0,
  });
  console.log(`[RESPONSE] corpId: ${corpId} | marketing_terms: ${companyResults ? companyResults.marketing_terms : 0} | Time: ${new Date().toISOString()}\n`);
});

module.exports = router;
