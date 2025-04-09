const express = require("express");
const router = express.Router();
const db = require("./db"); // 데이터베이스 연결 모듈

// 회원 데이터 저장 API
router.post("/", (req, res) => {
    const { isPersonal, data } = req.body;
  
    if (!data) {
      return res.status(400).json({ success: false, message: "데이터가 없습니다." });
    }
  
    if (isPersonal) {
      // 개인 회원 데이터 저장
      const query = `
        INSERT INTO users (username, password, name, gender, nationality, birthdate, phone, address, detailed_address)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      `;
      const values = [
        data.username,
        data.password,
        data.name,
        data.gender,
        data.nationality,
        data.birthdate,
        data.phone,
        data.address,
        data.detailedAddress,
      ];
  
      db.query(query, values, (err, result) => {
        if (err) {
          console.error("개인 회원 저장 실패:", err);
          return res.status(500).json({ success: false, message: "개인 회원 저장 실패" });
        }
        res.status(201).json({ success: true, message: "개인 회원 저장 성공", id: result.insertId });
      });
    } else {
      // 기업 회원 데이터 저장
      const query = `
        INSERT INTO company (username, password, business_name, business_number, companyphonenumber, address, detailed_address, representative_name)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
      `;
      const values = [
        data.username,
        data.password,
        data.businessName,
        data.businessNumber,
        data.companyphonenumber,
        data.address,
        data.detailedAddress,
        data.representativeName,
      ];
  
      db.query(query, values, (err, result) => {
        if (err) {
          console.error("기업 회원 저장 실패:", err);
          return res.status(500).json({ success: false, message: "기업 회원 저장 실패" });
        }
        res.status(201).json({ success: true, message: "기업 회원 저장 성공", id: result.insertId });
      });
    }
  });
  

module.exports = router;
