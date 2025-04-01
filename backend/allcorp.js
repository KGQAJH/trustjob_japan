const express = require("express");
const router = express.Router();
const pool = require("./db");
const { getPresignedUrl_corp } = require("./getPresignedUrl_corp");

router.get("/", async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT
        ct.id AS corp_id,
        ci.corp_name AS corpName,
        ci.corp_location AS corpAdrees,
        ci.category AS category,
        ct.career_no_pref AS careerNoPref,
        ct.gender_no_pref AS genderNoPref,
        ct.nationality_no_pref AS nationalityNoPref,
        ct.selected_jobs AS corpJobs,
        ct.selected_locations AS corpLocations,
        ct.selected_work_types AS corpWorkTypes,
        ct.work_date AS workDate,
        ct.work_pay AS workPay,
        ct.work_period AS workPeriod,
        ck.appeal_status AS corpAppeal,
        ck.job_experience AS corpExp,
        ck.mbti AS corpMbti,
        cr.corp_introduce AS corpIntro,
        cr.corp_different AS corpDifferent,
    
        -- 🔹 쉼표가 필요
        CASE WHEN f.id IS NOT NULL THEN 1 ELSE 0 END AS applied
    
      FROM corp_target ct
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id
      LEFT JOIN corp_intro cr ON cr.corp_id = ct.corp_id

        -- 🔹 JOIN이 모두 끝난 뒤 favorites JOIN
      LEFT JOIN favorites f
        ON f.corp_id = ct.id
    
       -- 🔹 그리고 마지막에 한 번만 ORDER BY
      ORDER BY ct.created_at DESC
    `);

    // 각 기업 정보에 대해 이미지 조회 및 presigned URL 생성
    const imageQuery = `
      SELECT s3_key, compressed_s3_key
      FROM uploaded_images_corp
      WHERE corp_id = ?
      ORDER BY upload_date DESC
      LIMIT 1
    `;
    for (const row of rows) {
      const [imageRows] = await pool.query(imageQuery, [row.corp_id]);
      let corpImageUrl = null;
      if (imageRows.length > 0) {
        const { compressed_s3_key, s3_key } = imageRows[0];
        // 압축본 우선
        if (compressed_s3_key && compressed_s3_key.trim() !== "") {
          corpImageUrl = getPresignedUrl_corp(compressed_s3_key);
        } else if (s3_key && s3_key.trim() !== "") {
          corpImageUrl = getPresignedUrl_corp(s3_key);
        }
      }
      row.corp_image = corpImageUrl;
    }

    res.json({ success: true, data: rows });
  } catch (err) {
    console.error("[ERROR] 모든 기업 정보 조회 실패:", err);
    res.status(500).json({ success: false, message: "서버 오류" });
  }
});

module.exports = router;
