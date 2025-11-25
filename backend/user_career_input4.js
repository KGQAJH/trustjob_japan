// user_career_input4.js
const express = require("express");
const fs = require("fs");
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

// 사용자 파일 목록 조회
router.get("/files", async (req, res) => {
    try {
        const { userId } = req.query;

        if (!userId) {
            return res.status(400).json({ success: false, message: "userId가 필요합니다." });
        }

        const [files] = await db.query(
            "SELECT id, user_id, file_type, original_name, stored_name, original_s3_url, compressed_s3_url, created_at FROM user_files WHERE user_id = ? ORDER BY id DESC",
            [userId]
        );

        return res.status(200).json({
            success: true,
            files: files
        });
    } catch (error) {
        console.error("[ERROR] 파일 목록 조회 중 오류:", error);
        return res.status(500).json({ success: false, message: "서버 오류" });
    }
});

// 파일 삭제
router.delete("/files/:fileId", async (req, res) => {
    try {
        const { fileId } = req.params;
        const { userId } = req.query;

        if (!fileId || !userId) {
            return res.status(400).json({ success: false, message: "fileId와 userId가 필요합니다." });
        }

        // 파일 정보 조회 (본인 소유 확인 및 S3 키 가져오기)
        const [[file]] = await db.query(
            "SELECT id, user_id, file_type, stored_name, original_s3_url, compressed_s3_url FROM user_files WHERE id = ? AND user_id = ?",
            [fileId, userId]
        );

        if (!file) {
            return res.status(404).json({ success: false, message: "파일을 찾을 수 없거나 권한이 없습니다." });
        }

        // S3에서 파일 삭제
        try {
            // 원본 파일 삭제
            if (file.original_s3_url) {
                const originalKey = file.original_s3_url.split('.com/')[1]; // URL에서 키 추출
                if (originalKey) {
                    await s3.deleteObject({
                        Bucket: S3_BUCKET_NAME2,
                        Key: originalKey
                    }).promise();
                    console.log(`[INFO] S3 원본 파일 삭제: ${originalKey}`);
                }
            }

            // 압축 파일 삭제
            if (file.compressed_s3_url) {
                const compressedKey = file.compressed_s3_url.split('.com/')[1];
                if (compressedKey) {
                    await s3.deleteObject({
                        Bucket: S3_BUCKET_NAME2,
                        Key: compressedKey
                    }).promise();
                    console.log(`[INFO] S3 압축 파일 삭제: ${compressedKey}`);
                }
            }
        } catch (s3Error) {
            console.error("[WARN] S3 파일 삭제 실패 (계속 진행):", s3Error.message);
            // S3 삭제 실패해도 DB는 삭제
        }

        // DB에서 파일 정보 삭제
        await db.query("DELETE FROM user_files WHERE id = ? AND user_id = ?", [fileId, userId]);

        // career_score 감소 (파일 타입에 따라)
        if (file.file_type !== 'portfolio') {
            await db.query(
                "UPDATE users SET career_score = GREATEST(0, COALESCE(career_score, 0) - 1) WHERE id = ?",
                [userId]
            );
            console.log(`[INFO] career_score 1점 감소 (userId: ${userId})`);
        } else {
            await db.query(
                "UPDATE users SET portfolio_score = 0 WHERE id = ?",
                [userId]
            );
            console.log(`[INFO] portfolio_score 0으로 설정 (userId: ${userId})`);
        }

        return res.status(200).json({
            success: true,
            message: "파일이 삭제되었습니다."
        });
    } catch (error) {
        console.error("[ERROR] 파일 삭제 중 오류:", error);
        return res.status(500).json({ success: false, message: "서버 오류" });
    }
});

// 파일 업로드 라우터 (express-fileupload 사용)
router.post("/uploadFiles", async (req, res) => {
    const { userId, fileType } = req.body;

    // 필수 값 검증
    if (!req.files || !req.files.file) {
        console.error("[ERROR] 파일이 업로드되지 않았습니다.");
        return res.status(400).send({ message: "파일이 필요합니다." });
    }

    const file = req.files.file;

    if (!userId || !fileType) {
        console.error("[ERROR] 유저 ID 또는 파일 유형이 누락되었습니다.");
        return res.status(400).send({ message: "유저 ID, 파일 유형이 누락되었습니다." });
    }

    if (!allowedTypes.has(fileType)) {
        console.error("[ERROR] 유효하지 않은 파일 유형입니다.");
        return res.status(400).send({ message: "유효하지 않은 파일 유형입니다." });
    }

    // 파일 개수 제한 확인
    try {
        const [existingFiles] = await db.query(
            "SELECT COUNT(*) as count FROM user_files WHERE user_id = ? AND file_type = ?",
            [userId, fileType]
        );

        const currentCount = existingFiles[0].count;
        const limits = {
            'education': 1,      // 졸업증명서 1개
            'certificate': 3,    // 자격증 3개
            'portfolio': 3       // 포트폴리오 3개
        };

        const limit = limits[fileType];
        if (currentCount >= limit) {
            console.error(`[ERROR] ${fileType} 파일은 최대 ${limit}개까지만 업로드 가능합니다.`);
            return res.status(400).send({
                message: `${fileType === 'education' ? '졸업증명서' : fileType === 'certificate' ? '자격증' : '포트폴리오'}는 최대 ${limit}개까지만 업로드할 수 있습니다.`
            });
        }
    } catch (countError) {
        console.error("[ERROR] 파일 개수 확인 중 오류:", countError);
        return res.status(500).send({ message: "파일 개수 확인 중 오류가 발생했습니다." });
    }

    // 파일 확장자 검증
    const ext = path.extname(file.name).toLowerCase();
    if (!allowedExtensions.includes(ext)) {
        console.error("[ERROR] 허용되지 않는 파일 형식입니다:", ext);
        return res.status(400).send({ message: "허용되지 않는 파일 형식입니다." });
    }

    // 파일 크기 검증
    if (file.size > 10 * 1024 * 1024) {
        console.error("[ERROR] 파일 크기가 10MB를 초과합니다:", file.size);
        return res.status(400).send({ message: "파일 크기가 10MB를 초과합니다." });
    }

    try {
        // 한글 파일명 처리
        const originalFileName = file.name;
        const uniqueFileName = `${userId}-${Date.now()}-${uuidv4()}`;
        const s3Key = `${uniqueFileName}${ext}`;

        // 파일 데이터 읽기 (useTempFiles: true이므로 tempFilePath 사용)
        const fileBuffer = fs.readFileSync(file.tempFilePath);

        // S3 업로드 설정 (원본 파일)
        const originalS3Params = {
            Bucket: S3_BUCKET_NAME2,
            Key: s3Key,
            Body: fileBuffer,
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
                const compressedBuffer = await sharp(fileBuffer)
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
    console.error("[ERROR] 서버 에러:", err.message);
    res.status(500).send({ message: `서버 에러: ${err.message}` });
});

module.exports = router;
