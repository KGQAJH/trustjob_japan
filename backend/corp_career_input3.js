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
            work_benefits,
            job_experience   // 지원자 경험 추가
          } = req.body;

              /* ── 배열 → 쉼표(,) 구분 문자열, '>' 제거 ───────────────────────────── */
    const csv = (v) =>
      Array.isArray(v)
        ? v
            .map((x) => String(x).trim().replace(/\s*>\s*/g, ' ').replace(/\s+/g, ' ').trim())
            .filter((x) => x !== "")
            .join(",") || null
        : (v ? String(v).trim().replace(/\s*>\s*/g, ' ').replace(/\s+/g, ' ').trim() : null);

    const locStr    = csv(locations);
    const genderStr = csv(gender);
    const careerStr = csv(career);
    const nationStr = csv(nationality);
    const jobsStr   = csv(jobs);
    const typesStr  = csv(work_types);
    const ageStr    = csv(age);

    // ✅ work_* 필드들도 배열이면 쉼표로 구분된 문자열로 변환
    const workPositionsStr = csv(work_positions);
    const workLocationStr = csv(work_location);
    const workDaysStr = csv(work_days);
    const workTimesStr = csv(work_times);
    const workHolidaysStr = csv(work_holidays);
    const workBenefitsStr = csv(work_benefits);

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
      workPositionsStr,  // ✅ 변환된 문자열 사용
      workLocationStr,   // ✅ 변환된 문자열 사용
      workDaysStr,       // ✅ 변환된 문자열 사용
      workTimesStr,      // ✅ 변환된 문자열 사용
      workHolidaysStr,   // ✅ 변환된 문자열 사용
      workBenefitsStr    // ✅ 변환된 문자열 사용
    ]);

    // job_experience가 있으면 corp_keywords 테이블에 저장
    if (job_experience) {
      const jobExpStr = csv(job_experience);
      if (jobExpStr) {
        const keywordSql = `
          INSERT INTO corp_keywords (corp_id, job_experience)
          VALUES (?, ?)
          ON DUPLICATE KEY UPDATE
            job_experience = VALUES(job_experience)
        `;
        await db.execute(keywordSql, [corpId, jobExpStr]);
        console.log(`✅ job_experience 저장 완료: ${jobExpStr}`);
      }
    }

    return res.status(200).send({ message: "1차 데이터 저장 완료", id: r.insertId || corpId });
  } catch (err) {
    console.error("채용 정보 데이터 저장 중 오류 발생:", err);
    res.status(500).send({ message: "DB에 데이터를 저장하지 못했습니다.", error: err });
  }
});

module.exports = router;
