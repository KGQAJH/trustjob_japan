// match_cache.js
const express = require("express");
const router = express.Router();
const db = require("./db"); // DB 연결
const AWS = require("aws-sdk");

// 환경 변수 검증
const {
    AWS_ACCESS_KEY_ID,
    AWS_SECRET_ACCESS_KEY,
    AWS_REGION,
    S3_BUCKET_NAME,
} = process.env;

if (!AWS_ACCESS_KEY_ID || !AWS_SECRET_ACCESS_KEY || !AWS_REGION || !S3_BUCKET_NAME) {
    console.error("❌ [ERROR] 필수 환경 변수가 설정되지 않았습니다.");
    process.exit(1);
}

// ✅ S3 객체 선언
const s3 = new AWS.S3({
    accessKeyId: AWS_ACCESS_KEY_ID,
    secretAccessKey: AWS_SECRET_ACCESS_KEY,
    region: AWS_REGION,
});

/**
 * Presigned URL 생성 함수 (유효기간 1시간)
 */
function getPresignedUrl(s3Key) {
  if (!s3Key) {
      console.error("[ERROR] Presigned URL 생성 실패: s3Key가 없습니다.");
      return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg"; 
  }

  const params = {
      Bucket: S3_BUCKET_NAME,
      Key: s3Key,
      Expires: 86400, // 24시간 동안 유효 (캐시 고려)
  };

  try {
      const signedUrl = s3.getSignedUrl("getObject", params);
      console.log(`[DEBUG] Presigned URL 생성 완료: ${signedUrl}`);
      return signedUrl;
  } catch (error) {
      console.error("[ERROR] Presigned URL 생성 실패:", error);
      return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg";
  }
}

/**
 * 기업 이미지 가져오기 함수
 */
async function getFirstCorpImage(corpId) {
  try {
      const [imageRows] = await db.query(
          `SELECT compressed_s3_key, s3_key 
           FROM uploaded_images
           WHERE user_id = ? 
           ORDER BY upload_date ASC LIMIT 1`,
          [corpId]
      );

      if (imageRows.length > 0) {
          const compressedKey = imageRows[0].compressed_s3_key;
          const originalKey = imageRows[0].s3_key;

          console.log(`[DEBUG] userpId ${userpId} - 압축 이미지 키: ${compressedKey}, 원본 이미지 키: ${originalKey}`);

          if (compressedKey && compressedKey.trim() !== "") {
              return getPresignedUrl(compressedKey); // ✅ 압축된 이미지 Presigned URL 생성
          } else if (originalKey && originalKey.trim() !== "") {
              return getPresignedUrl(originalKey); // ✅ 원본 이미지 Presigned URL 생성
          }
      }

      console.warn(`[WARN] userId ${userpId} - 이미지가 존재하지 않음.`);
      return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg"; // ✅ 기본 이미지 URL 반환
  } catch (error) {
      console.error(`[ERROR] 유저 이미지 가져오기 실패: ${error}`);
      return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg"; // 기본 이미지 반환
  }
}


// GET /match_cache?userId=xxx&corpId=yyy
router.get("/", async (req, res) => {
  const { userId, corpId } = req.query;
  if (!userId || !corpId) {
    return res.status(400).json({ message: "userId, corpId 필요" });
  }

  try {
    const [rows] = await db.query(
      `SELECT content
       FROM match_corp_card_cache
       WHERE user_id = ? AND corp_id = ?
       LIMIT 1`,
      [userId, corpId]
    );

    if (rows.length > 0) {
      // 이미 캐시가 있음
      return res.status(200).json({
        found: true,
        content: rows[0].content, // JSON 필드
      });
    } else {
      // 없음
      return res.status(200).json({
        found: false
      });
    }
  } catch (error) {
    console.error("[GET /match_cache] DB 오류:", error);
    return res.status(500).json({
      message: "서버 오류"
    });
  }
});

// POST /match_cache
router.post("/", async (req, res) => {
  const { userId, corpId, content } = req.body;
  if (!userId || !corpId || !content) {
    return res.status(400).json({ message: "userId, corpId, content 필요" });
  }

  try {
    // JSON.stringify() 후 DB에 저장 (MySQL의 JSON 컬럼이면 바로 저장도 가능)
    const contentStr = JSON.stringify(content);

    // 이미 있으면 업데이트, 없으면 새로 Insert
    await db.query(
      `INSERT INTO match_corp_card_cache (user_id, corp_id, content)
       VALUES (?, ?, ?)
       ON DUPLICATE KEY UPDATE
         content = VALUES(content),
         updated_at = NOW()`,
      [userId, corpId, contentStr]
    );

    return res.status(200).json({ success: true });
  } catch (error) {
    console.error("[POST /match_cache] DB 오류:", error);
    return res.status(500).json({ message: "서버 오류" });
  }
});

module.exports = router;
