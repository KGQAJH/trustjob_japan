const express = require("express");
const db = require("./db");
const router = express.Router();

router.post('/saveJobData', async (req, res) => {
    const { userId, workTypes, locations, jobs, workingConditions } = req.body;

    if (!userId) {
        return res.status(400).send({ message: "유저 ID가 필요합니다." });
    }

    try {
        const period = workingConditions['period'] || null;
        const date = workingConditions['date'] ? workingConditions['date'].replace(/(\d{2})-(\d{2})-(\d{2})/, '20$1-$2-$3') : null;
        const pay = parseInt(workingConditions['pay']) || 0;  // 숫자로 변환

        const query = `
        INSERT INTO job_preferences (user_id, work_types, locations, jobs, period, date, pay)
        VALUES (?, ?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
        work_types = VALUES(work_types),
        locations = VALUES(locations),
        jobs = VALUES(jobs),
        period = COALESCE(VALUES(period), period),
        date = COALESCE(VALUES(date), date),
        pay = COALESCE(VALUES(pay), pay)
        `;

        await db.query(query, [
            userId,
            JSON.stringify(workTypes),
            JSON.stringify(locations),
            JSON.stringify(jobs),
            period,
            date,
            pay,
        ]);

        res.status(200).send({ message: "데이터 저장 완료" });
    } catch (error) {
        console.error("데이터 저장 오류:", error.sqlMessage || error.message || error);
        res.status(500).send({ message: "서버 오류 발생", error });
    }
});

module.exports = router;
