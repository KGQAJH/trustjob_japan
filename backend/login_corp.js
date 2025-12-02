require('dotenv').config();
const express = require("express");
const router = express.Router();
const mysql = require("mysql2"); // MySQL 연동

// MySQL 연결 풀 설정 - 환경변수 사용
const pool = mysql.createPool({
  host: process.env.DB_HOST,
  port: process.env.DB_PORT || 3306,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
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
           representative_name, created_at, proof_ok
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

      // 신고로 인한 숨김 상태 확인
      pool.query(
        `SELECT is_hidden FROM report_counts WHERE target_type = 'corp' AND target_id = ?`,
        [user.id],
        (err, reportResults) => {
          if (err) {
            console.error("신고 상태 확인 오류:", err);
            return res.status(500).json({
              success: false,
              message: "서버 오류가 발생했습니다.",
            });
          }

          if (reportResults.length > 0 && reportResults[0].is_hidden) {
            console.warn("신고로 숨김 처리된 계정 로그인 시도:", username);
            return res.json({
              success: false,
              code: "ACCOUNT_HIDDEN",
              message: "신고가 되어서 카드가 보이지 않습니다. 자세한 문의는 문의사항을 이용해주세요.",
            });
          }

          // ✅ 사업자등록증 인증 확인 (proof_ok >= 2 이면 로그인 허용)
          const proofOk = user.proof_ok || 0;
          if (proofOk < 2) {
            console.warn("사업자등록증 미인증 계정 로그인 시도:", username, "proof_ok:", proofOk);
            return res.json({
              success: false,
              code: "PROOF_NOT_VERIFIED",
              message: "사업자등록증 확인 필요합니다.",
            });
          }
          // proof_ok = 2인 경우: 로그인은 허용하되, Flutter에서 팝업 표시
          if (proofOk === 2) {
            console.log("부분 인증 계정 로그인:", username, "proof_ok:", proofOk);
          }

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
                proof_ok: user.proof_ok || 0, // ✅ 사업자등록증 인증 상태 포함
              },
            });
          } else {
            console.log("비밀번호 불일치");
            res.json({
              success: false,
              message: "비밀번호가 올바르지 않습니다.",
            });
          }
        }
      );
    } else {
      console.log("사용자 없음");
      res.json({ success: false, message: "아이디가 존재하지 않습니다." });
    }
  });
});

module.exports = router;
