const express = require("express");
const db = require("./db");
const router = express.Router();

// 기업 회원 데이터 임시 저장 API
router.post("/", (req, res) => {
  const {
    username,
    password,
    businessName,
    businessNumber,
    companyphonenumber,
    address,
    detailedAddress,
    representativeName,
    proofFile,          // 사업자등록증 파일 경로
    serviceTerms,
    informationTerms,
    gpsTerms,
    marketingTerms,
    termsAgreeTime
  } = req.body;

  const query = `
    INSERT INTO company_temp (
      username,
      password,
      business_name,
      business_number,
      companyphonenumber,
      address,
      detailed_address,
      representative_name,
      proof_file,
      service_terms,
      information_terms,
      gps_terms,
      marketing_terms,
      terms_agree_time
    )
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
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
    proofFile,
    serviceTerms ? 1 : 0,
    informationTerms ? 1 : 0,
    gpsTerms ? 1 : 0,
    marketingTerms ? 1 : 0,
    termsAgreeTime
  ];

  db.query(query, values, (err, result) => {
    if (err) {
      console.error("기업 회원 임시 저장 실패:", err);
      return res.status(500).json({ success: false, error: "기업 회원 임시 저장 실패" });
    }
    res.status(201).json({
      success: true,
      message: "기업 회원 임시 저장 성공",
      id: result.insertId
    });
  });
});

module.exports = router;
