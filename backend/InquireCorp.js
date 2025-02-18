// inquireUser.js
const express = require("express");
const pool = require("./db");
const router = express.Router();

router.get("/:id", async (req, res) => {
  const corpId = Number(req.params.id);
  console.log(`🔍 [REQUEST] corpId = ${corpId}`);

  if (!corpId) {
    return res.status(400).json({
      success: false,
      message: "유효한 ID가 필요합니다.",
    });
  }

  try {
    // (1) 기본정보
    const corpQuery = "SELECT corp_name, corp_location FROM corp_information WHERE id = ?";
    const [corpRows] = await pool.query(corpQuery, [corpId]);
    if (corpRows.length === 0) {
      return res.status(404).json({
        success: false,
        message: "해당 ID에 대한 회원 정보가 없습니다.",
      });
    }
    const basicInfo = corpRows[0];

    // (2) 업체 소개
    const introQuery = "SELECT corp_introduce, corp_different FROM corp_intro WHERE corp_id = ?";
    const [introRows] = await pool.query(introQuery, [corpId]);
    const intro = introRows.length > 0 ? introRows[0] : null;

    // (3) 채용조건 (CSV 문자열 그대로)
    const recruitmentQuery = `
      SELECT selected_work_types, selected_locations, selected_jobs, work_period, work_date, work_pay
      FROM corp_target
      WHERE corp_id = ?`;
    const [recruitRows] = await pool.query(recruitmentQuery, [corpId]);
    const recruitment = recruitRows.length > 0 ? recruitRows[0] : null;

    // (4) 키워드 (CSV 문자열 그대로)
    const keywordsQuery = `
      SELECT job_experience, mbti, appeal_status, self_intro
      FROM corp_keywords
      WHERE corp_id = ?`;
    const [keywordRows] = await pool.query(keywordsQuery, [corpId]);
    const keywords = keywordRows.length > 0 ? keywordRows[0] : null;

    // 묶어서 반환
    const corpData = {
      users: basicInfo,
      corp_intro: intro,
      job_preferences: recruitment,
      user_keywords: keywords,
    };

    return res.json({ success: true, data: corpData });
  } catch (err) {
    console.error("❌ [ERROR] SQL:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류 (개인 회원 조회 실패)",
    });
  }
});

module.exports = router;
