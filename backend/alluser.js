const express = require("express");
const router = express.Router();
const pool = require("./db");
const { getPresignedUrl, getPresignedUrl_corp } = require("./getPresignedUrl"); // ✅ 이 줄만 유지



router.get("/", async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT 
        u.id, 
        u.name, 
        u.birthdate, 
        u.address,
        k.job_experience,
        p.jobs
      FROM users u
      LEFT JOIN user_keywords k ON u.id = k.user_id
      LEFT JOIN job_preferences p ON u.id = p.user_id
    `);

    // 각 기업 정보에 대해 이미지 조회 및 presigned URL 생성
    const imageQuery = `
      SELECT s3_key, compressed_s3_key
      FROM uploaded_images
      WHERE user_id = ?
      ORDER BY upload_date DESC
      LIMIT 3
    `;
    for (const row of rows) {
      const [imageRows] = await pool.query(imageQuery, [row.id]);
      let userImageUrl = null;
      if (imageRows.length > 0) {
        const { compressed_s3_key, s3_key } = imageRows[0];
        // 압축본 우선
        if (compressed_s3_key && compressed_s3_key.trim() !== "") {
          userImageUrl = getPresignedUrl(compressed_s3_key);
        } else if (s3_key && s3_key.trim() !== "") {
          userImageUrl = getPresignedUrl(s3_key);
        }
      }
      row.user_image = userImageUrl;
    }

    res.json({ success: true, data: rows });
  } catch (err) {
    console.error("[ERROR] 모든 기업 정보 조회 실패:", err);
    res.status(500).json({ success: false, message: "서버 오류" });
  }
});

module.exports = router;