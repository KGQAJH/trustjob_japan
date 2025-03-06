const express = require("express");
const router = express.Router();
const mysql = require("mysql2/promise");

const pool = mysql.createPool({
    host: "trustjob-database.cluster-cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com", // DB 서버 주소
    user: "strike123", // DB 사용자명
    password: "Ssibal0708!", // DB 비밀번호
    database: "trustjob_db", // DB 이름
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0
  });

// /login/google
router.post("/google", async (req, res) => {
  try {
    const { email, googleUid, name } = req.body;

    if (!email || !googleUid) {
      return res.status(400).json({
        success: false,
        message: "구글 로그인 정보가 부족합니다. (이메일, googleUid)",
      });
    }

    // 1) DB에서 google_uid가 이미 있는지 확인
    const [rows] = await pool.query(
      "SELECT id, google_uid, google_email FROM users WHERE google_uid = ?",
      [googleUid]
    );

    if (rows.length > 0) {
      // 이미 가입된 유저
      const user = rows[0];
      return res.json({
        success: true,
        message: "이미 가입된 구글 유저입니다.",
        user: {
          id: user.id,
          google_uid: user.google_uid,
          google_email: user.google_email,
        },
      });
    } else {
      // 2) 신규 유저 생성
      //    일반 가입 시 username/password가 필요하지만, 구글 가입은 google_uid와 email만 사용 가능
      const [result] = await pool.query(
        `INSERT INTO users
         (username, password, name, birthdate, phone, address, detailed_address,
          google_uid, google_email, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())`,
        [
          "",          // username: SNS이므로 임시로 공백
          "",          // password: SNS이므로 공백
          name || "",  // name: 구글 displayName or ""
          "1900-01-01",// birthdate: 임시 값
          "",          // phone
          "",          // address
          "",          // detailed_address
          googleUid,
          email,
        ]
      );
      const newUserId = result.insertId;

      return res.json({
        success: true,
        message: "구글 유저 신규 가입 성공",
        user: {
          id: newUserId,
          google_uid: googleUid,
          google_email: email,
        },
      });
    }
  } catch (err) {
    console.error("구글 로그인 오류:", err);
    return res
      .status(500)
      .json({ success: false, message: "서버 오류가 발생했습니다." });
  }
});

module.exports = router;
