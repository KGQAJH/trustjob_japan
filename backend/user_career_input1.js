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
        console.log("[/saveEducation] educationList 비어 있음 → 저장 생략");
        return res.json({ message: "학력 없음 → 저장 생략" });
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
│ 6. Multer 전역 에러 핸들러                                        │
└───────────────────────────────────────────────────────────────────*/
router.use((err, req, res, next) => {
  if (err instanceof multer.MulterError) {
    return res.status(400).send({ message: `파일 업로드 에러: ${err.message}` });
  }
  next(err);
});

module.exports = router;
