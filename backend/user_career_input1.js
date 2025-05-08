const express = require("express");
const multer = require("multer");
const path = require("path");
const db = require("./db");
const router = express.Router();
const fs = require("fs");
const { v4: uuidv4 } = require("uuid");
const sharp = require("sharp");
const AWS = require("aws-sdk");

// 환경 변수 검증
const {
    AWS_ACCESS_KEY_ID,
    AWS_SECRET_ACCESS_KEY,
    AWS_REGION,
    S3_BUCKET_NAME,
} = process.env;

if (!AWS_ACCESS_KEY_ID || !AWS_SECRET_ACCESS_KEY || !AWS_REGION || !S3_BUCKET_NAME) {
    console.error("필수 환경 변수가 설정되지 않았습니다.");
    console.log("[DEBUG] 실제 S3_BUCKET_NAME:", process.env.S3_BUCKET_NAME);
    console.error("AWS_ACCESS_KEY_ID:", AWS_ACCESS_KEY_ID);
    console.error("AWS_SECRET_ACCESS_KEY:", AWS_SECRET_ACCESS_KEY);
    console.error("AWS_REGION:", AWS_REGION);
    console.error("S3_BUCKET_NAME:", S3_BUCKET_NAME);
    process.exit(1); // 서버를 시작하지 않고 종료
}

// AWS S3 설정
AWS.config.update({
    accessKeyId: process.env.AWS_ACCESS_KEY_ID,
    secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY,
    region: process.env.AWS_REGION,
});

const s3 = new AWS.S3();

const allowedExtensions = [".jpg", ".jpeg", ".png", ".gif"];
const allowedTypes = new Set(["tax", "employment", "portfolio"]);
const TABLE_NAME = "user_files";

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

// 학력 데이터 저장 엔드포인트
router.post("/saveEducation", async (req, res) => {
    try {
        const { userId, educationList } = req.body;

        if (!userId || !educationList) {
            return res.status(400).send("필수 데이터가 누락되었습니다.");
        }

        // 기존 학력 삭제
        await db.execute("DELETE FROM user_education WHERE user_id = ?", [userId]);

        // 새로 삽입
        for (const edu of educationList) {
            await db.execute(
                `
                INSERT INTO user_education (user_id, level, state, school_name, duration)
                VALUES (?, ?, ?, ?, ?)
            `,
                [userId, edu.level, edu.state, edu.schoolName, edu.duration]
            );
        }

        res.status(200).send({ message: "학력 데이터가 저장되었습니다." });
    } catch (err) {
        console.error("학력 데이터 저장 오류:", err);
        res.status(500).send("DB 저장 오류 발생");
    }
});

// 경력 데이터 저장 엔드포인트 (트랜잭션 적용)
router.post("/career", async (req, res) => {
    const connection = await db.getConnection();
    await connection.beginTransaction();

    try {
        const { userId, careerList } = req.body;

        if (!userId || !careerList) {
            await connection.rollback();
            return res.status(400).send("필수 데이터가 누락되었습니다.");
        }

        // 기존 경력 삭제
        await connection.execute("DELETE FROM user_career WHERE user_id = ?", [userId]);

        // 새로 삽입
        for (const career of careerList) {
            await connection.execute(
                `
                INSERT INTO user_career (user_id, company, task, duration)
                VALUES (?, ?, ?, ?)
            `,
                [userId, career.company, career.task, career.duration]
            );
        }

        // 경력 점수 업데이트
        const [careers] = await connection.query(
            "SELECT COUNT(*) as careerCount FROM user_career WHERE user_id = ? FOR UPDATE",
            [userId]
        );

        const careerCount = careers[0].careerCount;
        const careerScore = Math.min(careerCount, 3);

        await connection.execute(
            "UPDATE users SET career_score = ? WHERE id = ?",
            [careerScore, userId]
        );

        await connection.commit();
        connection.release();

        res.status(200).send({ message: "경력 데이터가 저장되었습니다.", careerCount, careerScore });
    } catch (err) {
        await connection.rollback();
        connection.release();
        console.error("경력 데이터 저장 오류:", err);
        res.status(500).send("DB 저장 오류 발생");
    }
});


