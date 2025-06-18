const express = require("express");
const router = express.Router();
const pool = require("./db");


/**
 * [POST] /register_google_user
 * 구글 로그인 완료 후 회원가입 → 구글 이메일을 DB username으로 저장
 */
router.post("/register_google_user", async (req, res) => {
  
  // 클라이언트(Flutter)에서 전달받은 데이터
  const {
    email,
    name,
    birthdate,
    phone,
    gender,
    nationality,
    address,
    detailedAddress,
    googleUid
  } = req.body;

  console.log("구글 회원가입 요청 데이터:", req.body);

  try {
    // 이미 가입된 이메일인지 중복 체크
    const [checkRows] = await pool.query(
      "SELECT id FROM users WHERE username = ?", 
      [email]
    );
    if (checkRows.length > 0) {
      return res.status(400).json({
        message: "이미 가입된 이메일입니다.",
      });
    }

    // username을 구글 이메일로 사용
    const insertQuery = `
      INSERT INTO users
      (username, password, name, gender, nationality, birthdate,
      phone, address, detailed_address, google_uid, google_email)
      VALUES
      (?,        '',      ?,    ?,       ?,           ?,        
      ?,    ?,      ?,               ?,         ?)
    `;
    // password는 공백('')으로 저장 (구글 전용 계정이므로 비밀번호 미사용)
    const [result] = await pool.query(insertQuery, [
      email,                         // username
      name  || '',                   // name
      gender !== undefined && gender !== null && gender !== ''
      ? parseInt(gender, 10)
      : null,
      nationality !== undefined && nationality !== null && nationality !== ''
      ? parseInt(nationality, 10)
      : null,
      birthdate || null,             // birthdate (YYYYMMDD 문자열도 DATE 컬럼에 자동 변환됨)
      phone || '',                   // phone
      address || '',                 // address
      detailedAddress || '',         // detailed_address
      googleUid || null,             // google_uid
      email                          // google_email  ← 누락됐던 값 보강
    ]);

    // DB insert 성공
    const newUserId = result.insertId; 
    console.log("구글 회원가입 성공, new user ID:", newUserId);

    return res.status(201).json({
      message: "구글 회원가입 성공",
      id: newUserId, 
    });
  } catch (err) {
    console.error("구글 회원가입 중 DB 오류:", err);
    return res.status(500).json({
      message: "서버 오류가 발생했습니다.",
    });
  }
});

/**
 * [POST] /check_google_account
 * 구글 로그인 시, 이미 가입된 이메일인지 확인 + 학력/경력 존재여부 반환
 */
router.post("/check_google_account", async (req, res) => {
  const { email, idToken, accessToken } = req.body;
  console.log("구글 계정 확인(개인) 요청:", { email, idToken, accessToken });

  if (!email) {
    return res.status(400).json({
      isRegistered: false,
      message: "email이 없습니다.",
    });
  }

  try {
    // username = 이메일 형태로 저장했으므로, 이메일로 조회
    const userQuery = `
      SELECT id, username, name 
      FROM users
      WHERE username = ?
    `;
    const [rows] = await pool.query(userQuery, [email]);

    // 사용자 존재 여부 체크
    if (rows.length === 0) {
      // 가입 이력이 없음
      console.log("구글 가입 이력 없음(개인)");
      return res.json({
        isRegistered: false,
      });
    } else {
      // 가입된 사용자
      const user = rows[0];
      const userId = user.id;

      // (예시) 학력, 경력 정보 확인을 위해서 user_education, user_career 등
      //        별도 테이블이 있다고 가정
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

      console.log("구글 가입 이력 있음(개인), userId:", userId);

      return res.json({
        isRegistered: true,
        user: {
          userId: userId,
          username: user.username,
          name: user.name,
          gender: user.gender,
          nationality: user.nationality,
          hasEducation: hasEducation,
          hasCareer: hasCareer,
        },
      });
    }
  } catch (err) {
    console.error("DB 쿼리 오류(개인):", err);
    return res.status(500).json({
      isRegistered: false,
      message: "서버 오류가 발생했습니다.",
    });
  }
});

module.exports = router;
