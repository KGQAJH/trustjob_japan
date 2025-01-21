const express = require("express");
const multer = require("multer");
const path = require("path");
const { v4: uuidv4 } = require("uuid");
const AWS = require("aws-sdk");
const db = require("./db");

const router = express.Router();

// 환경 변수 검증
const {
    AWS_ACCESS_KEY_ID,
    AWS_SECRET_ACCESS_KEY,
    AWS_REGION,
    S3_BUCKET_NAME,
} = process.env;

if (!AWS_ACCESS_KEY_ID || !AWS_SECRET_ACCESS_KEY || !AWS_REGION || !S3_BUCKET_NAME) {
    console.error("필수 환경 변수가 설정되지 않았습니다.");
    console.error("AWS_ACCESS_KEY_ID:", AWS_ACCESS_KEY_ID);
    console.error("AWS_SECRET_ACCESS_KEY:", AWS_SECRET_ACCESS_KEY);
    console.error("AWS_REGION:", AWS_REGION);
    console.error("S3_BUCKET_NAME:", S3_BUCKET_NAME);
    process.exit(1); // 서버를 시작하지 않고 종료
}

// AWS S3 설정
AWS.config.update({
    accessKeyId: AWS_ACCESS_KEY_ID,
    secretAccessKey: AWS_SECRET_ACCESS_KEY,
    region: AWS_REGION,
});

const s3 = new AWS.S3();

const allowedExtensions = [".hwp", ".docx", ".xlsx", ".pdf", ".xls", ".ppt", ".pptx", ".txt"];
const allowedTypes = new Set(["tax", "employment", "portfolio"]);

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

    if (!userId || !file || !fileType) {
        return res.status(400).send({ message: "유저 ID, 파일 또는 파일 유형이 누락되었습니다." });
    }

    if (!allowedTypes.has(fileType)) {
        return res.status(400).send({ message: "유효하지 않은 파일 유형입니다." });
    }

    try {
        // 한글 파일명 처리
        const originalFileName = Buffer.from(file.originalname, "latin1").toString("utf8");
        const uniqueFileName = `${userId}-${Date.now()}-${uuidv4()}`;
        const s3Key = `${uniqueFileName}${path.extname(originalFileName)}`;

        // S3 업로드 설정
        const s3Params = {
            Bucket: S3_BUCKET_NAME,
            Key: s3Key,
            Body: file.buffer,
            ContentType: file.mimetype,
        };

        console.log("[DEBUG] S3 파일 업로드 시작:", s3Params);
        const s3Result = await s3.upload(s3Params).promise();
        console.log("[DEBUG] S3 파일 업로드 완료:", s3Result);

        // 데이터베이스 저장
        const query = `
            INSERT INTO user_files 
            (user_id, file_type, original_name, stored_name, original_s3_url)
            VALUES (?, ?, ?, ?, ?)
        `;
        const [result] = await db.query(query, [
            userId,
            fileType,
            originalFileName,
            uniqueFileName,
            s3Result.Location,
        ]);

        res.status(200).send({
            message: "파일 업로드 및 저장 성공",
            fileId: result.insertId,
            originalFileName,
            s3Url: s3Result.Location,
        });
    } catch (error) {
        console.error("[ERROR] 파일 업로드 중 오류 발생:", error);
        res.status(500).send({ message: "서버 오류 발생", error });
    }
});

module.exports = router;
