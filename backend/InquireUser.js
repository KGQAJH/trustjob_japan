// inquireUser.js
const express = require("express");
const pool = require("./db");
const router = express.Router();

router.get("/:id", async (req, res) => {
  const userId = Number(req.params.id);
  console.log(`🔍 [REQUEST] userId = ${userId}`);

  if (!userId) {
    return res.status(400).json({
      success: false,
      message: "유효한 ID가 필요합니다.",
    });
  }

  try {
    // (1) 기본정보
    const userQuery = "SELECT name, birthdate, phone, address FROM users WHERE id = ?";
    const [userRows] = await pool.query(userQuery, [userId]);
    if (userRows.length === 0) {
      return res.status(404).json({
        success: false,
        message: "해당 ID에 대한 회원 정보가 없습니다.",
      });
    }
    const basicInfo = userRows[0];

    // (2) 학력
    const eduQuery = "SELECT level, state, school_name, duration FROM user_education WHERE user_id = ?";
    const [eduRows] = await pool.query(eduQuery, [userId]);
    const education = eduRows.length > 0 ? eduRows[0] : null;

    // (3) 경력
    const careerQuery = "SELECT company, task, duration FROM user_career WHERE user_id = ?";
    const [careerRows] = await pool.query(careerQuery, [userId]);
    const career = careerRows.length > 0 ? careerRows[0] : null;

    // (4) 채용조건 (CSV 문자열 그대로)
    const recruitmentQuery = `
      SELECT work_types, locations, jobs, period, date, pay AS desiredSalary
      FROM job_preferences
      WHERE user_id = ?`;
    const [recruitRows] = await pool.query(recruitmentQuery, [userId]);
    const recruitment = recruitRows.length > 0 ? recruitRows[0] : null;

    // (5) 키워드 (CSV 문자열 그대로)
    const keywordsQuery = `
      SELECT job_experience, mbti, appeal_status, self_intro
      FROM user_keywords
      WHERE user_id = ?`;
    const [keywordRows] = await pool.query(keywordsQuery, [userId]);
    const keywords = keywordRows.length > 0 ? keywordRows[0] : null;

    // 묶어서 반환
    const userData = {
      users: basicInfo,
      user_education: education,
      user_career: career,
      job_preferences: recruitment,
      user_keywords: keywords,
    };

    return res.json({ success: true, data: userData });
  } catch (err) {
    console.error("❌ [ERROR] SQL:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류 (개인 회원 조회 실패)",
    });
  }
});

module.exports = router;
