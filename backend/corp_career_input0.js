/**********************************************************************
 * user_career_input1.js ― 학력·경력 · 이미지 업로드 통합 라우터
 * 2025-05-20 수정본 (★ 표시-부분이 이번에 반영된 코드)
 *********************************************************************/
const express  = require("express");
const multer   = require("multer");
const path     = require("path");
const fs       = require("fs");
const crypto = require("crypto");
const uuidv4 = () => crypto.randomUUID();
const sharp    = require("sharp");
const AWS      = require("aws-sdk");
const ffmpeg   = require("fluent-ffmpeg");                          // ★ 추가
const ffmpegPath = require("@ffmpeg-installer/ffmpeg").path;       // ★ 추가
ffmpeg.setFfmpegPath(ffmpegPath); 
const ffprobePath = require("@ffprobe-installer/ffprobe").path;   // ★ 추가
ffmpeg.setFfprobePath(ffprobePath);      
const db       = require("./db");
const router   = express.Router();



/*───────────────────────────────────────────────────────────────────┐
│ 1. AWS / 환경 변수 체크                                           │
└───────────────────────────────────────────────────────────────────*/
const {
  AWS_ACCESS_KEY_ID,
  AWS_SECRET_ACCESS_KEY,
  AWS_REGION,
  S3_BUCKET_NAME,
} = process.env;

if (!AWS_ACCESS_KEY_ID || !AWS_SECRET_ACCESS_KEY || !AWS_REGION || !S3_BUCKET_NAME) {
  console.error("필수 환경 변수가 설정되지 않았습니다.");
  console.error({ AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, AWS_REGION, S3_BUCKET_NAME });
  process.exit(1);
}

AWS.config.update({
  accessKeyId: AWS_ACCESS_KEY_ID,
  secretAccessKey: AWS_SECRET_ACCESS_KEY,
  region: AWS_REGION,
});

const s3 = new AWS.S3();

/*───────────────────────────────────────────────────────────────────┐
│ 2. 공통 상수 & Multer 설정                                       │
└───────────────────────────────────────────────────────────────────*/
const allowedExtensions = [".jpg", ".jpeg", ".png", ".gif", ".mp4", ".mov", ".m4v", ".avi"];
const allowedTypes      = new Set(["overview", "inview"]);          // ← 필요 타입만 남김
const TABLE_NAME        = "uploaded_images";                     // ★ 변경

// 메모리 버퍼 방식
const storage = multer.memoryStorage();
const fileFilter = (req, file, cb) => {
  const ext = path.extname(file.originalname).toLowerCase();
  if (allowedExtensions.includes(ext)) cb(null, true);
  else cb(new Error("허용되지 않는 파일 형식입니다."));
};

const upload = multer({
  storage,
  fileFilter,
  limits: { fileSize: 200 * 1024 * 1024 }, // 10 MB
});

