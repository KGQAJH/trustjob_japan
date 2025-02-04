const express = require("express");
const db = require("./db"); // DB 연결 파일 가져오기

const router = express.Router();

// 유저의 career_score 조회 API
router.get("/", async (req, res) => {
    const { userId } = req.query;
    if (!userId) return res.status(400).send({ message: "userId 필요" });

    try {
        const [result] = await db.query(
            "SELECT COALESCE(career_score, 0) AS career_score, COALESCE(portfolio_score, 0) AS portfolio_score FROM users WHERE id = ?", 
            [userId]
        );
        
        if (result.length === 0) {
            return res.status(404).send({ message: "유저를 찾을 수 없음" });
        }
        
        // 최종 점수 계산 (career_score + portfolio_score)
        let totalScore = result[0].career_score + result[0].portfolio_score;
        
        res.status(200).send({ career_score: totalScore });
    } catch (error) {
        console.error("DB 오류:", error);
        res.status(500).send({ message: "서버 오류", error });
    }
});

module.exports = router;
