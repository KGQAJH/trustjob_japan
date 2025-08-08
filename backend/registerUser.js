// routes/registerUser.js
const express = require("express");
const router = express.Router();
const db = require("./db");

// ✅ [1] 사용자 등록
router.post("/user", (req, res) => {
  const data = req.body;

  console.log("[DEBUG] 회원가입 요청 데이터:", data); // ✅ 이 줄 추가


  if (!data || !data.username || !data.password) {
    return res.status(400).json({ success: false, message: "필수 데이터 누락" });
  }

  const query = `
    INSERT INTO users (
      service_terms,
      information_terms,
      gps_terms,
      marketing_terms,
      terms_agree_time,
      name,
      birthdate,
      gender,
      nationality,
      news_agency,
      phone,
      certified_date,
      username,
      password,
      address,
      detailed_address,
      created_at
    )
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  `;

  const values = [
    data.service_terms ? 1 : 0,
    data.information_terms ? 1 : 0,
    data.gps_terms ? 1 : 0,
    data.marketing_terms ? 1 : 0,
    data.terms_agree_time,
    data.name,
    data.birthdate,
    data.gender,
    data.nationality,
    data.news_agency,
    data.phone,
    data.certified_date,
    data.username,
    data.password,
    data.address,
    data.detailed_address,
    data.created_at,
  ];

  db.query(query, values, (err, result) => {
    if (err) {
      console.error("[ERROR] 사용자 등록 실패:", err);
      return res.status(500).json({ success: false, message: "DB 오류로 등록 실패" });
    }
    res.status(201).json({ success: true, message: "사용자 등록 완료", id: result.insertId });
  });
});


// ✅ [2] 중복 아이디 체크 (GET /register/user/check-username?username=xxx)
router.get("/check-username", async (req, res) => {
  const { username } = req.query;

  console.log("[LOG] 중복 아이디 체크 요청:", username);

  const query = "SELECT COUNT(*) AS count FROM users WHERE username = ?";

  try {
    const [results] = await db.query(query, [username]);

    console.log("[LOG] DB 응답 결과:", results);
    const isDuplicate = results[0].count > 0;
    console.log("[LOG] 중복 여부 결과:", isDuplicate);

    res.json({ success: true, duplicate: isDuplicate });
  } catch (err) {
    console.error("[ERROR] 중복 아이디 체크 실패:", err);
    res.status(500).json({ success: false, message: "DB 오류" });
  }
});





module.exports = router;
