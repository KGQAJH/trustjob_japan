const express = require("express");
const router = express.Router();
const pool = require("./db");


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
        detailedAddress
      } = req.body;
    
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
           phone, address, detailed_address, kakao_uid, kakao_nickname, birthyear)
          VALUES (?, '', ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `;
  
        const [result] = await pool.query(insertQuery, [
      username,
      kakaoNickname,                        // name 컬럼에도 닉네임
      kakaoName,
      kakaoGender,
      nationality !== undefined && nationality !== '' ? parseInt(nationality, 10) : null,
      safeBirth,
      phone || '',
      address || '',
      detailedAddress || '',
      kakaoUid,
      kakaoNickname,
      kakaoBirthyear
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
 */
router.post("/check_kakao_account", async (req, res) => {
      // kakaoId 우선 ➜ 하위 호환으로 snsId 도 허용
     const kakaoUid = (
       req.body.kakaoId ||     // ✅ Flutter 에서 보내는 키
       req.body.snsId ||       // 하위 호환
       ""
     ).toString();

     const { nickname, name, gender, birthyear } = req.body;
   console.log("카카오 로그인 정보:", { 
     kakaoUid, 
     nickname, 
     name, 
     gender, 
     birthyear 
   });

  if (!kakaoUid) {
    return res.status(400).json({
      isRegistered: false,
      message: "카카오 UID(snsId)가 없습니다.",
    });
  }

  try {
        /* kakao_uid 로 가입 여부 조회 */
        const [rows] = await pool.query(
          `SELECT id, name, kakao_nickname, gender, nationality, birthyear
             FROM users WHERE kakao_uid = ?`,
          [kakaoUid]
        );

    if (rows.length === 0) {
      console.log("⚠️ 가입 이력 없음");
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
        kakaoNickname: user.kakao_nickname,
        gender: user.gender,
        nationality: user.nationality,
        birthyear: user.birthyear,
        hasEducation: eduCount > 0,
        hasCareer: careerCount > 0,
      },
    });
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

module.exports = router;
