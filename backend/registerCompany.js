const express = require("express");
const db = require("./db");
const router = express.Router();

// 기업 회원 데이터 저장 API
router.post("/register-company", (req, res) => {
  const {
    username,
    password,
    businessName,
    businessNumber,
    companyphonenumber,
    address,
    detailedAddress,
    representativeName,
  } = req.body;

  const query = `
    INSERT INTO company (username, password, business_name, business_number, companyphonenumber, address, detailed_address, representative_name)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
  `;
  const values = [
    username,
    password,
    businessName,
    businessNumber,
    companyphonenumber,
    address,
    detailedAddress,
    representativeName,
  ];

  db.query(query, values, (err, result) => {
    if (err) {
      console.error("기업 회원 저장 실패:", err);
      return res.status(500).json({ success: false, error: "기업 회원 저장 실패" });
    }
    res.status(201).json({ success: true, message: "기업 회원 저장 성공", id: result.insertId });
  });
});

module.exports = router;
