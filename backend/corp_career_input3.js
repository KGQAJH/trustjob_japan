// routes/corp_career_input3.js
const express = require("express");
const router  = express.Router();
const db      = require("./db");

// 매핑 함수(문자열 → 숫자) 필요 시 여기에…

router.post("/saveWorkConditions", async (req, res) => {
  try {
        const {
            corpId,
            locations        = [],
            gender           = [],
            career           = [],
            nationality      = [],
            jobs             = [],
            work_types       = [],
            age,
            period,
            date,
            pay,
            work_positions,
            work_location,
            work_days,
            work_times,
            work_holidays,
            work_benefits
          } = req.body;

              /* ── 배열 → 쉼표(,) 구분 문자열 ───────────────────────────── */
    const csv = (v) =>
      Array.isArray(v)
        ? v
            .map((x) => String(x).trim())
            .filter((x) => x !== "")
            .join(",") || null
        : v ?? null;

    const locStr    = csv(locations);
    const genderStr = csv(gender);
    const careerStr = csv(career);
    const nationStr = csv(nationality);
    const jobsStr   = csv(jobs);
    const typesStr  = csv(work_types);
    const ageStr    = csv(age);

    if (!corpId) {
      return res.status(400).send({ message: "필수 데이터가 누락되었습니다." });
    }

    const sql = `
    INSERT INTO corp_target (
      corp_id, locations, gender, career, nationality, jobs,
      work_types, age, period, date, pay,
      work_positions, work_location, work_days, work_times, work_holidays, work_benefits
    )
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ON DUPLICATE KEY UPDATE
      locations       = COALESCE(VALUES(locations), locations),
      gender          = COALESCE(VALUES(gender), gender),
      career          = COALESCE(VALUES(career), career),
      nationality     = COALESCE(VALUES(nationality), nationality),
      jobs            = COALESCE(VALUES(jobs), jobs),
      work_types      = COALESCE(VALUES(work_types), work_types),
      age             = COALESCE(VALUES(age), age),
      period          = COALESCE(VALUES(period), period),
      date            = COALESCE(VALUES(date), date),
      pay             = COALESCE(VALUES(pay), pay),
      work_positions  = COALESCE(VALUES(work_positions), work_positions),
      work_location   = COALESCE(VALUES(work_location), work_location),
      work_days       = COALESCE(VALUES(work_days), work_days),
      work_times      = COALESCE(VALUES(work_times), work_times),
      work_holidays   = COALESCE(VALUES(work_holidays), work_holidays),
      work_benefits   = COALESCE(VALUES(work_benefits), work_benefits);
  `;

    const [r] = await db.execute(sql, [
      corpId,
      locStr,
      genderStr,
      careerStr,
      nationStr,
      jobsStr,
      typesStr,
      ageStr,
      period ?? null,
      date ?? null,
      pay ?? null,
      work_positions ?? null,
      work_location ?? null,
      work_days ?? null,
      work_times ?? null,
      work_holidays ?? null,
      work_benefits ?? null
    ]);    return res.status(200).send({ message: "1차 데이터 저장 완료", id: r.insertId || corpId });
  } catch (err) {
    console.error("채용 정보 데이터 저장 중 오류 발생:", err);
    res.status(500).send({ message: "DB에 데이터를 저장하지 못했습니다.", error: err });
  }
});

module.exports = router;
