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
│ 3. 학력 저장 (/saveEducation)                                     │
└───────────────────────────────────────────────────────────────────*/
router.post("/saveEducation", async (req, res) => {
    console.log("📚 [/saveEducation] ========== 학력 저장 요청 시작 ==========");
    console.log("📚 [/saveEducation] BODY =", JSON.stringify(req.body, null, 2));

    const conn = await db.getConnection();
    await conn.beginTransaction();
  
    try {
      const { userId, educationList } = req.body;
  
      // ★ 1) userId 검증을 가장 먼저
      if (!userId || String(userId).trim() === "") {
        throw new Error("userId 누락");
      }
  
      // ★ 2) educationList 타입/길이 검증
      if (!Array.isArray(educationList) || educationList.length === 0) {
        console.log("[/saveEducation] educationList 비어 있음 → 저장 생략");
        return res.json({ message: "학력 없음 → 저장 생략" });
      }
  
      console.log("[/saveEducation] userId =", userId,
                  "| educationList.length =", educationList.length);

      // 기존 학력 데이터 삭제
      await conn.execute(
        `DELETE FROM user_education WHERE user_id = ?`,
        [userId]
      );
      console.log(`[/saveEducation] 기존 데이터 삭제 완료`);

      // 새로운 학력 데이터 삽입
      for (const [idx, edu] of educationList.entries()) {
        const { level, state, schoolName, duration } = edu;
        console.log(`[saveEducation] (${idx})`, edu);
        if (!level || !state || !schoolName || !duration) {
          throw new Error("학력 필수 필드 누락");
        }
        await conn.execute(
          `INSERT INTO user_education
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
│ 3.2. 학력 단계별 저장 (/saveEducationStep) - UPSERT 방식          │
└───────────────────────────────────────────────────────────────────*/
router.post("/saveEducationStep", async (req, res) => {
  console.log("📚 [/saveEducationStep] ========== 학력 단계별 저장 요청 ==========");
  console.log("📚 [/saveEducationStep] BODY =", JSON.stringify(req.body, null, 2));

  try {
    const { userId, level, state, schoolName, duration } = req.body;

    // userId 검증
    if (!userId || String(userId).trim() === "") {
      return res.status(400).json({ error: "userId 누락" });
    }

    // 기존 데이터 확인
    const [existing] = await db.query(
      "SELECT id FROM user_education WHERE user_id = ?",
      [userId]
    );

    if (existing.length > 0) {
      // UPDATE - 기존 데이터가 있으면 업데이트 (NULL이 아닌 값만)
      const updates = [];
      const values = [];

      if (level !== undefined && level !== null) {
        updates.push("level = ?");
        values.push(level);
      }
      if (state !== undefined && state !== null) {
        updates.push("state = ?");
        values.push(state);
      }
      if (schoolName !== undefined && schoolName !== null) {
        updates.push("school_name = ?");
        values.push(schoolName);
      }
      if (duration !== undefined && duration !== null) {
        updates.push("duration = ?");
        values.push(duration);
      }

      if (updates.length > 0) {
        values.push(userId);
        await db.execute(
          `UPDATE user_education SET ${updates.join(", ")} WHERE user_id = ?`,
          values
        );
        console.log(`[/saveEducationStep] ✅ UPDATE 완료 - userId: ${userId}`);
      }
    } else {
      // INSERT - 새 데이터 삽입
      await db.execute(
        `INSERT INTO user_education (user_id, level, state, school_name, duration)
         VALUES (?, ?, ?, ?, ?)`,
        [userId, level || null, state || null, schoolName || null, duration || null]
      );
      console.log(`[/saveEducationStep] ✅ INSERT 완료 - userId: ${userId}`);
    }

    res.json({ message: "학력 단계별 저장 완료", userId });
  } catch (e) {
    console.error("[/saveEducationStep] ❌ 오류:", e.message);
    res.status(500).json({ error: e.message });
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ 3.5. 경력 데이터 확인 (/check_career/:userId)                     │
└───────────────────────────────────────────────────────────────────*/
router.get("/check_career/:userId", async (req, res) => {
  try {
    const { userId } = req.params;

    if (!userId) {
      return res.status(400).json({ error: "userId 누락" });
    }

    const [rows] = await db.query(
      "SELECT COUNT(*) as count FROM user_career WHERE user_id = ?",
      [userId]
    );

    const hasCareer = rows[0].count > 0;
    console.log(`✅ [check_career] userId: ${userId}, hasCareer: ${hasCareer}, count: ${rows[0].count}`);

    res.json({ hasCareer });
  } catch (e) {
    console.error("[check_career] ❌ 오류:", e.message);
    res.status(500).json({ error: e.message });
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ GET /getEducation/:userId - 학력 데이터 조회                       │
└───────────────────────────────────────────────────────────────────*/
router.get("/getEducation/:userId", async (req, res) => {
  try {
    const { userId } = req.params;

    if (!userId) {
      return res.status(400).json({ error: "userId 누락" });
    }

    const [rows] = await db.query(
      "SELECT level, state, school_name, duration FROM user_education WHERE user_id = ? ORDER BY id",
      [userId]
    );

    if (rows.length === 0) {
      return res.json({
        ok: true,
        data: [],
        message: "저장된 학력 정보가 없습니다"
      });
    }

    const educationList = rows.map(row => ({
      level: row.level,
      state: row.state,
      schoolName: row.school_name,
      duration: row.duration
    }));

    console.log(`✅ [getEducation] userId: ${userId}, count: ${rows.length}`);
    res.json({ ok: true, data: educationList });
  } catch (e) {
    console.error("[getEducation] ❌ 오류:", e.message);
    res.status(500).json({ error: e.message });
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ GET /getCareer/:userId - 경력 데이터 조회                          │
└───────────────────────────────────────────────────────────────────*/
router.get("/getCareer/:userId", async (req, res) => {
  try {
    const { userId } = req.params;

    if (!userId) {
      return res.status(400).json({ error: "userId 누락" });
    }

    const [rows] = await db.query(
      "SELECT company, task, duration FROM user_career WHERE user_id = ? ORDER BY id",
      [userId]
    );

    if (rows.length === 0) {
      return res.json({
        ok: true,
        data: [],
        message: "저장된 경력 정보가 없습니다"
      });
    }

    const careerList = rows.map(row => ({
      company: row.company,
      task: row.task,
      duration: row.duration
    }));

    console.log(`✅ [getCareer] userId: ${userId}, count: ${rows.length}`);
    res.json({ ok: true, data: careerList });
  } catch (e) {
    console.error("[getCareer] ❌ 오류:", e.message);
    res.status(500).json({ error: e.message });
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
    if (!Array.isArray(careerList)) {
      throw new Error("careerList는 배열이어야 합니다.");
    }
    
    // 기존 경력 삭제 (빈 배열이어도 삭제 실행)
    await conn.execute("DELETE FROM user_career WHERE user_id = ?", [userId]);
    
    if (careerList.length === 0) {
      console.log("[/career] careerList 비어 있음 → 모든 경력 삭제 완료");
      await conn.commit();
      return res.json({ message: "경력 삭제 완료", count: 0 });
    }
    
    if (careerList.length > 3)
      throw new Error("경력은 최대 3개까지 입력할 수 있습니다.");

    // 경력 재삽입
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
│ 6. 파일 삭제 API (/deleteFile/:userId/:fileType)                │
└───────────────────────────────────────────────────────────────────*/
router.delete("/deleteFile/:userId/:fileType", async (req, res) => {
  const { userId, fileType } = req.params; // fileType: 'certificate', 'portfolio', 'education'
  console.log(`🗑️ [deleteFile] 요청 - userId: ${userId}, fileType: ${fileType}`);

  try {
    // DB에서 파일 정보 조회
    const [rows] = await db.query(
      "SELECT original_s3_url, compressed_s3_url FROM user_files WHERE user_id = ? AND file_type = ?",
      [userId, fileType]
    );

    if (rows.length === 0) {
      return res.json({ message: "삭제할 파일이 없습니다." });
    }

    // S3에서 파일 삭제 (원본 + 압축본)
    for (const row of rows) {
      if (row.original_s3_url) {
        const s3Key = row.original_s3_url.replace(`https://${S3_BUCKET_NAME}.s3.${AWS_REGION}.amazonaws.com/`, '');
        console.log(`🗑️ S3 원본 삭제: ${s3Key}`);

        await s3.deleteObject({
          Bucket: S3_BUCKET_NAME,
          Key: s3Key,
        }).promise();
      }
      if (row.compressed_s3_url) {
        const s3Key = row.compressed_s3_url.replace(`https://${S3_BUCKET_NAME}.s3.${AWS_REGION}.amazonaws.com/`, '');
        console.log(`🗑️ S3 압축본 삭제: ${s3Key}`);

        await s3.deleteObject({
          Bucket: S3_BUCKET_NAME,
          Key: s3Key,
        }).promise();
      }
    }

    // DB에서 파일 삭제
    await db.query(
      "DELETE FROM user_files WHERE user_id = ? AND file_type = ?",
      [userId, fileType]
    );

    console.log(`✅ [deleteFile] 삭제 완료 - userId: ${userId}, fileType: ${fileType}`);
    res.json({ message: "파일이 삭제되었습니다." });
  } catch (error) {
    console.error(`❌ [deleteFile] 오류:`, error);
    res.status(500).json({ error: error.message });
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ 7. 파일 존재 확인 API (/checkFile/:userId/:fileType)            │
└───────────────────────────────────────────────────────────────────*/
router.get("/checkFile/:userId/:fileType", async (req, res) => {
  const { userId, fileType } = req.params;

  try {
    const [rows] = await db.query(
      "SELECT COUNT(*) as count FROM user_files WHERE user_id = ? AND file_type = ?",
      [userId, fileType]
    );

    const exists = rows[0].count > 0;
    console.log(`🔍 [checkFile] userId: ${userId}, fileType: ${fileType}, exists: ${exists}`);

    res.json({ exists });
  } catch (error) {
    console.error(`❌ [checkFile] 오류:`, error);
    res.status(500).json({ error: error.message });
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ 8. 파일 목록 조회 API (/getFiles/:userId/:fileType)             │
└───────────────────────────────────────────────────────────────────*/
router.get("/getFiles/:userId/:fileType", async (req, res) => {
  const { userId, fileType } = req.params;

  try {
    const [rows] = await db.query(
      "SELECT id, original_name, original_s3_url, compressed_s3_url, upload_date FROM user_files WHERE user_id = ? AND file_type = ? ORDER BY upload_date DESC",
      [userId, fileType]
    );

    console.log(`📋 [getFiles] userId: ${userId}, fileType: ${fileType}, count: ${rows.length}`);

    // Flutter에서 사용할 수 있도록 file_url 필드 추가 (compressed 우선, 없으면 original)
    const files = rows.map(row => ({
      id: row.id,
      file_url: row.compressed_s3_url || row.original_s3_url,
      original_name: row.original_name,
      upload_date: row.upload_date
    }));

    res.json({ files });
  } catch (error) {
    console.error(`❌ [getFiles] 오류:`, error);
    res.status(500).json({ error: error.message });
  }
});

/*───────────────────────────────────────────────────────────────────┐
│ 8. Multer 전역 에러 핸들러                                        │
└───────────────────────────────────────────────────────────────────*/
router.use((err, req, res, next) => {
  if (err instanceof multer.MulterError) {
    return res.status(400).send({ message: `파일 업로드 에러: ${err.message}` });
  }
  next(err);
});

module.exports = router;
