const express = require("express");
const router = express.Router();
const mysql = require("mysql2/promise");

// MySQL 연결 풀 생성 (실제 DB 정보로 수정)
const pool = mysql.createPool({
  host: "trustjob-database.cluster-cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com",
  user: "strike123",
  password: "Ssibal0708!",
  database: "trustjob_db",
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
});

/**
 * [POST] /register_apple_user
 * 애플 로그인 완료 후 회원가입 → 애플 이메일(또는 식별자)을 DB username으로 저장
 */
router.post("/register_apple_user", async (req, res) => {
    const {
      email,
      name,
      birthdate,
      address,
      detailedAddress,
      appleUid, // 클라이언트에서 userIdentifier를 appleUid라는 필드로 전송한다고 가정
    } = req.body;
  
    console.log("애플 회원가입 요청 데이터:", req.body);
  
    // userIdentifier(appleUid) 없으면 에러 반환(정책에 따라)
    if (!appleUid) {
      return res.status(400).json({
        message: "userIdentifier(appleUid)가 존재하지 않습니다.",
      });
    }
  
    try {
      // 1) 이미 userIdentifier로 가입된 사용자가 있는지 확인
      const checkByUidQuery = `SELECT id FROM users WHERE apple_uid = ?`;
      const [rowsByUid] = await pool.query(checkByUidQuery, [appleUid]);
  
      if (rowsByUid.length > 0) {
        return res.status(400).json({
          message: "이미 가입된 userIdentifier입니다.",
        });
      }
  
      // (선택) email이 있으면 중복 체크(원래 username = email 로 사용했다면)
      if (email) {
        const checkByEmailQuery = `SELECT id FROM users WHERE username = ?`;
        const [rowsByEmail] = await pool.query(checkByEmailQuery, [email]);
        if (rowsByEmail.length > 0) {
          return res.status(400).json({
            message: "이미 가입된 이메일입니다.",
          });
        }
      }
  
      // 2) users 테이블에 insert
      // username을 email로 할지 appleUid로 할지 정책에 따라 결정
      // 여기서는 email이 없으면 appleUid를 username으로 사용
      const usernameValue = email && email.trim() !== "" ? email.trim() : appleUid;
  
      const insertQuery = `
        INSERT INTO users 
        (username, password, name, birthdate, address, detailed_address, apple_uid, apple_email) 
        VALUES 
        (?, '', ?, ?, ?, ?, ?, ?)
      `;
      const [result] = await pool.query(insertQuery, [
        usernameValue,  // username
        name || "",
        birthdate || "",
        address || "",
        detailedAddress || "",
        appleUid,
        email || null,  // apple_email
      ]);
  
      // DB insert 성공
      const newUserId = result.insertId;
      console.log("애플 회원가입 성공, new user ID:", newUserId);
  
      return res.status(201).json({
        message: "애플 회원가입 성공",
        id: newUserId,
      });
    } catch (err) {
      console.error("애플 회원가입 중 DB 오류:", err);
      return res.status(500).json({
        message: "서버 오류가 발생했습니다.",
      });
    }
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