// 파일 업로드 라우터
router.post("/uploadFiles", upload.single("file"), async (req, res) => {
    const { userId, fileType } = req.body;
    const file = req.file;

    // 필수 값 검증
    if (!userId || !file || !fileType) {
        return res.status(400).send({ message: "유저 ID, 파일 또는 파일 유형이 누락되었습니다." });
    }

    if (!allowedTypes.has(fileType)) {
        return res.status(400).send({ message: "유효하지 않은 파일 유형입니다." });
    }

    try {
        // 파일 키 설정
        const originalFileName = file.originalname;
        const uniqueFileName = `${userId}-${Date.now()}-${uuidv4()}`;
        const originalKey = `${uniqueFileName}-original${path.extname(originalFileName)}`;
        const compressedKey = `${uniqueFileName}-compressed.jpeg`;

        // 원본 파일 S3 업로드
        const originalS3Params = {
            Bucket: process.env.S3_BUCKET_NAME,
            Key: originalKey,
            Body: file.buffer,
            ContentType: file.mimetype,
        };

        // 파라미터 로깅
        console.log("[DEBUG] 원본 파일 S3 업로드 파라미터:", originalS3Params);

        console.log("[DEBUG] 원본 파일 S3 업로드 시작");
        const originalS3Result = await s3.upload(originalS3Params).promise();
        console.log("[DEBUG] 원본 파일 S3 업로드 완료", originalS3Result);  

        // 압축 파일 S3 업로드
        let compressedBuffer;
        try {
            compressedBuffer = await sharp(file.buffer)
                .resize({ width: 800 }) // 이미지 너비 800px로 조정
                .jpeg({ quality: 80 }) // JPEG 품질 80%로 압축
                .toBuffer();
        } catch (sharpError) {
            console.error("[ERROR] 이미지 압축 실패:", sharpError);
            compressedBuffer = file.buffer; // 압축 실패 시 원본 버퍼 사용
        }

        const compressedS3Params = {
            Bucket: process.env.S3_BUCKET_NAME,
            Key: compressedKey,
            Body: compressedBuffer,
            ContentType: "image/jpeg",
        };

        // 파라미터 로깅
        console.log("[DEBUG] 압축 파일 S3 업로드 파라미터:", compressedS3Params);

        console.log("[DEBUG] 압축 파일 S3 업로드 시작");
        const compressedS3Result = await s3.upload(compressedS3Params).promise();
        console.log("[DEBUG] 압축 파일 S3 업로드 완료", compressedS3Result);

        // 데이터베이스 저장
        const query = `
            INSERT INTO uploaded_images 
            (user_id, original_name, s3_key, s3_url, compressed_s3_key, compressed_s3_url, saved_name, compressed_path)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        `;
        const [result] = await db.query(query, [
            userId,
            originalFileName,
            originalKey,
            originalS3Result.Location,
            compressedKey,
            compressedS3Result.Location,
            uniqueFileName,
            compressedKey, // 필요 시 로컬 경로로 변경 가능
        ]);

        res.status(200).send({
            message: "파일 업로드 및 저장 성공",
            fileId: result.insertId,
            originalFileName,
            originalS3Url: originalS3Result.Location,
            compressedS3Url: compressedS3Result.Location,
        });
    } catch (error) {
        console.error("[ERROR] 파일 업로드 중 오류 발생:", error);
        // 'Bucket' 파라미터 누락 오류에 대한 구체적인 응답
        if (error.code === "MissingRequiredParameter" && error.message.includes("Bucket")) {
            return res.status(500).send({
                message: "서버 오류 발생: S3 버킷 이름이 설정되지 않았습니다.",
                error: {
                    message: error.message,
                    code: error.code,
                    time: error.time,
                },
            });
        }
        res.status(500).send({ message: "서버 오류 발생", error });
    }
});


// 에러 처리 미들웨어
router.use((err, req, res, next) => {
    if (err instanceof multer.MulterError) {
        return res.status(400).send({ message: `파일 업로드 에러: ${err.message}` });
    }
    next(err);
});

module.exports = router;
