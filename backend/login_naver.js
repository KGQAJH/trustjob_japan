require('dotenv').config(); // ✅ .env 파일 로드
const express = require("express");
const router  = express.Router();
const pool    = require("./db");
const axios   = require("axios"); // ✅ 네이버 API 호출용 (npm install axios 필요)

/**
 * [POST] /register_naver_user
 * 네이버 로그인 완료 후 회원가입 → id‧name‧mobile 저장
 */
router.post("/register_naver_user", async (req, res) => {
    // 프런트가 snsId 또는 naverId 어떤 키로 보내더라도 허용
    const naverId = req.body.naverId || req.body.snsId || "";
    const { name = "", mobile = "", gender, nationality, birthdate, address, detailedAddress, termsAgreed } = req.body;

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

    console.log("[NAVER] register →", req.body);   // 확인용 로그


  if (!naverId) {
    return res.status(400).json({ message: "naverId 누락" });
  }

  const username = `naver_${naverId}`;          // 고정 prefix
  const safeBirthdate = birthdate || '2000-01-01';

  try {
    /* 중복 체크 */
    const [dup] = await pool.query(
      "SELECT id FROM users WHERE naver_uid = ?",
      [naverId]
    );
    if (dup.length > 0) {
      return res.status(400).json({ message: "이미 가입된 사용자입니다." });
    }

    /* INSERT */
    const [result] = await pool.query(
      `INSERT INTO users
         (username, password, name, gender, nationality, birthdate, phone, address, detailed_address, naver_uid,
          service_terms, information_terms, gps_terms, marketing_terms, terms_agree_time)
       VALUES (?, '', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [username, name, gender || null, nationality || null, safeBirthdate, mobile || '', address || '', detailedAddress || '', naverId,
       service_terms, information_terms, gps_terms, marketing_terms, terms_agree_time]
    );

    console.log("✅ 네이버 회원가입 성공, user ID:", result.insertId);
    return res.status(200).json({ message: "네이버 회원가입 성공", id: result.insertId });
  } catch (err) {
    console.error("❌ 네이버 회원가입 DB 오류:", err);
    return res.status(500).json({ message: "서버 오류가 발생했습니다." });
  }
});


/**
 * [POST] /check_naver_account
 * 네이버 로그인 시, users 또는 company 테이블에 이미 가입된 계정인지 확인
 * ✅ users와 company 테이블 모두 체크하여 자동으로 계정 타입 판별
 */
router.post("/check_naver_account", async (req, res) => {
  const naverId = (req.body.naverId || req.body.snsId || "").toString();
  const { accessToken } = req.body;
  console.log("네이버 계정 확인 요청:", { naverId, hasToken: !!accessToken });

  if (!naverId) {
    return res.status(400).json({ isRegistered: false, message: "naverId가 없습니다." });
  }

  // ✅ Access Token이 제공된 경우 네이버 서버에서 검증
  if (accessToken) {
    try {
      console.log("🔐 네이버 토큰 검증 시작...");
      const naverResponse = await axios.get(
        'https://openapi.naver.com/v1/nid/me',
        {
          headers: { Authorization: `Bearer ${accessToken}` },
          timeout: 5000
        }
      );

      if (naverResponse.data.resultcode !== '00') {
        console.error("❌ 네이버 API 오류:", naverResponse.data.message);
        return res.status(401).json({
          isRegistered: false,
          message: "네이버 인증에 실패했습니다.",
        });
      }

      const verifiedNaverId = naverResponse.data.response.id;
      console.log("✅ 네이버 토큰 검증 성공:", verifiedNaverId);

      if (naverId !== verifiedNaverId) {
        console.error("❌ 토큰 검증 실패: ID 불일치", { naverId, verifiedNaverId });
        return res.status(401).json({
          isRegistered: false,
          message: "토큰 검증 실패: 사용자 정보가 일치하지 않습니다.",
        });
      }
    } catch (tokenError) {
      console.error("❌ 네이버 토큰 검증 오류:", tokenError.message);
      return res.status(401).json({
        isRegistered: false,
        message: "네이버 인증에 실패했습니다. 다시 로그인해주세요.",
      });
    }
  } else {
    console.warn("⚠️ Access Token 없음 - 토큰 검증 생략");
  }

  try {
    // ✅ 1) users 테이블에서 개인 회원 조회
    const [userRows] = await pool.query(
      `SELECT id, name FROM users WHERE naver_uid = ?`,
      [naverId]
    );

    // ✅ 2) company 테이블에서 기업 회원 조회
    const [corpRows] = await pool.query(
      `SELECT id, business_name, proof_ok FROM company WHERE naver_uid = ?`,
      [naverId]
    );

    // ✅ 3) 결과에 따른 분기 처리
    const isUserRegistered = userRows.length > 0;
    const isCorpRegistered = corpRows.length > 0;

    if (!isUserRegistered && !isCorpRegistered) {
      console.log("네이버 가입 이력 없음");
      return res.json({ isRegistered: false });
    }

    // ✅ 4) 개인 회원으로 가입된 경우
    if (isUserRegistered) {
      const user = userRows[0];
      const userId = user.id;

      const [eduRows] = await pool.query(
        `SELECT COUNT(*) AS eduCount FROM user_education WHERE user_id = ?`,
        [userId]
      );
      const eduCount = eduRows[0]?.eduCount || 0;

      const [careerRows] = await pool.query(
        `SELECT COUNT(*) AS careerCount FROM user_career WHERE user_id = ?`,
        [userId]
      );
      const careerCount = careerRows[0]?.careerCount || 0;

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

      console.log("네이버 가입 이력 있음(개인), userId:", userId);

      return res.json({
        isRegistered: true,
        accountType: 'user',
        user: {
          userId,
          name: user.name,
          hasEducation: eduCount > 0 || isProfileComplete,
          hasCareer: careerCount > 0 || isProfileComplete,
        },
      });
    }

    // ✅ 5) 기업 회원으로 가입된 경우
    if (isCorpRegistered) {
      const corp = corpRows[0];
      const corpId = corp.id;

      console.log("네이버 가입 이력 있음(기업), corpId:", corpId);

      return res.json({
        isRegistered: true,
        accountType: 'corp',
        corp: {
          corpId: corpId,
          businessName: corp.business_name,
        },
      });
    }

  } catch (err) {
    console.error("❌ DB 쿼리 오류(네이버):", err);
    return res.status(500).json({ isRegistered: false, message: "서버 오류가 발생했습니다." });
  }
});

/**
 * [POST] /oauth/token
 * 네이버 Authorization Code를 Access Token으로 교환 (서버 측 OAuth)
 * ✅ 보안 강화: 클라이언트에 Client Secret 노출 방지
 */
router.post("/oauth/token", async (req, res) => {
  const { code, state } = req.body;

  console.log("네이버 OAuth 토큰 요청:", { code: code?.substring(0, 10) + '...', state });

  if (!code) {
    return res.status(400).json({
      success: false,
      message: "Authorization code가 필요합니다."
    });
  }

  // ✅ .env에서 Client ID/Secret 읽기
  const clientId = process.env.NAVER_CLIENT_ID;
  const clientSecret = process.env.NAVER_CLIENT_SECRET;

  if (!clientId || !clientSecret) {
    console.error("❌ NAVER_CLIENT_ID 또는 NAVER_CLIENT_SECRET이 .env에 설정되지 않았습니다.");
    return res.status(500).json({
      success: false,
      message: "서버 설정 오류가 발생했습니다."
    });
  }

  try {
    // 네이버 Access Token 요청
    const tokenUrl = 'https://nid.naver.com/oauth2.0/token';
    const params = {
      grant_type: 'authorization_code',
      client_id: clientId,
      client_secret: clientSecret,
      code: code,
      state: state || 'STATE_STRING'
    };

    console.log("🔐 네이버 토큰 요청 중...");
    const tokenResponse = await axios.post(tokenUrl, null, {
      params: params,
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' }
    });

    const { access_token, refresh_token, token_type, expires_in } = tokenResponse.data;

    if (!access_token) {
      console.error("❌ 네이버 토큰 응답에 access_token이 없습니다:", tokenResponse.data);
      return res.status(400).json({
        success: false,
        message: "네이버 인증에 실패했습니다."
      });
    }

    console.log("✅ 네이버 Access Token 발급 성공");

    // ✅ Access Token으로 사용자 정보 조회
    const userInfoResponse = await axios.get('https://openapi.naver.com/v1/nid/me', {
      headers: { Authorization: `Bearer ${access_token}` }
    });

    if (userInfoResponse.data.resultcode !== '00') {
      console.error("❌ 네이버 사용자 정보 조회 실패:", userInfoResponse.data);
      return res.status(400).json({
        success: false,
        message: "네이버 사용자 정보 조회에 실패했습니다."
      });
    }

    const naverUser = userInfoResponse.data.response;
    console.log("✅ 네이버 사용자 정보 조회 성공:", naverUser.id);

    // 클라이언트에 반환
    return res.json({
      success: true,
      accessToken: access_token,
      refreshToken: refresh_token,
      expiresIn: expires_in,
      tokenType: token_type,
      user: {
        naverId: naverUser.id,
        email: naverUser.email,
        name: naverUser.name,
        mobile: naverUser.mobile
      }
    });

  } catch (error) {
    console.error("❌ 네이버 OAuth 오류:", error.response?.data || error.message);
    return res.status(500).json({
      success: false,
      message: "네이버 인증 중 오류가 발생했습니다.",
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
});

module.exports = router;
