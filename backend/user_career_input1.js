const express = require("express");
const db = require("./db"); // 데이터베이스 연결 모듈
const router = express.Router();

// 학력 데이터 저장 엔드포인트
router.post("/saveEducation", (req, res) => {
    console.log("요청 데이터:", req.body); // 요청 데이터를 로그로 출력
  
    const { userId, level, state, schoolName, duration } = req.body;
  
    if (!userId || !level || !state || !schoolName || !duration) {
      console.error("필수 데이터가 누락되었습니다.");
      return res.status(400).send("필수 데이터가 누락되었습니다.");
    }
  
    const sql = `
      INSERT INTO user_education (user_id, level, state, school_name, duration)
      VALUES (?, ?, ?, ?, ?)
    `;
    db.query(sql, [userId, level, state, schoolName, duration], (err, result) => {
      if (err) {
        console.error("DB 저장 중 오류 발생:", err);
        return res.status(500).send("DB에 데이터를 저장하지 못했습니다.");
      }
      console.log("DB 저장 성공:", result);
      res.send({ message: "학력 데이터가 저장되었습니다.", id: result.insertId });
    });
  });
  

module.exports = router;
