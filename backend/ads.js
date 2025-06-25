const express = require("express");
const router = express.Router();
const pool = require("./db");
const { getPresignedUrl_corp } = require("./getPresignedUrl_corp"); // presigned-URL 함수

// POST /ads/activate   (결제 직후 호출)
router.post('/activate', async (req, res) => {
  const { corp_id, ad_type } = req.body;      // ad_type = 'A'
  try {
    await pool.query(
      `INSERT INTO corp_active_ads (corp_id, ad_type, expires_at)
       VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 30 DAY))
       ON DUPLICATE KEY UPDATE
         activated_at = NOW(),
         expires_at   = DATE_ADD(NOW(), INTERVAL 30 DAY)`,
      [corp_id, ad_type]
    );
    return res.json({ success: true });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ success: false });
  }
});

// GET /ads/active    (유저-앱에서 호출)
router.get("/active", async (_, res) => {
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
          cr.corp_different                 AS corpDifferent
        FROM  corp_active_ads   ca
        JOIN  corp_target       ct ON ct.corp_id = ca.corp_id
        LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
        LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id
        LEFT JOIN corp_intro    cr ON cr.corp_id = ct.corp_id
        LEFT JOIN company       cm ON cm.id       = ct.corp_id
        WHERE ca.expires_at IS NULL OR ca.expires_at > NOW()
        ORDER BY ca.activated_at DESC
      `);
  
      // presigned-URL 3장 생성 (allcorp.js 와 동일 로직)
      const imgSQL = `
        SELECT compressed_s3_key
        FROM uploaded_images_corp
        WHERE corp_id = ?
        ORDER BY upload_date DESC
        LIMIT 3
      `;
      for (const row of rows) {
        const [imgRows] = await pool.query(imgSQL, [row.corpId]);
        row.corp_images = imgRows.map(img =>
          getPresignedUrl_corp(img.compressed_s3_key)
        );
      }
  
      res.json({ success: true, data: rows });
    } catch (err) {
      console.error("[ERROR] 활성 광고 조회 실패:", err);
      res.status(500).json({ success: false, message: "서버 오류" });
    }
  });

module.exports = router;
