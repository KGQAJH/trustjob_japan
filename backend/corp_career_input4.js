/**********************************************************************
 * corp_career_input4.js ― 키워드·자기소개 저장
 * 2025-05-30 수정: 빈 배열 → null, UPDATE 파라미터 순서 고정
 *********************************************************************/
const express = require("express");
const db      = require("./db");      // mysql2/promise 풀
const router  = express.Router();

/* 빈 배열은 null, 배열이면 JSON 문자열 */
const jsonOrNull = (v) => {
  if (Array.isArray(v)) {
    return v.length ? JSON.stringify(v) : null;   // ✅ [] → null
  }
  return v ?? null;                                // null, undefined, "" → null
};

router.post("/saveCorpKeywordData", async (req, res) => {
  try {
    const {
      corpId,
      job_experience,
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
    } = req.body;

    if (!corpId) {
      return res.status(400).json({ message: "corpId 필요" });
    }

    /* 변환 -----------------------------------------------------------*/
    const jobExpStr  = jsonOrNull(job_experience);
    const mbtiStr    = jsonOrNull(mbti);
    const appealStr  = jsonOrNull(appeal_status);
    const smokeStr      = jsonOrNull(smoke);
    const drunkStr      = jsonOrNull(drunk);
    const religionStr   = jsonOrNull(religion);
    const specialtyStr  = jsonOrNull(specialty);
    const heightStr      = jsonOrNull(height);
    const bodyStr   = jsonOrNull(body);
    const faceStr  = jsonOrNull(face);
    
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
          self_intro3,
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
          self_intro3,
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
