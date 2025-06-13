const express = require("express");
const router  = express.Router();
const pool    = require("./db");
const { getPresignedUrl_corp } = require("./getPresignedUrl_corp");

router.get("/", async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT
        ct.corp_id                        AS corpId,
        cm.business_name                  AS corpName,
        cm.address                        AS corpAdrees,
        ci.category                       AS category,
        ct.career                         AS careerNoPref,
        ct.gender                         AS genderNoPref,
        ct.nationality                    AS nationalityNoPref,
        ct.jobs                           AS corpJobs,
        ct.locations                      AS corpLocations,
        ct.work_types                     AS corpWorkTypes,
        ct.date                           AS workDate,
        ct.pay                            AS workPay,
        ct.period                         AS workPeriod,
        ct.age                            AS workAge,
        ck.appeal_status                  AS corpAppeal,
        ck.job_experience                 AS corpExp,
        ck.mbti                           AS corpMbti,
        cr.corp_introduce                 AS corpIntro,
        cr.corp_different                 AS corpDifferent,
        CASE WHEN f.id IS NOT NULL THEN 1 ELSE 0 END AS applied
      FROM corp_target        ct
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id
      LEFT JOIN corp_intro    cr ON cr.corp_id = ct.corp_id
      LEFT JOIN company       cm ON cm.id       = ct.corp_id
      LEFT JOIN favorites     f  ON f.corp_id   = ct.corp_id   -- ✅ 수정
      ORDER BY ct.id DESC                                         -- 또는 ct.updated_at
    `);

    // presigned URL 생성
    const imgSQL = `
      SELECT compressed_s3_key
      FROM uploaded_images_corp
      WHERE corp_id = ?
      ORDER BY upload_date DESC
      LIMIT 3
    `;
    for (const row of rows) {
      const [imgRows] = await pool.query(imgSQL, [row.corpId]);
      row.corp_images = imgRows.map(img => getPresignedUrl_corp(img.compressed_s3_key));
    }

    res.json({ success: true, data: rows });
  } catch (err) {
    console.error("[ERROR] 모든 기업 정보 조회 실패:", err);
    res.status(500).json({ success: false, message: "서버 오류" });
  }
});

module.exports = router;
