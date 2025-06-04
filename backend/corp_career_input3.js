// routes/corp_career_input3.js
const express = require("express");
const router  = express.Router();
const db      = require("./db");

// 매핑 함수(문자열 → 숫자) 필요 시 여기에…

router.post("/saveWorkConditions", async (req, res) => {
  try {
    const { corpId, locations, gender, career, nationality, jobs, work_types, age, period, date, pay } = req.body;

    if (!corpId) {
      return res.status(400).send({ message: "필수 데이터가 누락되었습니다." });
    }

    const sql = `
      INSERT INTO corp_target (corp_id, locations, gender, career, nationality, jobs, work_types, age, period, date, pay)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON DUPLICATE KEY UPDATE
        locations   = COALESCE(VALUES(locations), locations),
        gender      = COALESCE(VALUES(gender), gender),
        career      = COALESCE(VALUES(career), career),
        jobs        = COALESCE(VALUES(jobs), jobs),
        work_types  = COALESCE(VALUES(work_types), work_types),
        age         = COALESCE(VALUES(age), age),
        period      = COALESCE(VALUES(period), period),
        date        = COALESCE(VALUES(date), date),
        pay         = COALESCE(VALUES(pay), pay)
    `;

    const [r] = await db.execute(sql, [corpId, locations ?? null, gender ?? null, career ?? null, nationality ?? null, jobs ?? null, work_types ?? null, age ?? null, period ?? null, date ?? null, pay ?? null]);
    return res.status(200).send({ message: "1차 데이터 저장 완료", id: r.insertId || corpId });
  } catch (err) {
    console.error("채용 정보 데이터 저장 중 오류 발생:", err);
    res.status(500).send({ message: "DB에 데이터를 저장하지 못했습니다.", error: err });
  }
});

module.exports = router;
