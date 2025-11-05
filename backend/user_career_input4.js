// user_career_input4.js
const express = require("express");
const multer = require("multer");
const path = require("path");
const crypto = require("crypto");
const uuidv4 = () => crypto.randomUUID();
const AWS = require("aws-sdk");
const db = require("./db");
const sharp = require("sharp"); // sharp 라이브러리 추가

const router = express.Router();

// 환경 변수 검증
const {
    AWS_ACCESS_KEY_ID,
    AWS_SECRET_ACCESS_KEY,
    AWS_REGION,
    S3_BUCKET_NAME2,
} = process.env;

if (!AWS_ACCESS_KEY_ID || !AWS_SECRET_ACCESS_KEY || !AWS_REGION || !S3_BUCKET_NAME2) {
    console.error("필수 환경 변수가 설정되지 않았습니다.");
    console.log("[DEBUG] 실제 S3_BUCKET_NAME2:", process.env.S3_BUCKET_NAME2);
    
    console.error("AWS_ACCESS_KEY_ID:", AWS_ACCESS_KEY_ID);
    // AWS_SECRET_ACCESS_KEY는 출력하지 않거나 일부만 표시
    console.error("AWS_SECRET_ACCESS_KEY:", AWS_SECRET_ACCESS_KEY ? "******" : undefined);
    console.error("AWS_REGION:", AWS_REGION);
    console.error("S3_BUCKET_NAME2:", S3_BUCKET_NAME2);
    process.exit(1); // 서버를 시작하지 않고 종료
}

// AWS S3 설정
AWS.config.update({
    accessKeyId: AWS_ACCESS_KEY_ID,
    secretAccessKey: AWS_SECRET_ACCESS_KEY,
    region: AWS_REGION,
});

const s3 = new AWS.S3();

// 허용된 파일 확장자 및 유형 설정
const allowedExtensions = [".hwp", ".docx", ".xlsx", ".pdf", ".xls", ".ppt", ".pptx", ".txt", ".jpg", ".jpeg", ".png", ".gif"];
const allowedTypes = new Set([
      "education",    // 🎓 졸업증명서
      "certificate",  // 📜 자격증
      "portfolio",    // 💼 포트폴리오
    ]);
const imageExtensions = new Set([".jpg", ".jpeg", ".png", ".gif"]); // 이미지 파일 확장자 추가

// Multer 설정
const storage = multer.memoryStorage();

const fileFilter = (req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    if (allowedExtensions.includes(ext)) {
        cb(null, true);
    } else {
        cb(new Error("허용되지 않는 파일 형식입니다."));
    }
};

const upload = multer({
    storage: storage,
    fileFilter: fileFilter,
    limits: {
        fileSize: 10 * 1024 * 1024, // 10MB
    },
});

