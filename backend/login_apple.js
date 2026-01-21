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
          appleUid, termsAgreed } = raw;        // ✅ 약관 동의 정보 추가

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

  if (!appleUid) {                             // ★ 2. uid 필수 체크
    return res.status(400).json({ message: "userIdentifier(appleUid)가 존재하지 않습니다." });
  }

  const usernameValue = email && email.trim() !== ''
        ? email.trim()
        : appleUid;                            // ★ 3. email 없으면 uid

  const sql = `
    INSERT INTO users
    (username, password, name, gender, nationality, birthdate,
     phone, address, detailed_address, apple_uid, apple_email,
     service_terms, information_terms, gps_terms, marketing_terms, terms_agree_time)
    VALUES
    (?, '', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  `;
  const params = [
    usernameValue,                             // ★ 4. email → usernameValue
    name || '',
    gender !== '' && gender != null ? parseInt(gender, 10) : null,
    nationality !== '' && nationality != null ? parseInt(nationality, 10) : null,
    birthdate || '2000-01-01',
    phone || '',
    address || '',
    detailedAddress || '',
    appleUid,                                  // apple_uid
    email || null,                             // apple_email
    service_terms,                             // service_terms
    information_terms,                         // information_terms
    gps_terms,                                 // gps_terms
    marketing_terms,                           // marketing_terms
    terms_agree_time                           // terms_agree_time
  ];

  const [result] = await pool.query(sql, params);      // ✅ pool 사용
  console.log("애플 회원가입 성공, new user ID:", result.insertId);
  res.status(201).json({ message: "애플 회원가입 성공", id: result.insertId });
});

/**
 * [POST] /check_apple_account
 * 애플 로그인 시, users 또는 company 테이블에 이미 가입된 계정인지 확인
 * ✅ users와 company 테이블 모두 체크하여 자동으로 계정 타입 판별
 */
router.post("/check_apple_account", async (req, res) => {
    const { email, identityToken, userIdentifier } = req.body;
    console.log("애플 계정 확인 요청:", { email, userIdentifier });

    if (!userIdentifier) {
      return res.status(400).json({
        isRegistered: false,
        message: "userIdentifier가 없습니다.",
      });
    }

    try {
      // ✅ 1) users 테이블에서 개인 회원 조회
      let [userRows] = await pool.query(
        `SELECT id, name FROM users WHERE apple_uid = ?`,
        [userIdentifier]
      );

      // apple_uid로 못 찾았고, email이 있을 경우 email로도 조회
      if (userRows.length === 0 && email) {
        [userRows] = await pool.query(
          `SELECT id, name FROM users WHERE username = ?`,
          [email]
        );
      }

      // ✅ 2) company 테이블에서 기업 회원 조회
      let [corpRows] = await pool.query(
        `SELECT id, business_name, proof_ok FROM company WHERE apple_uid = ?`,
        [userIdentifier]
      );

      // apple_uid로 못 찾았고, email이 있을 경우 email로도 조회
      if (corpRows.length === 0 && email) {
        [corpRows] = await pool.query(
          `SELECT id, business_name, proof_ok FROM company WHERE username = ?`,
          [email]
        );
      }

      // ✅ 3) 결과에 따른 분기 처리
      const isUserRegistered = userRows.length > 0;
      const isCorpRegistered = corpRows.length > 0;

      if (!isUserRegistered && !isCorpRegistered) {
        // 가입 이력 없음
        console.log("애플 가입 이력 없음");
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

        console.log("애플 가입 이력 있음(개인), userId:", userId);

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

        console.log("애플 가입 이력 있음(기업), corpId:", corpId);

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
      console.error("DB 쿼리 오류(애플):", err);
      return res.status(500).json({
        isRegistered: false,
        message: "서버 오류가 발생했습니다.",
      });
    }
  });

module.exports = router;
