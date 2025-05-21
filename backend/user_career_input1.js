/**********************************************************************
 * user_career_input1.js ― 학력·경력 · 이미지 업로드 통합 라우터
 * 2025-05-20 수정본 (★ 표시-부분이 이번에 반영된 코드)
 *********************************************************************/
const express  = require("express");
const multer   = require("multer");
const path     = require("path");
const fs       = require("fs");
const { v4: uuidv4 } = require("uuid");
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
const allowedTypes      = new Set(["id", "full", "face", "shortform"]); // ★ 변경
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
│ 3. 학력 저장 (/saveEducation)                                     │
└───────────────────────────────────────────────────────────────────*/
router.post("/saveEducation", async (req, res) => {
    const conn = await db.getConnection();
    await conn.beginTransaction();
  
    console.log("[/saveEducation] BODY =", JSON.stringify(req.body, null, 2));
  
    try {
      const { userId, educationList } = req.body;
  
      // ★ 1) userId 검증을 가장 먼저
      if (!userId || String(userId).trim() === "") {
        throw new Error("userId 누락");
      }
  
      // ★ 2) educationList 타입/길이 검증
      if (!Array.isArray(educationList) || educationList.length === 0) {
        throw new Error("educationList가 비었습니다.");
      }
  
      console.log("[/saveEducation] userId =", userId,
                  "| educationList.length =", educationList.length);
  
      for (const [idx, edu] of educationList.entries()) {
        const { level, state, schoolName, duration } = edu;
        console.log(`[saveEducation] (${idx})`, edu);
        if (!level || !state || !schoolName || !duration) {
          throw new Error("학력 필수 필드 누락");
        }
        await conn.execute(
          `REPLACE INTO user_education
             (user_id, level, state, school_name, duration)
           VALUES (?,       ?,     ?,     ?,          ?)`,
          [userId, level, state, schoolName, duration],
        );
      }
  
      await conn.commit();
      console.log("[/saveEducation] ✅ COMMIT 완료");
      res.json({ message: "학력 저장 완료", count: educationList.length });
    } catch (e) {
      await conn.rollback();
      console.error("[/saveEducation] ❌ ROLLBACK:", e.message);
      res.status(400).json({ error: e.message });
    } finally {
      conn.release();
    }
  });

