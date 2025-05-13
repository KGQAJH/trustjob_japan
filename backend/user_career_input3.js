const express = require("express");
const db = require("./db");
const router = express.Router();

router.post("/saveKeywordData", async (req, res) => {
    try {
        const { userId, job_experience, mbti, appeal_status, self_intro, self_intro2, self_intro3, height, body, face } = req.body;

        if (!userId) {
            return res.status(400).send("유저 ID가 필요합니다.");
        }

        // JSON stringify (null 허용)
        const job_experience_str = job_experience ? JSON.stringify(job_experience) : null;
        const mbti_str = mbti ? JSON.stringify(mbti) : null;
        const appeal_status_str = appeal_status ? JSON.stringify(appeal_status) : null;

        // 기존 데이터 확인
        const [existing] = await db.query("SELECT id FROM user_keywords WHERE user_id = ?", [userId]);

        if (existing.length > 0) {
            // 있으면 업데이트
            await db.query(
                `
                UPDATE user_keywords
                SET job_experience = ?, mbti = ?, appeal_status = ?, self_intro = ?, self_intro2 = ?, self_intro3 = ?, height = ?, body = ?, face = ?
                WHERE user_id = ?
                `,
                [job_experience_str, mbti_str, appeal_status_str, self_intro, self_intro2, self_intro3, height, body, face, userId]
            );
        } else {
            // 없으면 추가
            await db.query(
                `
                INSERT INTO user_keywords (user_id, job_experience, mbti, appeal_status, self_intro, self_intro2, self_intro3, height, body, face)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                `,
                [job_experience_str, mbti_str, appeal_status_str, self_intro, self_intro2, self_intro3, height, body, face, userId]
            );
        }

        res.status(200).send({ message: "키워드 데이터가 저장되었습니다." });
    } catch (err) {
        console.error("키워드 데이터 저장 오류:", err);
        res.status(500).send("DB 저장 오류 발생");
    }
});

module.exports = router;
