/**********************************************************************
 * user_career_input2.js ― 근무 위치·업종 + 근무조건(형태·기간·날짜·급여) 저장
 * 2025-05-30 통합 수정본
 *********************************************************************/
const express = require("express");
const db      = require("./db");          // mysql2/promise 풀 또는 커넥션
const router  = express.Router();

/*─────────────────────── 유틸 함수 ───────────────────────*/
const cleanArray = (arr) => {
  // []   → null
  // [''] → null
  // ['a','b'] → '["a","b"]'
  if (!Array.isArray(arr) || arr.length === 0) return null;
  const filtered = arr.filter((v) => String(v).trim() !== "");
  return filtered.length ? JSON.stringify(filtered) : null;
};

const safe = (v) => (v && String(v).trim() !== "" ? v : null);

/*─────────────────────── 라우트 ─────────────────────────*/
router.post("/saveJobData", async (req, res) => {
  const {
    userId,
    workTypes,          // [String] | undefined
    locations,          // [String] | undefined
    jobs,               // [String] | undefined
    workingConditions = {},   // { period?, date?, pay? }
  } = req.body;

  if (!userId) {
    return res.status(400).json({ message: "userId 누락" });
  }

  /* 값 정제 --------------------------------------------------------*/
  const period = safe(workingConditions.period);
  const date   = safe(workingConditions.date);   // yyyy-mm-dd 형태 권장
  const pay    = safe(workingConditions.pay);    // 숫자·문자열 모두 허용

  /* INSERT … ON DUPLICATE KEY UPDATE ------------------------------*/
  const sql = `
    INSERT INTO job_preferences
      (user_id, work_types, locations, jobs, period, date, pay)
    VALUES (?, ?, ?, ?, ?, ?, ?)
    ON DUPLICATE KEY UPDATE
      work_types = COALESCE(VALUES(work_types), work_types),
      locations  = COALESCE(VALUES(locations),  locations),
      jobs       = COALESCE(VALUES(jobs),       jobs),
      period     = COALESCE(VALUES(period),     period),
      date       = COALESCE(VALUES(date),       date),
      pay        = COALESCE(VALUES(pay),        pay)
  `;

  try {
    await db.query(sql, [
      userId,
      cleanArray(workTypes),
      cleanArray(locations),
      cleanArray(jobs),
      period,
      date,
      pay,
    ]);

    return res.json({ ok: true, message: "데이터 저장 완료" });
  } catch (err) {
    console.error("데이터 저장 오류:", err.sqlMessage || err.message || err);
    return res.status(500).json({ message: "서버 오류 발생", error: err });
  }
});

module.exports = router;
