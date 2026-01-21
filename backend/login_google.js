require('dotenv').config(); // ✅ .env 파일 로드
const express = require("express");
const router = express.Router();
const pool = require("./db");
const axios = require("axios"); // ✅ 구글 API 호출용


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
    googleUid,
    termsAgreed  // ✅ 약관 동의 정보
  } = req.body;

  // ✅ 약관 동의 정보 파싱 (배열 또는 객체 형태 모두 지원)
  let service_terms = 0, information_terms = 0, gps_terms = 0, marketing_terms = 0;
  let terms_agree_time = new Date().toISOString();

  if (Array.isArray(termsAgreed)) {
    // 배열 형태: [서비스이용약관, 개인정보처리방침, GPS약관, 마케팅동의]
    service_terms = termsAgreed[0]?.checked ? 1 : 0;
    information_terms = termsAgreed[1]?.checked ? 1 : 0;
    gps_terms = termsAgreed[2]?.checked ? 1 : 0;
    marketing_terms = termsAgreed[3]?.checked ? 1 : 0;
    terms_agree_time = termsAgreed[0]?.agreedAt || new Date().toISOString();
  } else if (termsAgreed) {
    // 객체 형태
    service_terms = termsAgreed.service_terms ? 1 : 0;
    information_terms = termsAgreed.information_terms ? 1 : 0;
    gps_terms = termsAgreed.gps_terms ? 1 : 0;
    marketing_terms = termsAgreed.marketing_terms ? 1 : 0;
    terms_agree_time = termsAgreed.terms_agree_time || new Date().toISOString();
  }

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
      phone, address, detailed_address, google_uid, google_email,
      service_terms, information_terms, gps_terms, marketing_terms, terms_agree_time)
      VALUES
      (?, '', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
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
      birthdate || '2000-01-01',     // birthdate (YYYYMMDD 문자열도 DATE 컬럼에 자동 변환됨)
      phone || '',                   // phone
      address || '',                 // address
      detailedAddress || '',         // detailed_address
      googleUid || null,             // google_uid
      email,                         // google_email
      service_terms,                 // service_terms
      information_terms,             // information_terms
      gps_terms,                     // gps_terms
      marketing_terms,               // marketing_terms
      terms_agree_time               // terms_agree_time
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
 * 구글 로그인 시, users 또는 company 테이블에 이미 가입된 계정인지 확인
 * ✅ users와 company 테이블 모두 체크하여 자동으로 계정 타입 판별
 */
router.post("/check_google_account", async (req, res) => {
  const { email, idToken, accessToken } = req.body;
  console.log("구글 계정 확인 요청:", { email });

  if (!email) {
    return res.status(400).json({
      isRegistered: false,
      message: "email이 없습니다.",
    });
  }

  try {
    // ✅ 1) users 테이블에서 개인 회원 조회
    const [userRows] = await pool.query(
      `SELECT id, name FROM users WHERE username = ? OR google_email = ?`,
      [email, email]
    );

    // ✅ 2) company 테이블에서 기업 회원 조회
    const [corpRows] = await pool.query(
      `SELECT id, business_name, proof_ok FROM company WHERE username = ? OR google_email = ?`,
      [email, email]
    );

    // ✅ 3) 결과에 따른 분기 처리
    const isUserRegistered = userRows.length > 0;
    const isCorpRegistered = corpRows.length > 0;

    if (!isUserRegistered && !isCorpRegistered) {
      // 가입 이력 없음
      console.log("구글 가입 이력 없음");
      return res.json({
        isRegistered: false,
      });
    }

    // ✅ 4) 개인 회원으로 가입된 경우
    if (isUserRegistered) {
      const user = userRows[0];
      const userId = user.id;

      // 학력, 경력 정보 확인
      const [eduRows] = await pool.query(
        `SELECT COUNT(*) as eduCount FROM user_education WHERE user_id = ?`,
        [userId]
      );
      const hasEducation = eduRows[0].eduCount > 0;

      const [careerRows] = await pool.query(
        `SELECT COUNT(*) as careerCount FROM user_career WHERE user_id = ?`,
        [userId]
      );
      const hasCareer = careerRows[0].careerCount > 0;

      // 프로필 완료 여부 확인
      const [jobPrefRows] = await pool.query(
        `SELECT id FROM job_preferences
         WHERE user_id = ?
           AND jobs IS NOT NULL AND jobs != '' AND jobs != '[]'
           AND locations IS NOT NULL AND locations != '' AND locations != '[]'`,
        [userId]
      );
      const [keywordsRows] = await pool.query(
        `SELECT id FROM user_keywords
         WHERE user_id = ?
           AND job_experience IS NOT NULL AND job_experience != ''
           AND mbti IS NOT NULL AND mbti != ''
           AND appeal_status IS NOT NULL AND appeal_status != ''`,
        [userId]
      );
      const isProfileComplete = jobPrefRows.length > 0 && keywordsRows.length > 0;

      console.log("구글 가입 이력 있음(개인), userId:", userId);

      return res.json({
        isRegistered: true,
        accountType: 'user',  // ✅ 계정 타입 추가
        user: {
          userId: userId,
          name: user.name,
          hasEducation: hasEducation || isProfileComplete,
          hasCareer: hasCareer || isProfileComplete,
        },
      });
    }

    // ✅ 5) 기업 회원으로 가입된 경우
    if (isCorpRegistered) {
      const corp = corpRows[0];
      const corpId = corp.id;

      console.log("구글 가입 이력 있음(기업), corpId:", corpId);

      return res.json({
        isRegistered: true,
        accountType: 'corp',  // ✅ 계정 타입 추가
        corp: {
          corpId: corpId,
          businessName: corp.business_name,
        },
      });
    }

  } catch (err) {
    console.error("DB 쿼리 오류(구글):", err);
    return res.status(500).json({
      isRegistered: false,
      message: "서버 오류가 발생했습니다.",
    });
  }
});

/**
 * [POST] /oauth/verify_token
 * 구글 ID Token 검증 (서버 측 검증)
 * ✅ 보안 강화: ID Token이 유효한지 구글 서버에서 확인
 */
router.post("/oauth/verify_token", async (req, res) => {
  const { idToken } = req.body;

  console.log("구글 ID Token 검증 요청");

  if (!idToken) {
    return res.status(400).json({
      success: false,
      message: "ID Token이 필요합니다."
    });
  }

  // ✅ .env에서 Client ID 읽기
  const clientId = process.env.GOOGLE_CLIENT_ID;

  if (!clientId) {
    console.error("❌ GOOGLE_CLIENT_ID가 .env에 설정되지 않았습니다.");
    return res.status(500).json({
      success: false,
      message: "서버 설정 오류가 발생했습니다."
    });
  }

  try {
    console.log("🔐 구글 ID Token 검증 중...");

    // 구글 TokenInfo API로 검증
    const verifyUrl = `https://oauth2.googleapis.com/tokeninfo?id_token=${idToken}`;
    const verifyResponse = await axios.get(verifyUrl);

    const tokenInfo = verifyResponse.data;

    // Client ID 일치 확인
    if (tokenInfo.aud !== clientId && tokenInfo.azp !== clientId) {
      console.error("❌ Client ID 불일치:", { aud: tokenInfo.aud, azp: tokenInfo.azp, expected: clientId });
      return res.status(401).json({
        success: false,
        message: "유효하지 않은 토큰입니다."
      });
    }

    // 토큰 만료 확인
    const now = Math.floor(Date.now() / 1000);
    if (tokenInfo.exp < now) {
      console.error("❌ 토큰 만료됨");
      return res.status(401).json({
        success: false,
        message: "만료된 토큰입니다."
      });
    }

    console.log("✅ 구글 ID Token 검증 성공:", tokenInfo.sub);

    // 클라이언트에 반환
    return res.json({
      success: true,
      user: {
        googleUid: tokenInfo.sub,
        email: tokenInfo.email,
        emailVerified: tokenInfo.email_verified === 'true',
        name: tokenInfo.name,
        picture: tokenInfo.picture
      }
    });

  } catch (error) {
    console.error("❌ 구글 토큰 검증 오류:", error.response?.data || error.message);
    return res.status(401).json({
      success: false,
      message: "구글 인증에 실패했습니다.",
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
});

module.exports = router;
