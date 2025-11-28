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
const allowedTypes      = new Set(["id", "full", "face", "side", "shortform"]);          // ← side 타입 추가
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
│ 4. 개별 이미지 삭제 (/deleteImage/:userId/:imageType)             │
└───────────────────────────────────────────────────────────────────*/
router.delete("/deleteImage/:userId/:imageType", async (req, res) => {
  const { userId, imageType } = req.params; // imageType: 'main' 또는 'sub'
  console.log(`🗑️ [deleteImage] 요청 - userId: ${userId}, imageType: ${imageType}`);

  try {
    // DB에서 해당 타입의 이미지 조회
    const [existingImages] = await db.query(
      `SELECT id, s3_key, compressed_s3_key FROM uploaded_images
       WHERE user_id = ? AND type = ?`,
      [userId, imageType]
    );

    if (existingImages.length === 0) {
      console.log("ℹ️ 삭제할 이미지 없음");
      return res.json({ message: "삭제할 이미지가 없습니다.", deleted: 0 });
    }

    console.log(`⚠️ ${existingImages.length}개 이미지 삭제 시작 (type: ${imageType})`);

    // S3에서 이미지 삭제
    for (const img of existingImages) {
      const deletePromises = [];

      if (img.s3_key) {
        deletePromises.push(
          s3.deleteObject({ Bucket: S3_BUCKET_NAME, Key: img.s3_key }).promise()
            .then(() => console.log("✅ S3 원본 삭제:", img.s3_key))
            .catch(err => console.error("⚠️ S3 원본 삭제 실패:", err))
        );
      }

      if (img.compressed_s3_key) {
        deletePromises.push(
          s3.deleteObject({ Bucket: S3_BUCKET_NAME, Key: img.compressed_s3_key }).promise()
            .then(() => console.log("✅ S3 압축본 삭제:", img.compressed_s3_key))
            .catch(err => console.error("⚠️ S3 압축본 삭제 실패:", err))
        );
      }

      await Promise.all(deletePromises);

      // DB에서 개별 이미지 삭제
      await db.execute(`DELETE FROM uploaded_images WHERE id = ?`, [img.id]);
    }

    console.log(`🛢️ DB 이미지 ${existingImages.length}개 삭제 완료 (type: ${imageType})`);
    res.json({ message: "이미지가 삭제되었습니다.", deleted: existingImages.length });

  } catch (err) {
    console.error("❌ [deleteImage] 오류:", err.message);
    res.status(500).json({ message: "이미지 삭제 중 오류가 발생했습니다.", error: err.message });
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ 4-2. 이미지 존재 확인 (/checkImage/:userId/:imageType)            │
└───────────────────────────────────────────────────────────────────*/
router.get("/checkImage/:userId/:imageType", async (req, res) => {
  const { userId, imageType } = req.params;

  try {
    const [existingImages] = await db.query(
      `SELECT COUNT(*) as count FROM uploaded_images WHERE user_id = ? AND type = ?`,
      [userId, imageType]
    );

    const exists = existingImages[0].count > 0;
    console.log(`🔍 [checkImage] userId: ${userId}, type: ${imageType}, exists: ${exists}`);

    res.json({ exists });
  } catch (err) {
    console.error("❌ [checkImage] 오류:", err.message);
    res.status(500).json({ error: err.message });
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ 5. 얼굴 정면 검증 (/checkFacePhoto)                               │
└───────────────────────────────────────────────────────────────────*/
router.post("/checkFacePhoto", upload.single("file"), async (req, res) => {
  console.log("📥 [checkFacePhoto] 얼굴 검증 요청 도착");

  const file = req.file;
  if (!file) {
    console.warn("⚠️ 파일 누락");
    return res.status(400).json({ message: "파일이 필요합니다." });
  }

  try {
    const axios = require('axios');
    const base64Image = file.buffer.toString('base64');
    const visionApiKey = process.env.GOOGLE_VISION_API_KEY;

    if (!visionApiKey) {
      console.error("❌ Vision API 키 없음");
      return res.status(500).json({ message: "Vision API 키가 설정되지 않았습니다." });
    }

    console.log("🔍 Vision API 호출 중...");
    const response = await axios.post(
      `https://vision.googleapis.com/v1/images:annotate?key=${visionApiKey}`,
      {
        requests: [{
          image: { content: base64Image },
          features: [
            { type: "FACE_DETECTION", maxResults: 1 },
            { type: "LABEL_DETECTION", maxResults: 10 }
          ]
        }]
      }
    );

    const result = response.data.responses[0];
    const faceAnnotations = result.faceAnnotations;
    const labelAnnotations = result.labelAnnotations;

    console.log("📊 감지된 얼굴 수:", faceAnnotations?.length || 0);
    console.log("🏷️ 라벨:", labelAnnotations?.map(l => l.description).join(', '));

    // 얼굴이 감지되지 않으면 거부
    if (!faceAnnotations || faceAnnotations.length === 0) {
      console.log("❌ 얼굴 감지 실패");
      return res.json({ isValid: false, reason: "얼굴이 감지되지 않았습니다." });
    }

    // 정면 얼굴 확인
    const face = faceAnnotations[0];
    const rollAngle = Math.abs(face.rollAngle || 0);
    const panAngle = Math.abs(face.panAngle || 0);
    const tiltAngle = Math.abs(face.tiltAngle || 0);

    console.log(`📐 얼굴 각도 - roll: ${rollAngle}, pan: ${panAngle}, tilt: ${tiltAngle}`);

    // 각도 기준: 모두 15도 이내여야 정면으로 간주
    if (rollAngle > 15 || panAngle > 15 || tiltAngle > 15) {
      console.log("❌ 정면이 아닌 각도 감지");
      return res.json({
        isValid: false,
        reason: "정면 사진이 아닙니다.",
        angles: { rollAngle, panAngle, tiltAngle }
      });
    }

    console.log("✅ 정면 얼굴 검증 통과");
    res.json({ isValid: true });

  } catch (err) {
    console.error("❌ [checkFacePhoto] 오류:", err.message);
    res.status(500).json({
      message: "얼굴 검증 중 오류가 발생했습니다.",
      error: err.message
    });
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ 5. 이미지 업로드 (/uploadFiles)                                   │
└───────────────────────────────────────────────────────────────────*/
router.post("/uploadFiles", upload.single("file"), async (req, res) => {
  console.log("📥 [uploadFiles] 요청 도착");  // 이 줄이 절대 찍혀야 함
  console.log("➡️ req.body:", req.body);
  console.log("➡️ req.file:", req.file);
  
  const { userId, photoType } = req.body;
  const fileType = (req.body.fileType || "").toLowerCase();    // ← 대소문자 정규화
  const imageType = req.body.imageType || (fileType === "id" ? "main" : "sub");  // ← type: main 또는 sub
  const file = req.file;

  console.log("📥 [uploadFiles] 요청 수신됨");
  console.log("➡️ userId:", userId);
  console.log("➡️ fileType:", fileType);
  console.log("➡️ photoType:", photoType || "없음");
  console.log("➡️ file.originalname:", file?.originalname || "없음");
  console.log("➡️ file.mimetype:", file?.mimetype || "없음");
  console.log("➡️ file.size:", file?.size || "없음");

  if (!userId || !file || !fileType) {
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
    const baseName = `${userId}-${timestamp}-${uuid}`;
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

    // DB 저장 (type 컬럼 포함)
    const result = await conn.execute(
      `INSERT INTO uploaded_images
         (user_id, original_name,
          s3_key,            s3_url,
          compressed_s3_key, compressed_s3_url,
          saved_name,        compressed_path, type)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        userId,
        file.originalname,
        originalKey,
        originalS3.Location,
        compressedKey,
        compressedS3.Location,
        baseName,
        compressedKey,
        imageType,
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
│ 6. 숏폼 업로드 (/uploadShortform)                                   │
└───────────────────────────────────────────────────────────────────*/
  
/*───────────────────────────────────────────────────────────────────┐
│ 5.1. 기존 숏폼 체크 (/checkShortform)                             │
└───────────────────────────────────────────────────────────────────*/
router.get("/checkShortform/:userId", async (req, res) => {
  const { userId } = req.params;

  console.log("🔍 [checkShortform] 요청 수신됨 - userId:", userId);

  try {
    const [rows] = await db.query(
      `SELECT compressed_s3_url, thumbnail_url, duration_sec, upload_date
       FROM uploaded_shortforms
       WHERE user_id = ?
       ORDER BY upload_date DESC
       LIMIT 1`,
      [userId]
    );

    if (rows.length > 0) {
      console.log("✅ 기존 숏폼 찾음:", rows[0].compressed_s3_url);
      res.status(200).send({
        exists: true,
        videoUrl: rows[0].compressed_s3_url,
        thumbnailUrl: rows[0].thumbnail_url,
        duration: rows[0].duration_sec,
        uploadDate: rows[0].upload_date
      });
    } else {
      console.log("❌ 기존 숏폼 없음");
      res.status(200).send({ exists: false });
    }
  } catch (error) {
    console.error("[ERROR] 숏폼 체크 중 오류:", error);
    res.status(500).send({ message: "서버 오류 발생", error: error.message });
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ 5.2. 숏폼 삭제 (/deleteShortform)                                 │
└───────────────────────────────────────────────────────────────────*/
router.delete("/deleteShortform/:userId", async (req, res) => {
  const { userId } = req.params;

  console.log("🗑️ [deleteShortform] 요청 수신됨 - userId:", userId);

  try {
    // 1. DB에서 숏폼 정보 조회
    const [rows] = await db.query(
      `SELECT s3_key, compressed_s3_key, thumbnail_key
       FROM uploaded_shortforms
       WHERE user_id = ?
       ORDER BY upload_date DESC
       LIMIT 1`,
      [userId]
    );

    if (rows.length === 0) {
      console.log("❌ 삭제할 숏폼이 없음");
      return res.status(404).send({ message: "삭제할 숏폼이 없습니다." });
    }

    const { s3_key, compressed_s3_key, thumbnail_key } = rows[0];

    // 2. S3에서 파일 삭제
    const deletePromises = [];

    if (s3_key) {
      deletePromises.push(
        s3.deleteObject({ Bucket: S3_BUCKET_NAME, Key: s3_key }).promise()
          .then(() => console.log("✅ 원본 파일 삭제 완료:", s3_key))
          .catch(err => console.error("⚠️ 원본 파일 삭제 실패:", err))
      );
    }

    if (compressed_s3_key) {
      deletePromises.push(
        s3.deleteObject({ Bucket: S3_BUCKET_NAME, Key: compressed_s3_key }).promise()
          .then(() => console.log("✅ 압축 파일 삭제 완료:", compressed_s3_key))
          .catch(err => console.error("⚠️ 압축 파일 삭제 실패:", err))
      );
    }

    if (thumbnail_key) {
      deletePromises.push(
        s3.deleteObject({ Bucket: S3_BUCKET_NAME, Key: thumbnail_key }).promise()
          .then(() => console.log("✅ 썸네일 파일 삭제 완료:", thumbnail_key))
          .catch(err => console.error("⚠️ 썸네일 파일 삭제 실패:", err))
      );
    }

    await Promise.all(deletePromises);

    // 3. DB에서 레코드 삭제
    await db.execute(
      `DELETE FROM uploaded_shortforms WHERE user_id = ?`,
      [userId]
    );
    console.log("🛢️ DB 레코드 삭제 완료");

    res.status(200).send({ message: "숏폼이 성공적으로 삭제되었습니다." });
  } catch (error) {
    console.error("[ERROR] 숏폼 삭제 중 오류:", error);
    res.status(500).send({ message: "서버 오류 발생", error: error.message });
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

    // ✅ 기존 숏폼 체크 및 삭제
    try {
      const [existing] = await db.query(
        `SELECT s3_key, compressed_s3_key, thumbnail_key
         FROM uploaded_shortforms
         WHERE user_id = ?
         ORDER BY upload_date DESC
         LIMIT 1`,
        [userId]
      );

      if (existing.length > 0) {
        console.log("⚠️ 이미 숏폼이 존재함 - 기존 것 삭제 후 새로 등록");
        const { s3_key, compressed_s3_key, thumbnail_key } = existing[0];

        // S3에서 기존 파일들 삭제
        const deletePromises = [];

        if (s3_key) {
          deletePromises.push(
            s3.deleteObject({ Bucket: S3_BUCKET_NAME, Key: s3_key }).promise()
              .then(() => console.log("✅ 기존 원본 파일 삭제 완료:", s3_key))
              .catch(err => console.error("⚠️ 기존 원본 파일 삭제 실패:", err))
          );
        }

        if (compressed_s3_key) {
          deletePromises.push(
            s3.deleteObject({ Bucket: S3_BUCKET_NAME, Key: compressed_s3_key }).promise()
              .then(() => console.log("✅ 기존 압축 파일 삭제 완료:", compressed_s3_key))
              .catch(err => console.error("⚠️ 기존 압축 파일 삭제 실패:", err))
          );
        }

        if (thumbnail_key) {
          deletePromises.push(
            s3.deleteObject({ Bucket: S3_BUCKET_NAME, Key: thumbnail_key }).promise()
              .then(() => console.log("✅ 기존 썸네일 파일 삭제 완료:", thumbnail_key))
              .catch(err => console.error("⚠️ 기존 썸네일 파일 삭제 실패:", err))
          );
        }

        await Promise.all(deletePromises);

        // DB에서 기존 레코드 삭제
        await db.execute(
          `DELETE FROM uploaded_shortforms WHERE user_id = ?`,
          [userId]
        );
        console.log("🛢️ 기존 DB 레코드 삭제 완료");
      }
    } catch (checkError) {
      console.error("[WARN] 기존 숏폼 체크/삭제 실패:", checkError);
      // 체크 실패해도 업로드는 진행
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
│ GET /getImages/:userId - 이미지 데이터 조회                        │
└───────────────────────────────────────────────────────────────────*/
router.get("/getImages/:userId", async (req, res) => {
  try {
    const { userId } = req.params;
    console.log(`🔍 [getImages] START - userId: ${userId}`);

    if (!userId) {
      return res.status(400).json({ error: "userId 누락" });
    }

    // uploaded_images 테이블에서 조회
    const [images] = await db.query(
      `SELECT type, compressed_s3_url, s3_url, original_name
       FROM uploaded_images
       WHERE user_id = ?
       ORDER BY id`,
      [userId]
    );
    console.log(`🔍 [getImages] DB QUERY RESULT - images count: ${images.length}`, images);

    // uploaded_shortforms 테이블에서 숏폼 조회
    const [shortforms] = await db.query(
      `SELECT compressed_s3_url, s3_url, original_name
       FROM uploaded_shortforms
       WHERE user_id = ?
       ORDER BY id DESC
       LIMIT 1`,
      [userId]
    );

    const data = {
      id: null,
      full: null,
      face: null,
      side: null,
      shortform: null
    };

    // 이미지 타입별로 분류
    images.forEach(img => {
      const url = img.compressed_s3_url || img.s3_url;
      if (img.type === 'id' || img.type === 'main') {
        data.id = url; // 필수 이미지: id 또는 main
      } else if (img.type === 'full') {
        data.full = url;
      } else if (img.type === 'face') {
        data.face = url;
      } else if (img.type === 'side') {
        data.side = url;
      } else if (img.type === 'sub') {
        // sub 타입은 선택 이미지로 처리
        if (!data.full) {
          data.full = url;
        } else if (!data.side) {
          data.side = url;
        }
      }
    });

    // 숏폼
    if (shortforms.length > 0) {
      data.shortform = shortforms[0].compressed_s3_url || shortforms[0].s3_url;
    }

    console.log(`✅ [getImages] userId: ${userId}, images: ${images.length}, shortform: ${shortforms.length > 0}`);
    console.log(`📸 [getImages] images:`, JSON.stringify(images));
    console.log(`📸 [getImages] data:`, JSON.stringify(data));
    res.json({ ok: true, data });

  } catch (err) {
    console.error("❌ [getImages] 오류:", err.message);
    res.status(500).json({ error: err.message });
  }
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
