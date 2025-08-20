const express = require("express");
const db = require("./db");
const router = express.Router();

// 기업 회원 데이터 임시 저장 API
router.post("/", async (req, res) => {
  const {
    username,
    password,
    businessName,
    businessNumber,
    companyphonenumber,
    address,
    detailedAddress,
    representativeName,
    proofFile,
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

  try {
    const [result] = await db.query(query, values);
    res.status(201).json({
      success: true,
      message: "기업 회원 임시 저장 성공",
      id: result.insertId
    });
  } catch (err) {
    console.error("기업 회원 임시 저장 실패:", err);
    res.status(500).json({ success: false, error: "기업 회원 임시 저장 실패" });
  }
});



// 기업 아이디 중복 체크 API
router.get("/check-username", async (req, res) => {
  const { username } = req.query;
  console.log("[LOG] 기업 회원 중복 아이디 체크 요청:", username);

  if (!username) {
    return res.status(400).json({
      success: false,
      message: "username 파라미터가 필요합니다."
    });
  }

  try {
    const [companyResults] = await db.query(
      "SELECT COUNT(*) AS count FROM company WHERE username = ?",
      [username]
    );

    const [tempResults] = await db.query(
      "SELECT COUNT(*) AS count FROM company_temp WHERE username = ?",
      [username]
    );

    const isDuplicate = (companyResults[0].count + tempResults[0].count) > 0;

    res.json({ success: true, duplicate: isDuplicate });
  } catch (err) {
    console.error("[ERROR] 기업 아이디 중복 체크 실패:", err);
    res.status(500).json({ success: false, message: "DB 오류" });
  }
});




module.exports = router;
