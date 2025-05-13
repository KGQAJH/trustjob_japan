// inquireUser.js
const express = require("express");
const pool = require("./db");
const router = express.Router();

// (A) Presigned 관련 모듈 import
const { getPresignedUrl } = require("./getPresignedUrl"); 
  // ↑ 위에서 작성한 유틸 (또는 같은 파일에 직접 선언해도 됩니다)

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
    const userQuery = `
    SELECT username, password, name, gender, nationality, birthdate, phone, address, detailed_address
    FROM users
    WHERE id = ?
  `;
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
    // const education = eduRows.length > 0 ? eduRows[0] : null;  ❌ 단일
    const education = eduRows;  // ✅ 배열로

    // (3) 경력
    const careerQuery = "SELECT company, task, duration FROM user_career WHERE user_id = ?";
    const [careerRows] = await pool.query(careerQuery, [userId]);
    // const career = careerRows.length > 0 ? careerRows[0] : null;  ❌ 단일
    const career = careerRows;  // ✅ 배열로

    const [careerCntRows] = await pool.query(
      "SELECT COUNT(*) AS cnt FROM user_career WHERE user_id = ?", [userId]);
    const careerCount = careerCntRows[0].cnt;   

    // (추가) 3‑2) 파일 타입별 존재 여부
    const [fileRows] = await pool.query(
      `SELECT DISTINCT file_type FROM user_files WHERE user_id = ?`,
      [userId]
    );
    const fileTypes = fileRows.map(r => r.file_type);  // ['tax', 'employment', …]
    const hasGrad   = fileTypes.includes('tax');        // D
    const hasCert   = fileTypes.includes('employment'); // E
    const hasPort   = fileTypes.includes('portfolio');  // F

    // (4) 채용조건 (CSV 문자열 그대로)
    const recruitmentQuery = `
      SELECT work_types, locations, jobs, period, date, pay
      FROM job_preferences
      WHERE user_id = ?`;
    const [recruitRows] = await pool.query(recruitmentQuery, [userId]);
    const recruitment = recruitRows.length > 0 ? recruitRows[0] : null;

    // (5) 키워드 (CSV 문자열 그대로)
    const keywordsQuery = `
      SELECT job_experience, mbti, appeal_status, self_intro, self_intro2, self_intro3, height, body, face
      FROM user_keywords
      WHERE user_id = ?`;
    const [keywordRows] = await pool.query(keywordsQuery, [userId]);
    const keywords = keywordRows.length > 0 ? keywordRows[0] : null;

    

    // 5) 이미지 테이블 - 가장 최신 레코드
    console.log(`[SQL] SELECT s3_key, compressed_s3_key FROM uploaded_images WHERE user_id=${userId}`);
    const imageQuery = `
      SELECT s3_key, compressed_s3_key
      FROM uploaded_images
      WHERE user_id = ?
      ORDER BY upload_date DESC
      LIMIT 1
    `;
    const [imageRows] = await pool.query(imageQuery, [userId]);
    console.log("[SQL RESULT] uploaded_images =>", imageRows);

    // (6) 업로드 파일 전체
const [userFiles] = await pool.query(
  `
  SELECT id, file_type, original_name, stored_name, original_s3_url, compressed_s3_url
  FROM user_files
  WHERE user_id = ?
  ORDER BY id ASC
  `,
  [userId]
);

    let userImageUrl = null;
    if (imageRows.length > 0) {
      const { compressed_s3_key, s3_key } = imageRows[0];
      console.log(`[DEBUG] image row => compressed_s3_key=${compressed_s3_key}, s3_key=${s3_key}`);

      // 압축본 우선
      if (compressed_s3_key && compressed_s3_key.trim() !== "") {
        userImageUrl = getPresignedUrl(compressed_s3_key);
      } else if (s3_key && s3_key.trim() !== "") {
        userImageUrl = getPresignedUrl(s3_key);
      }
    }

    // 묶어서 반환
    const userData = {
      users: {
        ...basicInfo,
        user_image: userImageUrl,  // presigned URL
      },
      user_education: education,
      user_career: career,
      job_preferences: recruitment,
      user_keywords: keywords,
      user_files: userFiles,   // ✅ 추가됨
      careerCount,
      hasGrad,
      hasCert,
      hasPort
    };

    console.log(`[SUCCESS] userId=${userId} 데이터 반환 =>`, userData);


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
