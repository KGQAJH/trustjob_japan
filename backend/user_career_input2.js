/**********************************************************************
 * user_career_input2.js ― 근무 위치·업종 + 근무조건(형태·기간·날짜·급여) 저장
 * 2025-05-30 통합 수정본
 *********************************************************************/
const express = require("express");
const db      = require("./db");          // mysql2/promise 풀 또는 커넥션
const router  = express.Router();

/*─────────────────────── 유틸 함수 ───────────────────────*/
const arrayToCsvOrNull = (arr) => {
    if (!Array.isArray(arr) || arr.length === 0) return null;
    const filtered = arr
      .map((v) => String(v).trim())
      .filter((v) => v !== "");
    return filtered.length ? filtered.join(",") : null;
  };
  
  const safe = (v) => {
    if (v === undefined || v === null) return null;
    const trimmed = String(v).trim();
    return trimmed ? trimmed : null;
  };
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
      arrayToCsvOrNull(workTypes),
      arrayToCsvOrNull(locations),
      arrayToCsvOrNull(jobs),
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

/*───────────────────────────────────────────────────────────────────┐
│ GET /getJobData/:userId - 직종/위치 데이터 조회                   │
└───────────────────────────────────────────────────────────────────*/
router.get("/getJobData/:userId", async (req, res) => {
  const { userId } = req.params;

  if (!userId) {
    return res.status(400).json({ message: "userId 누락" });
  }

  try {
    const [rows] = await db.query(
      `SELECT work_types, locations, jobs, period, date, pay
       FROM job_preferences
       WHERE user_id = ?
       LIMIT 1`,
      [userId]
    );

    if (rows.length === 0) {
      return res.json({
        ok: true,
        data: null,
        message: "저장된 데이터가 없습니다"
      });
    }

    const row = rows[0];

    // 쉼표로 구분된 문자열을 배열로 변환
    const data = {
      workTypes: row.work_types ? row.work_types.split(',').map(v => v.trim()) : [],
      locations: row.locations ? row.locations.split(',').map(v => v.trim()) : [],
      jobs: row.jobs ? row.jobs.split(',').map(v => v.trim()) : [],
      workingConditions: {
        period: row.period || null,
        date: row.date || null,
        pay: row.pay || null
      }
    };

    console.log(`✅ [getJobData] userId: ${userId}, data:`, data);
    return res.json({ ok: true, data });

  } catch (err) {
    console.error("데이터 조회 오류:", err.sqlMessage || err.message || err);
    return res.status(500).json({ message: "서버 오류 발생", error: err });
  }
});

module.exports = router;
