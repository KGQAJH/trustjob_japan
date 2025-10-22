// corp_career_input3.js
const express = require("express");
const router = express.Router();
const db = require("./db");

// 채용 정보 데이터 저장 엔드포인트
router.post("/saveWorkConditions", async (req, res) => {
    try {
        const {
            corpId,
            selected_work_types,
            selected_locations,
            selected_jobs,
            work_period,
            worker_age,
            work_date,
            work_pay
        } = req.body;

                /* ── 배열 → 쉼표(,) 구분 문자열 ───────────────────────────── */
        const csv = (v) =>
          Array.isArray(v)
            ? v
                .map((x) => String(x).trim())
                .filter((x) => x !== "")
                .join(",") || null
            : v ?? null;

        const workTypesStr = csv(selected_work_types);
        const locationsStr = csv(selected_locations);
        const jobsStr      = csv(selected_jobs);


        // SQL 쿼리 작성
        const sql = `
            INSERT INTO corp_target (
                corp_id,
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

        const [result] = await db.execute(sql, [
            corpId,
            workTypesStr,      // ✅ 변환된 문자열 사용
            locationsStr,      // ✅ 변환된 문자열 사용
            jobsStr,           // ✅ 변환된 문자열 사용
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
