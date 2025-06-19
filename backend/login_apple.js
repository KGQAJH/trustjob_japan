const express = require("express");
const router = express.Router();
const pool    = require("./db");   // ← db → pool 로 통일

/**
 * [POST] /register_apple_user
 * 애플 로그인 완료 후 회원가입 → 애플 이메일(또는 식별자)을 DB username으로 저장
 */
router.post("/register_apple_user", async (req, res) => {
  const raw = req.body.data || req.body;        // ★ 1. data 래핑 대응
  const { email, name, birthdate, phone,
          gender, nationality,
          address, detailedAddress,
          appleUid } = raw;

  if (!appleUid) {                             // ★ 2. uid 필수 체크
    return res.status(400).json({ message: "userIdentifier(appleUid)가 존재하지 않습니다." });
  }

  const usernameValue = email && email.trim() !== ''
        ? email.trim()
        : appleUid;                            // ★ 3. email 없으면 uid

  const sql = `
    INSERT INTO users
    (username, password, name, gender, nationality, birthdate,
     phone, address, detailed_address, apple_uid, apple_email)
    VALUES
    (?,        '',      ?,    ?,       ?,           ?,        
     ?,    ?,      ?,               ?,         ?)
  `;
  const params = [
    usernameValue,                             // ★ 4. email → usernameValue
    name || '',
    gender !== '' && gender != null ? parseInt(gender, 10) : null,
    nationality !== '' && nationality != null ? parseInt(nationality, 10) : null,
    birthdate || null,
    phone || '',
    address || '',
    detailedAddress || '',
    appleUid,                                  // apple_uid
    email || null                              // apple_email
  ];

  const [result] = await pool.query(sql, params);      // ✅ pool 사용
  console.log("애플 회원가입 성공, new user ID:", result.insertId);
  res.status(201).json({ message: "애플 회원가입 성공", id: result.insertId });
});

/**
 * [POST] /check_apple_account
 * 애플 로그인 시, 이미 가입된 이메일인지 확인 + 학력/경력 존재여부 반환
 */
router.post("/check_apple_account", async (req, res) => {
    const { email, identityToken, userIdentifier } = req.body;
    console.log("애플 계정 확인(개인) 요청:", { email, identityToken, userIdentifier });
  
    // userIdentifier(= appleUid)가 없으면 email로도 식별 불가한 경우 정책에 따라 처리
    if (!userIdentifier) {
      return res.status(400).json({
        isRegistered: false,
        message: "userIdentifier가 없습니다.",
      });
    }
  
    try {
      // 1) userIdentifier로 먼저 조회
      let userQuery = `
        SELECT id, username, name 
        FROM users
        WHERE apple_uid = ?
      `;
      let [rows] = await pool.query(userQuery, [userIdentifier]);
  
      // 2) apple_uid로 못 찾았고, email이 있을 경우 email로도 조회 시도(정책에 따라)
      if (rows.length === 0 && email) {
        userQuery = `
          SELECT id, username, name 
          FROM users
          WHERE username = ?
        `;
        [rows] = await pool.query(userQuery, [email]);
      }
  
      if (rows.length === 0) {
        // 가입 이력 없음
        console.log("애플 가입 이력 없음(개인)");
        return res.json({
          isRegistered: false,
        });
      }
  
      // 가입된 사용자
      const user = rows[0];
      const userId = user.id;
  
      // (예시) 학력, 경력 정보 확인
      let hasEducation = false;
      let hasCareer = false;
  
      // user_education 조회
      const eduQuery = `
        SELECT COUNT(*) as eduCount
        FROM user_education
        WHERE user_id = ?
      `;
      const [eduRows] = await pool.query(eduQuery, [userId]);
      if (eduRows[0].eduCount > 0) {
        hasEducation = true;
      }
  
      // user_career 조회
      const careerQuery = `
        SELECT COUNT(*) as careerCount
        FROM user_career
        WHERE user_id = ?
      `;
      const [careerRows] = await pool.query(careerQuery, [userId]);
      if (careerRows[0].careerCount > 0) {
        hasCareer = true;
      }
  
      console.log("애플 가입 이력 있음(개인), userId:", userId);
  
      return res.json({
        isRegistered: true,
        user: {
          userId: userId,
          username: user.username,
          name: user.name,
          hasEducation,
          hasCareer,
        },
      });
    } catch (err) {
      console.error("DB 쿼리 오류(애플 개인):", err);
      return res.status(500).json({
        isRegistered: false,
        message: "서버 오류가 발생했습니다.",
      });
    }
  });

module.exports = router;
