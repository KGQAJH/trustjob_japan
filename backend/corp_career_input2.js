const express = require("express");
const router = express.Router();
const db = require("./db");


// 업체 데이터 저장 엔드포인트
router.post("/saveCorpIntro", async (req, res) => {
    try {
        const { corpId, corp_introduce, corp_different} = req.body;

        if (!corpId || !corp_introduce || !corp_different) {
            return res.status(400).send("필수 데이터가 누락되었습니다.");
        }

        const sql = `
            INSERT INTO corp_intro (corp_id, corp_introduce, corp_different)
            VALUES (?, ?, ?)
            ON DUPLICATE KEY UPDATE
                corp_introduce = VALUES(corp_introduce),
                corp_different = VALUES(corp_different)
        `;
        const [result] = await db.execute(sql, [corpId, corp_introduce, corp_different]);

        res.status(200).send({ message: "회사 소개 데이터가 저장되었습니다.", id: result.insertId });
    } catch (err) {
        console.error("학력 데이터 저장 중 오류 발생:", err);
        res.status(500).send("DB에 데이터를 저장하지 못했습니다.");
    }
});

module.exports = router;
