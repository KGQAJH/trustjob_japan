// corp_career_input3.js
const express = require("express");
const router = express.Router();
const db = require("./db");

// 채용 정보 데이터 저장 엔드포인트
router.post("/saveWorkConditions", async (req, res) => {
    try {
        const {
            corpId,
            gender_no_pref,
            career_no_pref,
            nationality_no_pref,
            selected_work_types,
            selected_locations,
            selected_jobs,
            work_period,
            work_date,
            work_pay
        } = req.body;

        // 필수 데이터 검증
        if (
            !corpId ||
            gender_no_pref === undefined ||
            career_no_pref === undefined ||
            nationality_no_pref === undefined ||
            !selected_work_types ||
            !selected_locations ||
            !selected_jobs ||
            !work_period ||
            !work_date ||
            !work_pay
        ) {
            return res.status(400).send({ message: "필수 데이터가 누락되었습니다." });
        }

        // SQL 쿼리 작성
        const sql = `
            INSERT INTO corp_target (
                corp_id,
                gender_no_pref,
                career_no_pref,
                nationality_no_pref,
                selected_work_types,
                selected_locations,
                selected_jobs,
                work_period,
                work_date,
                work_pay
            )
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `;

        // JSON 배열을 문자열로 변환하여 저장 (MySQL의 JSON 타입을 사용할 경우 적절히 수정)
        const workTypesString = JSON.stringify(selected_work_types);
        const locationsString = JSON.stringify(selected_locations);
        const jobsString = JSON.stringify(selected_jobs);

        const [result] = await db.execute(sql, [
            corpId,
            gender_no_pref,
            career_no_pref,
            nationality_no_pref,
            workTypesString,
            locationsString,
            jobsString,
            work_period,
            work_date,
            work_pay
        ]);

        res.status(200).send({
            message: "채용 정보 데이터가 저장되었습니다.",
            id: result.insertId
        });
    } catch (err) {
        console.error("채용 정보 데이터 저장 중 오류 발생:", err);
        res.status(500).send({ message: "DB에 데이터를 저장하지 못했습니다.", error: err });
    }
});

module.exports = router;
