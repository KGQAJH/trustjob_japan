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
    const { name = "", mobile = "", gender, nationality, birthdate, address, detailedAddress } = req.body;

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
         (username, password, name, gender, nationality, birthdate, phone, address, detailed_address, naver_uid)
       VALUES (?, '', ?, ?, ?, ?, ?, ?, ?, ?)`,
      [username, name, gender || null, nationality || null, safeBirthdate, mobile || '', address || '', detailedAddress || '', naverId]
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
 * 네이버 로그인 시 가입 여부 확인
 * ✅ 토큰 검증 추가 (보안 강화)
 */
router.post("/check_naver_account", async (req, res) => {
  const naverId = (req.body.naverId || req.body.snsId || "").toString();
  const { accessToken } = req.body;
  console.log("네이버 UID 확인 요청:", { naverId, hasToken: !!accessToken });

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
          timeout: 5000 // 5초 타임아웃
        }
      );

      // 네이버 API 응답 확인
      if (naverResponse.data.resultcode !== '00') {
        console.error("❌ 네이버 API 오류:", naverResponse.data.message);
        return res.status(401).json({
          isRegistered: false,
          message: "네이버 인증에 실패했습니다.",
        });
      }

      const verifiedNaverId = naverResponse.data.response.id;
      console.log("✅ 네이버 토큰 검증 성공:", verifiedNaverId);

      // ✅ 클라이언트가 보낸 naverId와 검증된 ID가 일치하는지 확인
      if (naverId !== verifiedNaverId) {
        console.error("❌ 토큰 검증 실패: ID 불일치", { naverId, verifiedNaverId });
        return res.status(401).json({
          isRegistered: false,
          message: "토큰 검증 실패: 사용자 정보가 일치하지 않습니다.",
        });
      }
    } catch (tokenError) {
      console.error("❌ 네이버 토큰 검증 오류:", tokenError.message);
      // 토큰 검증 실패 시 401 반환
      return res.status(401).json({
        isRegistered: false,
        message: "네이버 인증에 실패했습니다. 다시 로그인해주세요.",
      });
    }
  } else {
    console.warn("⚠️ Access Token 없음 - 토큰 검증 생략 (보안 취약)");
  }

  try {
    const [rows] = await pool.query(
      `SELECT id, name FROM users WHERE naver_uid = ?`,
      [naverId]
    );

    if (rows.length === 0) {
      return res.json({ isRegistered: false });
    }

    const user = rows[0];
    const userId = user.id;

    // 학력, 경력 확인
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

        return res.json({
            isRegistered: true,
            user: {
              userId,
              name: user.name,
              hasEducation: eduCount  > 0,
              hasCareer: careerCount > 0,
            },
          });
  } catch (err) {
    console.error("❌ DB 쿼리 오류:", err);
    return res.status(500).json({ isRegistered: false, message: "서버 오류가 발생했습니다." });
  }
});

module.exports = router;
