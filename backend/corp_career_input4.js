/**********************************************************************
 * corp_career_input4.js ― 키워드·자기소개 저장
 * 2025-05-30 수정: 빈 배열 → null, UPDATE 파라미터 순서 고정
 *********************************************************************/
const express = require("express");
const db      = require("./db");      // mysql2/promise 풀
const router  = express.Router();

/* 빈 배열 → null, 배열/문자열 → 쉼표(,) 구분 텍스트 */
const csvOrNull = (v) => {
    if (Array.isArray(v)) {
      return v.length
        ? v
            .map((x) => String(x).trim().replace(/>/g, ' '))  // '>' → 공백으로 치환
            .filter((x) => x !== "")
            .join(",")
        : null;                 // [] → null
    }
    if (v === undefined || v === null) return null;
    const t = String(v).trim().replace(/>/g, ' ');  // '>' → 공백으로 치환
    return t ? t : null;        // 공백 문자열 → null
  };

router.post("/saveCorpKeywordData", async (req, res) => {
  try {
    const {
      corpId,
      mbti,
      appeal_status,
      self_intro,
      self_intro2,
      self_intro3,
      height,
      body,
      face,
      smoke,
      drunk,
      religion,
      specialty,
      job_experience, // 지원자 경험 (새로 추가)
    } = req.body;

    if (!corpId) {
      return res.status(400).json({ message: "corpId 필요" });
    }

    /* 변환 -----------------------------------------------------------*/
    const jobExpStr  = csvOrNull(job_experience); // 지원자 경험
    const mbtiStr    = csvOrNull(mbti);
    const appealStr  = csvOrNull(appeal_status);
    const selfIntro3Str = csvOrNull(self_intro3);  // self_intro3도 csvOrNull 처리
    const smokeStr      = csvOrNull(smoke);
    const drunkStr      = csvOrNull(drunk);
    const religionStr   = csvOrNull(religion);
    const specialtyStr  = csvOrNull(specialty);
    const heightStr      = csvOrNull(height);
    const bodyStr   = csvOrNull(body);
    const faceStr  = csvOrNull(face);
    
    /* row 존재 여부 --------------------------------------------------*/
    const [[row]] = await db.query(
      "SELECT id FROM corp_keywords WHERE corp_id = ? LIMIT 1",
      [corpId],
    );

    if (row) {
      /* ---------- UPDATE (컬럼 순서와 1:1) ---------- */
      await db.query(
          `UPDATE corp_keywords SET
              job_experience = COALESCE(?, job_experience),
              mbti           = COALESCE(?, mbti),
              appeal_status  = COALESCE(?, appeal_status),
              self_intro     = COALESCE(?, self_intro),
              self_intro2    = COALESCE(?, self_intro2),
              self_intro3    = COALESCE(?, self_intro3),
              height         = COALESCE(?, height),
              body           = COALESCE(?, body),
              face           = COALESCE(?, face),
              smoke           = COALESCE(?, smoke),
              drunk           = COALESCE(?, drunk),
              religion        = COALESCE(?, religion),
              specialty       = COALESCE(?, specialty)
           WHERE corp_id = ?`,
        [
          jobExpStr,
          mbtiStr,
          appealStr,
          self_intro,
          self_intro2,
          selfIntro3Str,  // csvOrNull 처리된 값 사용
          heightStr,
          bodyStr,
          faceStr,
          smokeStr,
          drunkStr,
          religionStr,
          specialtyStr,
          corpId,            // ← 마지막
        ],
      );
    } else {
      /* ---------- INSERT ---------- */
      await db.query(
        `INSERT INTO corp_keywords
           (corp_id, job_experience, mbti, appeal_status,
            self_intro, self_intro2, self_intro3, height, body, face, smoke, drunk, religion, specialty)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          corpId,
          jobExpStr,
          mbtiStr,
          appealStr,
          self_intro,
          self_intro2,
          selfIntro3Str,  // csvOrNull 처리된 값 사용
          heightStr,
          bodyStr,
          faceStr,
          smokeStr,
          drunkStr,
          religionStr,
          specialtyStr,
        ],
      );
    }

    return res.json({ ok: true, message: "저장 완료" });
  } catch (err) {
    console.error("키워드 저장 오류:", err);
    return res.status(500).json({ message: "DB 오류", error: err });
  }
});

module.exports = router;
