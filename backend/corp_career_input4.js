const express = require("express");
const router = express.Router();
const db = require("./db");

router.post("/saveCorpKeywordData", async (req, res) => {
    const { corpId, jobExperience, mbti, appealStatus, selfIntro } = req.body;

    try {
        const query = `
            INSERT INTO corp_keywords (corp_id, job_experience, mbti, appeal_status, self_intro)
            VALUES (?, ?, ?, ?, ?)
        `;
        const [result] = await db.query(query, [
            corpId,
            JSON.stringify(jobExperience),
            JSON.stringify(mbti),
            JSON.stringify(appealStatus),
            selfIntro,
        ]);

        res.status(200).send({ message: "키워드 데이터 저장 완료", id: result.insertId });
    } catch (error) {
        console.error("데이터 저장 오류:", error);
        res.status(500).send({ message: "서버 오류 발생", error });
    }
});

module.exports = router;