/*───────────────────────────────────────────────────────────────────┐
│ 5. 이미지 업로드 (/uploadFiles)                                   │
└───────────────────────────────────────────────────────────────────*/
router.post("/uploadFiles", upload.single("file"), async (req, res) => {
  console.log("📥 [uploadFiles] 요청 도착");  // 이 줄이 절대 찍혀야 함
  console.log("➡️ req.body:", req.body);
  console.log("➡️ req.file:", req.file);
  
  const { corpId } = req.body;
  const fileType = (req.body.fileType || "").toLowerCase();    // ← 대소문자 정규화
  const imageType = req.body.imageType || (fileType === "overview" && req.body.isLogo === "true" ? "main" : "sub");  // ← type: main 또는 sub
  const file = req.file;

  console.log("📥 [uploadFiles] 요청 수신됨");
  console.log("➡️ corpId:", corpId);
  console.log("➡️ fileType:", fileType);
  console.log("➡️ file.originalname:", file?.originalname || "없음");
  console.log("➡️ file.mimetype:", file?.mimetype || "없음");
  console.log("➡️ file.size:", file?.size || "없음");

  if (!corpId || !file || !fileType) {
    console.warn("⚠️ 필수 값 누락");
    return res.status(400).json({ message: "유저 ID·파일·파일유형이 누락되었습니다." });
  }

  if (!allowedTypes.has(fileType)) {
    console.warn("⚠️ 유효하지 않은 파일 유형:", fileType);
    return res.status(400).json({ message: "유효하지 않은 파일 유형입니다." });
  }

  const conn = await db.getConnection();

  try {
    const ext = path.extname(file.originalname).toLowerCase();
    const timestamp = Date.now();
    const uuid = uuidv4();
    const baseName = `${corpId}-${timestamp}-${uuid}`;
    const originalKey = `${baseName}-original${ext}`;
    const compressedKey = `${baseName}-compressed.jpeg`;

    console.log("🧷 파일 키 생성 완료:", originalKey, compressedKey);

    // 원본 업로드
    const originalS3 = await s3.upload({
      Bucket: S3_BUCKET_NAME,
      Key: originalKey,
      Body: file.buffer,
      ContentType: file.mimetype,
    }).promise();
    console.log("📤 S3 원본 업로드 완료:", originalS3.Location);

    // 압축 및 업로드
    const compressedBuf = await sharp(file.buffer)
      .resize({ width: 800 })
      .jpeg({ quality: 80 })
      .toBuffer();

    const compressedS3 = await s3.upload({
      Bucket: S3_BUCKET_NAME,
      Key: compressedKey,
      Body: compressedBuf,
      ContentType: "image/jpeg",
    }).promise();
    console.log("📉 S3 압축본 업로드 완료:", compressedS3.Location);

    // DB 저장 (type 포함)
    const result = await conn.execute(
      `INSERT INTO uploaded_images_corp
         (corp_id, original_name,
          s3_key,            s3_url,
          compressed_s3_key, compressed_s3_url,
          saved_name,        compressed_path, type)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        corpId,
        file.originalname,
        originalKey,
        originalS3.Location,
        compressedKey,
        compressedS3.Location,
        baseName,
        compressedKey,
        imageType, // type: main 또는 sub
      ],
    );
    console.log("🛢️ DB 저장 완료:", result[0]);

    // users 테이블에 반영 (id 전용)
    if (fileType === "id") {

      console.log("🖼️ users.user_image 업데이트 완료");
    }

    res.json({
      message: "파일 업로드·DB 저장 완료",
      s3Url: compressedS3.Location,
    });
  } catch (err) {
    console.error("❌ [uploadFiles] 오류 발생:", err.message);
    console.error(err.stack);
    res.status(500).json({
      message: "파일 업로드 중 서버 오류",
      error: err.message,
      stack: err.stack?.split('\n'),
    });
  } finally {
    conn.release();
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ 6. 기업 이미지 조회 (/getImages)                                   │
└───────────────────────────────────────────────────────────────────*/
router.get("/getImages", async (req, res) => {
  const { corpId } = req.query;

  if (!corpId) {
    return res.status(400).json({ ok: false, message: "corpId가 필요합니다." });
  }

  const conn = await db.getConnection();
  try {
    const [rows] = await conn.execute(
      `SELECT id, compressed_s3_url, type
       FROM uploaded_images_corp
       WHERE corp_id = ?
       ORDER BY type DESC, id ASC`,
      [corpId]
    );

    // type='main'이 먼저 오도록 정렬됨
    const images = rows.map(row => ({
      id: row.id,
      url: row.compressed_s3_url,
      type: row.type, // 'main' 또는 'sub'
    }));

    res.json({ ok: true, images });
  } catch (err) {
    console.error("❌ [getImages] 오류:", err.message);
    res.status(500).json({ ok: false, message: "이미지 조회 중 오류 발생" });
  } finally {
    conn.release();
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ 7. 기업 이미지 삭제 (/deleteImage)                                  │
└───────────────────────────────────────────────────────────────────*/
router.delete("/deleteImage", async (req, res) => {
  const { corpId, imageUrl } = req.body;

  if (!corpId || !imageUrl) {
    return res.status(400).json({ ok: false, message: "corpId와 imageUrl이 필요합니다." });
  }

  const conn = await db.getConnection();
  try {
    // DB에서 이미지 정보 조회
    const [rows] = await conn.execute(
      `SELECT id, s3_key, compressed_s3_key
       FROM uploaded_images_corp
       WHERE corp_id = ? AND (compressed_s3_url = ? OR s3_url = ?)`,
      [corpId, imageUrl, imageUrl]
    );

    if (rows.length === 0) {
      return res.status(404).json({ ok: false, message: "이미지를 찾을 수 없습니다." });
    }

    const image = rows[0];

    // S3에서 원본 및 압축본 삭제
    const deletePromises = [];
    if (image.s3_key) {
      deletePromises.push(
        s3.deleteObject({
          Bucket: S3_BUCKET_NAME,
          Key: image.s3_key,
        }).promise()
      );
    }
    if (image.compressed_s3_key) {
      deletePromises.push(
        s3.deleteObject({
          Bucket: S3_BUCKET_NAME,
          Key: image.compressed_s3_key,
        }).promise()
      );
    }

    await Promise.all(deletePromises);
    console.log("🗑️ S3 이미지 삭제 완료:", image.s3_key, image.compressed_s3_key);

    // DB에서 레코드 삭제
    await conn.execute(
      `DELETE FROM uploaded_images_corp WHERE id = ?`,
      [image.id]
    );
    console.log("🛢️ DB 레코드 삭제 완료:", image.id);

    res.json({ ok: true, message: "이미지 삭제 완료" });
  } catch (err) {
    console.error("❌ [deleteImage] 오류:", err.message);
    res.status(500).json({ ok: false, message: "이미지 삭제 중 오류 발생", error: err.message });
  } finally {
    conn.release();
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ 8. Multer 전역 에러 핸들러                                        │
└───────────────────────────────────────────────────────────────────*/
router.use((err, req, res, next) => {
  console.error("🔴 [corp_career_input0] 에러 발생:", err.message);
  console.error("🔴 에러 타입:", err.constructor.name);
  console.error("🔴 에러 스택:", err.stack);

  // busboy 관련 에러 처리
  if (err.message && err.message.includes('Unexpected end of form')) {
    console.error("❌ [busboy] Unexpected end of form - 파일 업로드가 중단됨");
    console.error("   - 파일 크기가 너무 큰지 확인");
    console.error("   - 네트워크 연결 상태 확인");
    console.error("   - 클라이언트에서 요청을 취소했는지 확인");
    return res.status(400).json({
      message: "파일 업로드가 중단되었습니다. 파일 크기나 네트워크 연결을 확인해주세요.",
      error: "FILE_UPLOAD_INTERRUPTED"
    });
  }

  if (err instanceof multer.MulterError) {
    return res.status(400).send({ message: `파일 업로드 에러: ${err.message}` });
  }
  next(err);
});

module.exports = router;
