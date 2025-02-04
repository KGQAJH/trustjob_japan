const express = require("express");
const router = express.Router();
const mysql = require("mysql2"); // MySQL 연동


// MySQL 연결 설정
const db = mysql.createConnection({
  host: "trustjob-database.cluster-cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com", // DB 서버 주소
  user: "strike123", // DB 사용자명
  password: "Ssibal0708!", // DB 비밀번호
  database: "trustjob_db", // DB 이름
  waitForConnections: true,  // 연결 요청이 많을 경우 대기
  connectionLimit: 10,       // 최대 연결 수 제한
  queueLimit: 0              // 요청 대기열 제한 없음
});

// DB 연결 확인
db.connect((err) => {
  if (err) {
    console.error("MySQL 연결 실패:", err);
  } else {
    console.log("MySQL 연결 성공");
  }
});

// 로그인 엔드포인트
router.post("/", (req, res) => {
  const { username, password } = req.body;

  console.log("로그인 요청 데이터:", { username, password });

  if (!username || !password) {
    console.log("아이디 또는 비밀번호가 입력되지 않음");
    return res
      .status(400)
      .json({ success: false, message: "아이디와 비밀번호를 입력하세요." });
  }

  const query = "SELECT id, username, password, name, phone, address, detailed_address, created_at FROM users WHERE username = ?";
  db.query(query, [username], (err, results) => {
    if (err) {
      console.error("DB 쿼리 오류:", err);
      return res
        .status(500)
        .json({ success: false, message: "서버 오류가 발생했습니다." });
    }

    if (results.length > 0) {
      const user = results[0];
      console.log("DB에서 사용자 찾음:", user);

      // 비밀번호 검증 (평문 비교)
      if (password === user.password) {
        console.log("로그인 성공");
        res.json({
          success: true,
          message: "로그인 성공",
          user: {
            id: user.id,  // 유저 ID 추가
            username: user.username,
            name: user.name,
            phone: user.phone,
            address: user.address,
            detailed_address: user.detailed_address,
            created_at: user.created_at,
          },
        });
      } else {
        console.log("비밀번호 불일치");
        res.json({
          success: false,
          message: "비밀번호가 올바르지 않습니다.",
        });
      }
    } else {
      console.log("사용자 없음");
      res.json({ success: false, message: "아이디가 존재하지 않습니다." });
    }
  });
});

module.exports = router;
