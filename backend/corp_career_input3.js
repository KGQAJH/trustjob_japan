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
            worker_age,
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
            !work_pay ||
            worker_age === undefined
        ) {
            return res.status(400).send({ message: "필수 데이터가 누락되었습니다." });
        }

        // 전달받은 성별, 경력, 국적 값이 문자열일 경우 지정된 숫자로 변환
        let genderValue;
        if (typeof gender_no_pref === "string") {
            if (gender_no_pref === "남자") genderValue = 0;
            else if (gender_no_pref === "여자") genderValue = 1;
            else genderValue = 2; // 상관없음 혹은 그 외
        } else {
            genderValue = gender_no_pref;
        }

        let careerValue;
        if (typeof career_no_pref === "string") {
            if (career_no_pref === "신입") careerValue = 0;
            else if (career_no_pref === "경력") careerValue = 1;
            else careerValue = 2; // 상관없음 혹은 그 외
        } else {
            careerValue = career_no_pref;
        }

        let nationalityValue;
        if (typeof nationality_no_pref === "string") {
            if (nationality_no_pref === "국내") nationalityValue = 0;
            else if (nationality_no_pref === "국외") nationalityValue = 1;
            else nationalityValue = 2; // 상관없음 혹은 그 외
        } else {
            nationalityValue = nationality_no_pref;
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
                worker_age,
                work_date,
                work_pay
            )
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `;

        // JSON 배열을 문자열로 변환하여 저장 (MySQL의 JSON 타입을 사용할 경우 적절히 수정)
        const workTypesString = JSON.stringify(selected_work_types);
        const locationsString = JSON.stringify(selected_locations);
        const jobsString = JSON.stringify(selected_jobs);

        const [result] = await db.execute(sql, [
            corpId,
            genderValue,
            careerValue,
            nationalityValue,
            workTypesString,
            locationsString,
            jobsString,
            work_period,
            worker_age,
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
