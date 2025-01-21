const express = require("express");
const router = express.Router();
const mysql = require("mysql2"); // MySQL 연동

// MySQL 연결 풀 설정
const pool = mysql.createPool({
  host: "trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com",
  port: 3306, // MySQL 포트
  user: "strike123",
  password: "Ssibal0708!",
  database: "trustjob_db",
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
});

// 연결 풀에서 연결 가져오기
pool.getConnection((err, connection) => {
  if (err) {
    console.error("MySQL 연결 풀 생성 실패:", err.message);
  } else {
    console.log("MySQL 연결 풀 생성 성공");
    connection.release(); // 연결 풀에 반환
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

  const query = `
    SELECT id, username, password, business_name, business_number, 
           companyphonenumber, address, detailed_address, 
           representative_name, created_at 
    FROM company 
    WHERE username = ?
  `;

  console.time("DB Query Time");
  pool.query(query, [username], (err, results) => {
    console.timeEnd("DB Query Time"); // 쿼리 실행 시간 측정

    if (err) {
      console.error("DB 쿼리 오류:");
      console.error("오류 코드:", err.code);
      console.error("오류 메시지:", err.message);
      console.error("호스트:", pool.config.connectionConfig.host);
      console.error("포트:", pool.config.connectionConfig.port);
      console.error("사용자:", pool.config.connectionConfig.user);

      return res.status(500).json({
        success: false,
        message: "서버 오류가 발생했습니다.",
        error: err.message // 클라이언트 디버깅용 메시지 (배포 시 삭제 권장)
      });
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
            id: user.id,
            username: user.username,
            business_name: user.business_name,
            business_number: user.business_number,
            companyphonenumber: user.companyphonenumber,
            address: user.address,
            detailed_address: user.detailed_address,
            representative_name: user.representative_name,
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
