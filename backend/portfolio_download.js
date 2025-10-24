// portfolio_download.js
const express = require("express");
const router = express.Router();
const db = require("./db");
const AWS = require("aws-sdk");

const s3 = new AWS.S3({
  accessKeyId: process.env.AWS_ACCESS_KEY_ID,
  secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY,
  region: process.env.AWS_REGION,
});

/**
 * 포트폴리오 파일 다운로드 (프록시)
 * GET /portfolio/download/:userId
 */
router.get("/download/:userId", async (req, res) => {
  const { userId } = req.params;

  try {
    // 1. DB에서 포트폴리오 파일 정보 조회
    const [fileRows] = await db.query(
      `SELECT file_type, original_name, stored_name, original_s3_url, compressed_s3_url
       FROM user_files 
       WHERE user_id = ? AND file_type = 'portfolio'
       LIMIT 1`,
      [userId]
    );

    if (fileRows.length === 0) {
      return res.status(404).json({ message: "포트폴리오 파일이 없습니다." });
    }

    const fileInfo = fileRows[0];
    const s3Url = fileInfo.compressed_s3_url || fileInfo.original_s3_url;

    console.log(`[PORTFOLIO-DOWNLOAD] userId=${userId}`);
    console.log(`[PORTFOLIO-DOWNLOAD] DB compressed_s3_url: ${fileInfo.compressed_s3_url}`);
    console.log(`[PORTFOLIO-DOWNLOAD] DB original_s3_url: ${fileInfo.original_s3_url}`);
    console.log(`[PORTFOLIO-DOWNLOAD] Selected s3Url: ${s3Url}`);

    if (!s3Url) {
      return res.status(404).json({ message: "파일 URL이 없습니다." });
    }

    // 2. S3 URL에서 키 추출
    let s3Key = null;
    let bucketName = process.env.S3_BUCKET_NAME || "trustjob-user-file";

    if (s3Url.startsWith("http")) {
      // 전체 URL에서 버킷 이름과 키 추출
      const url = new URL(s3Url);

      // URL 형식 파악
      // 형식1: https://bucket.s3.region.amazonaws.com/key
      // 형식2: https://s3.region.amazonaws.com/bucket/key

      const hostname = url.hostname;
      const pathname = url.pathname;

      console.log(`[PORTFOLIO-DOWNLOAD] Hostname: ${hostname}`);
      console.log(`[PORTFOLIO-DOWNLOAD] Pathname: ${pathname}`);

      if (hostname.includes('.s3.')) {
        // 형식1: bucket.s3.region.amazonaws.com
        bucketName = hostname.split('.')[0];
        s3Key = pathname.substring(1); // 앞의 '/' 제거
      } else if (hostname.startsWith('s3.')) {
        // 형식2: s3.region.amazonaws.com/bucket/key
        const parts = pathname.substring(1).split('/');
        bucketName = parts[0];
        s3Key = parts.slice(1).join('/');
      } else {
        // 기타: pathname만 키로 사용
        s3Key = pathname.substring(1);
      }
    } else {
      // 이미 S3 키 형식
      s3Key = s3Url;
    }

    console.log(`[PORTFOLIO-DOWNLOAD] Bucket: ${bucketName}`);
    console.log(`[PORTFOLIO-DOWNLOAD] Key: ${s3Key}`);

    // 3. S3에서 파일 스트리밍
    const params = {
      Bucket: bucketName,
      Key: s3Key,
    };

    const s3Stream = s3.getObject(params).createReadStream();

    // 4. Content-Type 및 파일명 설정
    const fileName = fileInfo.original_name || s3Key.split("/").pop();
    const fileExt = fileName.split(".").pop().toLowerCase();

    const contentTypeMap = {
      pdf: "application/pdf",
      doc: "application/msword",
      docx: "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
      jpg: "image/jpeg",
      jpeg: "image/jpeg",
      png: "image/png",
    };

    const contentType = contentTypeMap[fileExt] || "application/octet-stream";

    res.setHeader("Content-Type", contentType);
    res.setHeader("Content-Disposition", `inline; filename="${encodeURIComponent(fileName)}"`);

    // 5. 스트리밍 전송
    s3Stream.pipe(res);

    s3Stream.on("error", (err) => {
      console.error("[ERROR] S3 스트림 에러:", err);
      if (!res.headersSent) {
        res.status(500).json({ message: "파일 다운로드 실패" });
      }
    });

  } catch (err) {
    console.error("[ERROR] 포트폴리오 다운로드 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err.message });
  }
});

module.exports = router;
