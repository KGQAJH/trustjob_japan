const express = require("express");
const router = express.Router();
const db = require("./db"); // DB 연결
const AWS = require("aws-sdk");

// 환경 변수 검증
const {
    AWS_ACCESS_KEY_ID,
    AWS_SECRET_ACCESS_KEY,
    AWS_REGION,
    S3_BUCKET_NAME3,
} = process.env;

if (!AWS_ACCESS_KEY_ID || !AWS_SECRET_ACCESS_KEY || !AWS_REGION || !S3_BUCKET_NAME3) {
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
        return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg"; 
    }

    const params = {
        Bucket: S3_BUCKET_NAME3,
        Key: s3Key,
        Expires: 86400, // 24시간 동안 유효 (캐시 고려)
    };

    try {
        const signedUrl = s3.getSignedUrl("getObject", params);
        console.log(`[DEBUG] Presigned URL 생성 완료: ${signedUrl}`);
        return signedUrl;
    } catch (error) {
        console.error("[ERROR] Presigned URL 생성 실패:", error);
        return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg";
    }
}

/**
 * 기업 이미지 가져오기 함수
 */
async function getFirstCorpImage(corpId) {
    try {
        const [imageRows] = await db.query(
            `SELECT compressed_s3_key, s3_key 
             FROM uploaded_images_corp 
             WHERE corp_id = ? 
             ORDER BY upload_date ASC LIMIT 1`,
            [corpId]
        );

        if (imageRows.length > 0) {
            const compressedKey = imageRows[0].compressed_s3_key;
            const originalKey = imageRows[0].s3_key;

            console.log(`[DEBUG] corpId ${corpId} - 압축 이미지 키: ${compressedKey}, 원본 이미지 키: ${originalKey}`);

            if (compressedKey && compressedKey.trim() !== "") {
                return getPresignedUrl(compressedKey); // ✅ 압축된 이미지 Presigned URL 생성
            } else if (originalKey && originalKey.trim() !== "") {
                return getPresignedUrl(originalKey); // ✅ 원본 이미지 Presigned URL 생성
            }
        }

        console.warn(`[WARN] corpId ${corpId} - 이미지가 존재하지 않음.`);
        return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg"; // ✅ 기본 이미지 URL 반환
    } catch (error) {
        console.error(`[ERROR] 기업 이미지 가져오기 실패: ${error}`);
        return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg"; // 기본 이미지 반환
    }
}

/**
 * ✅ GET /match_cache_user?userId=xxx&corpId=yyy
 * - 캐시된 데이터를 불러오기
 * - 만약 `corpImage`가 없으면 DB에서 가져와 추가
 */
router.get("/", async (req, res) => {
    const { userId, corpId } = req.query;
    if (!userId || !corpId) {
        return res.status(400).json({ message: "userId, corpId 필요" });
    }

    try {
        const [rows] = await db.query(
            `SELECT content
             FROM match_user_card_cache
             WHERE user_id = ? AND corp_id = ?
             LIMIT 1`,
            [userId, corpId]
        );

        if (rows.length > 0) {
            let cachedContent = rows[0].content;

            // ✅ `corpImage`가 없으면 DB에서 가져오기
            if (!cachedContent.corpImage) {
                const corpImage = await getFirstCorpImage(corpId);
                cachedContent.corpImage = corpImage;
            }

            return res.status(200).json({
                found: true,
                content: cachedContent
            });
        } else {
            return res.status(200).json({
                found: false
            });
        }
    } catch (err) {
        console.error("[GET /match_user_card_cache] DB 오류:", err);
        return res.status(500).json({ message: "서버 오류" });
    }
});

/**
 * ✅ POST /match_cache_user
 * - 캐시된 데이터를 저장하거나 업데이트
 * - 저장할 때 `corpImage`가 없으면 DB에서 가져와 추가
 */
router.post("/", async (req, res) => {
    const { userId, corpId, content } = req.body;
    if (!userId || !corpId || !content) {
        return res.status(400).json({ message: "userId, corpId, content 필요" });
    }

    try {
        let updatedContent = { ...content };

        // ✅ `corpImage`가 없으면 추가
        if (!updatedContent.corpImage) {
            const corpImage = await getFirstCorpImage(corpId);
            updatedContent.corpImage = corpImage;
        }

        const contentStr = JSON.stringify(updatedContent);

        await db.query(
            `INSERT INTO match_user_card_cache (user_id, corp_id, content)
             VALUES (?, ?, ?)
             ON DUPLICATE KEY UPDATE
               content = VALUES(content),
               updated_at = NOW()`,
            [userId, corpId, contentStr]
        );

        return res.status(200).json({ success: true });
    } catch (error) {
        console.error("[POST /match_cache_user] DB 오류:", error);
        return res.status(500).json({ message: "서버 오류" });
    }
});

module.exports = router;