// 파일 업로드 라우터
router.post("/uploadFiles", upload.single("file"), async (req, res) => {
    const { userId, fileType } = req.body;
    const file = req.file;

    // 필수 값 검증
    if (!userId || !file || !fileType) {
        console.error("[ERROR] 유저 ID, 파일 또는 파일 유형이 누락되었습니다.");
        return res.status(400).send({ message: "유저 ID, 파일 또는 파일 유형이 누락되었습니다." });
    }

    if (!allowedTypes.has(fileType)) {
        console.error("[ERROR] 유효하지 않은 파일 유형입니다.");
        return res.status(400).send({ message: "유효하지 않은 파일 유형입니다." });
    }

    try {
        // 한글 파일명 처리
        const originalFileName = Buffer.from(file.originalname, "latin1").toString("utf8");
        const uniqueFileName = `${userId}-${Date.now()}-${uuidv4()}`;
        const ext = path.extname(originalFileName).toLowerCase();
        const s3Key = `${uniqueFileName}${ext}`;

        // S3 업로드 설정 (원본 파일)
        const originalS3Params = {
            Bucket: S3_BUCKET_NAME2,
            Key: s3Key, // 수정된 변수명
            Body: file.buffer,
            ContentType: file.mimetype,
        };

        console.log("[DEBUG] 원본 파일 S3 업로드 시작:", originalS3Params);
        const originalS3Result = await s3.upload(originalS3Params).promise();
        console.log("[DEBUG] 원본 파일 S3 업로드 완료:", originalS3Result);

        let compressedS3Result = null;

        // 파일이 이미지인지 확인
        if (imageExtensions.has(ext)) {
            try {
                // 이미지 압축 (예: 너비 800px으로 조정, JPEG 품질 80%)
                const compressedBuffer = await sharp(file.buffer)
                    .resize({ width: 800 }) // 필요에 따라 조정
                    .jpeg({ quality: 80 })
                    .toBuffer();

                const compressedKey = `${uniqueFileName}-compressed.jpeg`;

                const compressedS3Params = {
                    Bucket: S3_BUCKET_NAME2,
                    Key: compressedKey, // 수정된 변수명
                    Body: compressedBuffer,
                    ContentType: "image/jpeg",
                };

                console.log("[DEBUG] 압축 파일 S3 업로드 시작:", compressedS3Params);
                compressedS3Result = await s3.upload(compressedS3Params).promise();
                console.log("[DEBUG] 압축 파일 S3 업로드 완료:", compressedS3Result);
            } catch (sharpError) {
                console.error("[ERROR] 이미지 압축 실패:", sharpError);
                // 압축 실패 시 원본 파일만 저장
            }
        }

        // 데이터베이스 저장
        const query = `
            INSERT INTO user_files 
            (user_id, file_type, original_name, stored_name, original_s3_url, compressed_s3_url)
            VALUES (?, ?, ?, ?, ?, ?)
        `;
        const [result] = await db.query(query, [
            userId,
            fileType,
            originalFileName,
            uniqueFileName,
            originalS3Result.Location,
            compressedS3Result ? compressedS3Result.Location : null,
        ]);

        await updateCareerScore(userId, fileType);


        res.status(200).send({
            message: "파일 업로드 및 저장 성공",
            fileId: result.insertId,
            originalFileName,
            s3Url: originalS3Result.Location,
            compressedS3Url: compressedS3Result ? compressedS3Result.Location : null,
        });
    } catch (error) {
        console.error("[ERROR] 파일 업로드 중 오류 발생:", error);
        console.error("[ERROR] Error name:", error.name);
        console.error("[ERROR] Error message:", error.message);
        console.error("[ERROR] Error stack:", error.stack);
        res.status(500).send({
            message: "서버 오류 발생",
            error: error.message,
            errorType: error.name
        });
    }
});

async function updateCareerScore(userId, fileType) {
    try {
        console.log(`[DEBUG] req.body.userId = ${userId}, typeof = ${typeof userId}`);

        // 현재 career_score 및 portfolio_score 조회
        const [user] = await db.query(
            "SELECT COALESCE(career_score, 0) AS career_score, COALESCE(portfolio_score, 0) AS portfolio_score FROM users WHERE id = ?",
            [userId]
        );

        if (user.length === 0) {
            console.error(`[ERROR] 유저 ${userId}를 찾을 수 없습니다.`);
            return;
        }

        let careerScore = user[0].career_score;
        let portfolioScore = user[0].portfolio_score;

        console.log(`[DEBUG] 기존 점수 - career_score: ${careerScore}, portfolio_score: ${portfolioScore}`);

        // 📌 경력 점수는 최대 3점까지 증가 가능
        if (fileType !== "portfolio") {
            careerScore = Math.min(careerScore + 1, 3);
        }

        // 📌 포트폴리오 업로드 시 portfolio_score가 0이면 1로 업데이트
        if (fileType === "portfolio" && portfolioScore === 0) {
            portfolioScore = 1;
            console.log("[DEBUG] portfolio_score 1점 추가");
        }

        // 📌 최종 점수 업데이트
        await db.query(
            "UPDATE users SET career_score = ?, portfolio_score = ? WHERE id = ?",
            [careerScore, portfolioScore, userId]
        );

        console.log(`[INFO] 유저 ${userId} 점수 업데이트: career_score=${careerScore}, portfolio_score=${portfolioScore}`);
    } catch (error) {
        console.error("[ERROR] career_score 업데이트 중 오류 발생:", error);
    }
}

// 에러 처리 미들웨어
router.use((err, req, res, next) => {
    if (err instanceof multer.MulterError) {
        console.error("[ERROR] Multer 에러:", err.message);
        return res.status(400).send({ message: `파일 업로드 에러: ${err.message}` });
    }
    console.error("[ERROR] 서버 에러:", err.message);
    res.status(500).send({ message: `서버 에러: ${err.message}` });
});

module.exports = router;
