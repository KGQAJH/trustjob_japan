require('dotenv').config(); // ✅ .env 파일 로드
const express = require("express");
const router = express.Router();
const pool = require("./db");
const axios = require("axios"); // ✅ 카카오 API 호출용 (npm install axios 필요)


/**
 * [POST] /register_kakao_user
 * 카카오 로그인 완료 후 회원가입 → 닉네임 및 카카오 UID 저장
 */
router.post("/register_kakao_user", async (req, res) => {
    const {
        nickname,              // 카카오 닉네임(필수)
        name,
        gender,
        birthyear,
        kakaoId,               // Flutter 쪽에서 보내면 사용
        snsId,                 // (호환) 혹시 다른 키로 올 때 대비
        birthdate,
        phone,
        nationality,
        address,
        detailedAddress,
        termsAgreed            // ✅ 약관 동의 정보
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
    
      /* 필수값 매핑 */
      const kakaoUid      = (kakaoId || snsId || "").toString();
      const kakaoNickname = nickname || "";
      const kakaoName = name || kakaoNickname;
      const kakaoGender = gender === 'female' ? 2 : gender === 'male' ? 1 : null;
      const kakaoBirthyear = birthyear || null;
    
      if (!kakaoUid) {
        return res.status(400).json({ message: "kakaoId 누락" });
      }
    
      /* username 은 고정 prefix 사용 */
      const username = `kakao_${kakaoUid}`;

  console.log("카카오 회원가입 요청 데이터:", req.body);


    const safeBirth = birthdate || "2000-01-01";

  try {
        const [checkRows] = await pool.query(
            "SELECT id FROM users WHERE kakao_uid = ?",
            [kakaoUid]
          );

    if (checkRows.length > 0) {
      return res.status(400).json({ message: "이미 가입된 사용자입니다." });
    }

        const insertQuery = `
          INSERT INTO users
          (username, password, name, gender, nationality, birthdate,
           phone, address, detailed_address, kakao_uid, kakao_nickname,
           service_terms, information_terms, gps_terms, marketing_terms, terms_agree_time)
          VALUES (?, '', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `;

        const [result] = await pool.query(insertQuery, [
      username,                              // username
      name || kakaoNickname || '',           // name
      kakaoGender,                           // gender
      nationality !== undefined && nationality !== '' ? parseInt(nationality, 10) : null, // nationality
      safeBirth,                             // birthdate
      phone || '',                           // phone
      address || '',                         // address
      detailedAddress || '',                 // detailed_address
      kakaoUid,                              // kakao_uid
      kakaoNickname,                         // kakao_nickname
      service_terms,                         // service_terms
      information_terms,                     // information_terms
      gps_terms,                             // gps_terms
      marketing_terms,                       // marketing_terms
      terms_agree_time                       // terms_agree_time
    ]);

        console.log("✅ 카카오 회원가입 성공, user ID:", result.insertId);
    
        /* 200 OK 로 반환해야 Flutter 쪽이 '성공' 으로 분기 */
        return res.status(200).json({          // ← 201 ➜ 200
          message: "카카오 회원가입 성공",
          id: result.insertId,
        });
  } catch (err) {
    console.error("❌ 카카오 회원가입 중 DB 오류:", err);
    return res.status(500).json({
      message: "서버 오류가 발생했습니다.",
    });
  }
});


/**
 * [POST] /check_kakao_account
 * 카카오 로그인 시 가입 여부 확인 및 학력/경력 존재 여부 반환
 * ✅ 토큰 검증 추가 (보안 강화)
 */
router.post("/check_kakao_account", async (req, res) => {
      // kakaoId 우선 ➜ 하위 호환으로 snsId 도 허용
     const kakaoUid = (
       req.body.kakaoId ||     // ✅ Flutter 에서 보내는 키
       req.body.snsId ||       // 하위 호환
       ""
     ).toString();

     const { name, accessToken } = req.body;
   console.log("카카오 로그인 정보:", {
     kakaoUid,
     name,
     hasToken: !!accessToken
   });

  if (!kakaoUid) {
    return res.status(400).json({
      isRegistered: false,
      message: "카카오 UID(snsId)가 없습니다.",
    });
  }

  // ✅ Access Token이 제공된 경우 카카오 서버에서 검증
  if (accessToken) {
    try {
      console.log("🔐 카카오 토큰 검증 시작...");
      const kakaoResponse = await axios.get(
        'https://kapi.kakao.com/v2/user/me',
        {
          headers: { Authorization: `Bearer ${accessToken}` },
          timeout: 5000 // 5초 타임아웃
        }
      );

      const verifiedKakaoId = kakaoResponse.data.id.toString();
      console.log("✅ 카카오 토큰 검증 성공:", verifiedKakaoId);

      // ✅ 클라이언트가 보낸 kakaoId와 검증된 ID가 일치하는지 확인
      if (kakaoUid !== verifiedKakaoId) {
        console.error("❌ 토큰 검증 실패: ID 불일치", { kakaoUid, verifiedKakaoId });
        return res.status(401).json({
          isRegistered: false,
          message: "토큰 검증 실패: 사용자 정보가 일치하지 않습니다.",
        });
      }
    } catch (tokenError) {
      console.error("❌ 카카오 토큰 검증 오류:", tokenError.message);
      // 토큰 검증 실패 시 401 반환
      return res.status(401).json({
        isRegistered: false,
        message: "카카오 인증에 실패했습니다. 다시 로그인해주세요.",
      });
    }
  } else {
    console.warn("⚠️ Access Token 없음 - 토큰 검증 생략 (보안 취약)");
  }

  try {
    // ✅ 1) users 테이블에서 개인 회원 조회
    const [userRows] = await pool.query(
      `SELECT id, name FROM users WHERE kakao_uid = ?`,
      [kakaoUid]
    );

    // ✅ 2) company 테이블에서 기업 회원 조회
    const [corpRows] = await pool.query(
      `SELECT id, business_name, proof_ok FROM company WHERE kakao_uid = ?`,
      [kakaoUid]
    );

    // ✅ 3) 결과에 따른 분기 처리
    const isUserRegistered = userRows.length > 0;
    const isCorpRegistered = corpRows.length > 0;

    if (!isUserRegistered && !isCorpRegistered) {
      console.log("카카오 가입 이력 없음");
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

      console.log("카카오 가입 이력 있음(개인), userId:", userId);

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

      console.log("카카오 가입 이력 있음(기업), corpId:", corpId);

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
    console.error("❌ DB 쿼리 오류:", err);
    console.error("❌ 에러 스택:", err.stack);
    console.error("❌ 에러 코드:", err.code);
    console.error("❌ SQL 상태:", err.sqlState);
    console.error("❌ SQL 메시지:", err.sqlMessage);
    return res.status(500).json({
      isRegistered: false,
      message: "서버 오류가 발생했습니다.",
      errorDetails: process.env.NODE_ENV === 'development' ? {
        message: err.message,
        code: err.code
      } : undefined
    });
  }
});

/**
 * [POST] /oauth/token
 * 카카오 Authorization Code를 Access Token으로 교환 (서버 측 OAuth)
 * ✅ 보안 강화: 클라이언트에 REST API Key 노출 방지
 */
router.post("/oauth/token", async (req, res) => {
  const { code, redirectUri } = req.body;

  console.log("카카오 OAuth 토큰 요청:", { code: code?.substring(0, 10) + '...', redirectUri });

  if (!code) {
    return res.status(400).json({
      success: false,
      message: "Authorization code가 필요합니다."
    });
  }

  // ✅ .env에서 REST API Key 읽기
  const restApiKey = process.env.KAKAO_REST_API_KEY;

  if (!restApiKey) {
    console.error("❌ KAKAO_REST_API_KEY가 .env에 설정되지 않았습니다.");
    return res.status(500).json({
      success: false,
      message: "서버 설정 오류가 발생했습니다."
    });
  }

  try {
    // 카카오 Access Token 요청
    const tokenUrl = 'https://kauth.kakao.com/oauth/token';
    const params = new URLSearchParams({
      grant_type: 'authorization_code',
      client_id: restApiKey,
      code: code,
      redirect_uri: redirectUri || 'http://localhost'
    });

    console.log("🔐 카카오 토큰 요청 중...");
    const tokenResponse = await axios.post(tokenUrl, params, {
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' }
    });

    const { access_token, refresh_token, token_type, expires_in, refresh_token_expires_in } = tokenResponse.data;

    if (!access_token) {
      console.error("❌ 카카오 토큰 응답에 access_token이 없습니다:", tokenResponse.data);
      return res.status(400).json({
        success: false,
        message: "카카오 인증에 실패했습니다."
      });
    }

    console.log("✅ 카카오 Access Token 발급 성공");

    // ✅ Access Token으로 사용자 정보 조회
    const userInfoResponse = await axios.get('https://kapi.kakao.com/v2/user/me', {
      headers: { Authorization: `Bearer ${access_token}` }
    });

    const kakaoUser = userInfoResponse.data;
    console.log("✅ 카카오 사용자 정보 조회 성공:", kakaoUser.id);

    // 클라이언트에 반환
    return res.json({
      success: true,
      accessToken: access_token,
      refreshToken: refresh_token,
      expiresIn: expires_in,
      refreshTokenExpiresIn: refresh_token_expires_in,
      tokenType: token_type,
      user: {
        kakaoId: kakaoUser.id.toString(),
        email: kakaoUser.kakao_account?.email,
        nickname: kakaoUser.properties?.nickname,
        profileImage: kakaoUser.properties?.profile_image
      }
    });

  } catch (error) {
    console.error("❌ 카카오 OAuth 오류:", error.response?.data || error.message);
    return res.status(500).json({
      success: false,
      message: "카카오 인증 중 오류가 발생했습니다.",
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
});

module.exports = router;