/*───────────────────────────────────────────────────────────────────┐
│ 4. 경력 저장 (/career)                                            │
└───────────────────────────────────────────────────────────────────*/
router.post("/career", async (req, res) => {
  const conn = await db.getConnection();
  await conn.beginTransaction();

  try {
    const { userId, careerList = [] } = req.body;

    if (!userId) throw new Error("userId 누락");
    if (!Array.isArray(careerList) || careerList.length === 0)
      throw new Error("경력 리스트가 비었습니다.");
    if (careerList.length > 3)
      throw new Error("경력은 최대 3개까지 입력할 수 있습니다.");

    // 기존 경력 삭제 후 재삽입
    await conn.execute("DELETE FROM user_career WHERE user_id = ?", [userId]);

    for (const { company, task, duration } of careerList) {
      if (!company || !task || !duration) {
        throw new Error("경력 필수 필드 누락");
      }
      await conn.execute(
        `INSERT INTO user_career (user_id, company, task, duration)
               VALUES          (?,       ?,       ?,    ?)`,
        [userId, company, task, duration],
      );
    }

    await conn.commit();
    res.json({ message: "경력 저장 완료", count: careerList.length });
  } catch (e) {
    await conn.rollback();
    console.error(e);
    res.status(400).json({ error: e.message });
  } finally {
    conn.release();
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ 5. 이미지 업로드 (/uploadFiles)                                   │
└───────────────────────────────────────────────────────────────────*/
router.post("/uploadFiles", upload.single("file"), async (req, res) => {
    const { userId, fileType } = req.body;
    const file = req.file;
  
    if (!userId || !file || !fileType)
      return res.status(400).json({ message: "유저 ID·파일·파일유형이 누락되었습니다." });
  
    if (!allowedTypes.has(fileType))
      return res.status(400).json({ message: "유효하지 않은 파일 유형입니다." });
  
    /* 0) DB 커넥션 */
    const conn = await db.getConnection();
  
    try {
      /* 1) 파일명 / S3 키 생성 */
      const ext             = path.extname(file.originalname).toLowerCase();
      const timestamp        = Date.now();
      const uuid             = uuidv4();
      const baseName         = `${userId}-${timestamp}-${uuid}`;      // saved_name
      const originalKey      = `${baseName}-original${ext}`;
      const compressedKey    = `${baseName}-compressed.jpeg`;
  
      /* 2) S3 - 원본 업로드 */
      const originalS3 = await s3.upload({
        Bucket: S3_BUCKET_NAME,
        Key: originalKey,
        Body: file.buffer,
        ContentType: file.mimetype,
      }).promise();
  
      /* 3) 압축 & S3 업로드 */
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
  
      /* 4) DB 저장 — uploaded_images */
      await conn.execute(
        `INSERT INTO uploaded_images
           (user_id, original_name,
            s3_key,            s3_url,
            compressed_s3_key, compressed_s3_url,
            saved_name,        compressed_path)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          userId,
          file.originalname,             // original_name
          originalKey,                   // s3_key
          originalS3.Location,           // s3_url
          compressedKey,                 // compressed_s3_key
          compressedS3.Location,         // compressed_s3_url
          baseName,                      // saved_name
          compressedKey,                 // compressed_path (필요시 실제 경로로 교체)
        ],
      );
  
      /* 5) 증명사진이면 users.user_image 갱신 */
      if (fileType === "id") {
          await conn.execute(
            "UPDATE users SET user_image = ? WHERE id = ?",
            [compressedS3.Location, userId],
          );
        }
  
      res.json({
        message: "파일 업로드·DB 저장 완료",
        s3Url: compressedS3.Location,
      });
    } catch (err) {
        console.error("[uploadFiles] 오류:", err);
        res.status(500).json({
          message: "파일 업로드 중 서버 오류",
          error: err.message,            // 핵심 메시지
          stack: err.stack?.split('\n'), // 선택: 스택 배열
        });
      }
  });

  /*───────────────────────────────────────────────────────────────────┐
│ 6. 숏폼 업로드 (/uploadShortform)                                   │
└───────────────────────────────────────────────────────────────────*/
  
router.post("/uploadShortform", upload.single("file"), async (req, res) => {
    const { userId } = req.body;
    const file = req.file;
  
    console.log("📥 [uploadShortform] 요청 수신됨");
    console.log("➡️ userId:", userId);
    console.log("➡️ file:", file?.originalname || "없음");
  
    if (!userId || !file) {
      console.warn("⚠️ userId 또는 파일 누락");
      return res.status(400).send({ message: "유저 ID와 파일은 필수입니다." });
    }
  
    let origS3, compS3, thumbS3, durationSec;
  
    try {
      const ext = path.extname(file.originalname);
      const base = `${userId}-${Date.now()}-${uuidv4()}`;
      const origKey = `${base}-original${ext}`;
      const compKey = `${base}-compressed.mp4`;
      const thumbKey = `${base}-thumb.jpg`;
  
      console.log("🧷 파일 키 생성 완료:", origKey, compKey, thumbKey);
  
      // 1. 원본 영상 S3 업로드
      origS3 = await s3.upload({
        Bucket: S3_BUCKET_NAME,
        Key: origKey,
        Body: file.buffer,
        ContentType: file.mimetype,
      }).promise();
      console.log("📤 원본 업로드 완료:", origS3.Location);
  
      // 2. 임시 파일 생성
      const inputPath = `/tmp/${base}-input${ext}`;
      const outputPath = `/tmp/${base}-compressed.mp4`;
      const thumbPath = `/tmp/${base}-thumb.jpg`;
      fs.writeFileSync(inputPath, file.buffer);
      console.log("🗂️ 임시 파일 저장 완료:", inputPath);
  
      // 3. 압축 영상 생성
      await new Promise((resolve, reject) => {
        ffmpeg(inputPath)
          .outputOptions([
            "-vf", "scale=720:-2",
            "-t", "60",
            "-preset", "ultrafast",
            "-c:v", "libx264",
            "-c:a", "aac"
          ])
          .save(outputPath)
          .on("end", () => {
            console.log("✅ 압축 영상 생성 완료:", outputPath);
            resolve();
          })
          .on("error", (err) => {
            console.error("❌ 압축 영상 생성 실패:", err);
            reject(err);
          });
      });
  
      // 썸네일 생성
      await new Promise((resolve, reject) => {
        ffmpeg(inputPath)
          .screenshots({
            timestamps: ["00:00:01"],
            filename: path.basename(thumbPath),
            folder: "/tmp",
            size: "480x?"
          })
          .on("end", () => {
            console.log("🖼️ 썸네일 생성 완료:", thumbPath);
            resolve();
          })
          .on("error", (err) => {
            console.error("❌ 썸네일 생성 실패:", err);
            reject(err);
          });
      });
  
      // 4. 압축영상 및 썸네일 S3 업로드
      compS3 = await s3.upload({
        Bucket: S3_BUCKET_NAME,
        Key: compKey,
        Body: fs.readFileSync(outputPath),
        ContentType: "video/mp4",
      }).promise();
      console.log("📤 압축 영상 업로드 완료:", compS3.Location);
  
      thumbS3 = await s3.upload({
        Bucket: S3_BUCKET_NAME,
        Key: thumbKey,
        Body: fs.readFileSync(thumbPath),
        ContentType: "image/jpeg",
      }).promise();
      console.log("🖼️ 썸네일 업로드 완료:", thumbS3.Location);
  
      // 5. 영상 길이 측정
      durationSec = await new Promise((resolve, reject) => {
        ffmpeg.ffprobe(inputPath, (err, metadata) => {
          if (err) {
            console.error("❌ ffprobe 오류:", err);
            reject(err);
          } else {
            console.log("⏱️ 영상 길이 측정 완료:", metadata.format.duration, "초");
            resolve(Math.floor(metadata.format.duration));
          }
        });
      });
  
      // 6. DB 저장
      await db.execute(
        `INSERT INTO uploaded_shortforms
          (user_id, original_name, s3_key, s3_url, compressed_s3_key, compressed_s3_url,
           thumbnail_key, thumbnail_url, duration_sec, saved_name)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [userId, file.originalname, origKey, origS3.Location,
         compKey, compS3.Location, thumbKey, thumbS3.Location,
         durationSec, base]
      );
      console.log("🛢️ DB 저장 완료");
  
      res.status(200).send({
        message: "숏폼 업로드 성공",
        videoUrl: compS3.Location,
        thumbnailUrl: thumbS3.Location,
        duration: durationSec
      });
    } catch (error) {
      console.error("[ERROR] 숏폼 업로드 중 오류:", error);
      res.status(500).send({ message: "서버 오류 발생", error });
    }
  
    console.log("🚀 [uploadShortform] 처리 완료");
    console.log("🎞️ Original uploaded:", origS3?.Location);
    console.log("📉 Compressed uploaded:", compS3?.Location);
    console.log("🖼️ Thumbnail uploaded:", thumbS3?.Location);
    console.log("⏱️ Duration =", durationSec, "seconds");
  });

/*───────────────────────────────────────────────────────────────────┐
│ 6. Multer 전역 에러 핸들러                                        │
└───────────────────────────────────────────────────────────────────*/
router.use((err, req, res, next) => {
  if (err instanceof multer.MulterError) {
    return res.status(400).send({ message: `파일 업로드 에러: ${err.message}` });
  }
  next(err);
});

module.exports = router;
