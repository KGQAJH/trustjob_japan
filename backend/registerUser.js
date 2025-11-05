// routes/registerUser.js
const express = require("express");
const router = express.Router();
const db = require("./db");
const bcrypt = require("bcrypt");



// ✅ [1] 사용자 등록
router.post("/user", async (req, res) => {
  const data = req.body;
  console.log("[DEBUG] 회원가입 요청 데이터:", data);

  if (!data || !data.username || !data.password) {
    return res.status(400).json({ success: false, message: "필수 데이터 누락" });
  }

  try {
    // ✅ 1. 중복 phone 확인 (탈퇴한 사용자는 제외)
    const [phoneRows] = await db.query(
      "SELECT id FROM users WHERE phone = ? AND deleted_at IS NULL",
      [data.phone]
    );
    if (phoneRows.length > 0) {
      return res.status(409).json({
        success: false,
        usernameDuplicate: false,
        phoneDuplicate: true,
        message: "이미 사용 중인 휴대폰 번호입니다.",
      });
    }

    // ✅ 1.5. 비밀번호 해시화
    const hashedPassword = await bcrypt.hash(data.password, 10);
    console.log("[DEBUG] 비밀번호 해시화 완료");

    // ✅ 2. 사용자 등록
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
      hashedPassword, // ✅ 해시화된 비밀번호 저장
      data.address,
      data.detailed_address,
      data.created_at,
    ];

    const [result] = await db.query(query, values);
    console.log("[DEBUG] 사용자 등록 성공, insertId:", result.insertId);
    return res.status(201).json({ success: true, message: "사용자 등록 완료", id: result.insertId });

  } catch (err) {
    console.error("[ERROR] 사용자 등록 실패:", err);
    return res.status(500).json({ success: false, message: "DB 오류로 등록 실패" });
  }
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

// ✅ [3] 전화번호 중복 체크 (GET /register/user/check-phone?phone=01012345678)
router.get("/check-phone", async (req, res) => {
  const { phone } = req.query;

  console.log("[LOG] 전화번호 중복 체크 요청:", phone);

  if (!phone) {
    return res.status(400).json({ success: false, message: "전화번호가 필요합니다" });
  }

  const query = "SELECT COUNT(*) AS count FROM users WHERE phone = ? AND deleted_at IS NULL";

  try {
    const [results] = await db.query(query, [phone]);

    console.log("[LOG] DB 응답 결과:", results);
    const isDuplicate = results[0].count > 0;
    console.log("[LOG] 전화번호 중복 여부:", isDuplicate);

    res.json({ success: true, duplicate: isDuplicate });
  } catch (err) {
    console.error("[ERROR] 전화번호 중복 체크 실패:", err);
    res.status(500).json({ success: false, message: "DB 오류" });
  }
});





module.exports = router;
