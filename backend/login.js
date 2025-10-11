const express = require("express");
const router = express.Router();
const mysql = require("mysql2/promise"); // Promise 기반으로 사용

// MySQL 연결 풀 생성
const pool = mysql.createPool({
  host: "trustjob-database.cluster-cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com", // DB 서버 주소
  user: "strike123", // DB 사용자명
  password: "Ssibal0708!", // DB 비밀번호
  database: "trustjob_db", // DB 이름
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
});

// 연결 풀 테스트: 연결이 성공하면 release()
pool.getConnection()
  .then((conn) => {
    console.log("MySQL 연결 성공");
    conn.release();
  })
  .catch((err) => {
    console.error("MySQL 연결 실패:", err);
  });

// 개인 로그인 엔드포인트
router.post("/", async (req, res) => {
  const { username, password } = req.body;
  console.log("[개인] 로그인 요청 데이터:", { username, password });

  if (!username || !password) {
    console.log("아이디 또는 비밀번호가 입력되지 않음");
    return res
      .status(400)
      .json({ success: false, message: "아이디와 비밀번호를 입력하세요." });
  }

  const query = `
    SELECT id, username, password, name, phone, address, detailed_address, created_at, delete_requested_at, deleted_at
    FROM users
    WHERE username = ?
  `;
  try {
    const [rows] = await pool.query(query, [username]);
    if (rows.length > 0) {
      const user = rows[0];
      console.log("[개인] DB에서 사용자 찾음:", user);

      // 신고로 인한 숨김 상태 확인
      const [reportRows] = await pool.query(
        `SELECT is_hidden FROM report_counts WHERE target_type = 'user' AND target_id = ?`,
        [user.id]
      );

      if (reportRows.length > 0 && reportRows[0].is_hidden) {
        console.warn("[개인] 신고로 숨김 처리된 계정 로그인 시도:", username);
        return res.json({
          success: false,
          code: "ACCOUNT_HIDDEN",
          message: "신고가 되어서 카드가 보이지 않습니다. 자세한 문의는 문의사항을 이용해주세요.",
        });
      }

      /* ───── 탈퇴 요청/삭제 계정 로그인 차단 ───── */
      if (user.deleted_at !== null) {
        console.warn("[개인] 삭제 완료 계정 로그인 시도:", username);
        return res.json({
          success: false,
          code   : "ACCOUNT_DELETED",
          message: "이미 탈퇴(삭제)된 계정입니다. 새로 가입해주세요.",
        });
      }
      if (user.delete_requested_at !== null) {
        console.warn("[개인] 탈퇴 예정 계정 로그인 시도:", username);
        return res.json({
          success: false,
          code   : "ACCOUNT_PENDING_DELETE",
          message: "탈퇴 요청이 접수된 계정입니다. 7일 경과 후 삭제됩니다.",
        });
      }

      // 평문 비밀번호 비교 (실제 운영에서는 해시 사용 권장)
      if (password === user.password) {
        console.log("[개인] 로그인 성공");
        return res.json({
          success: true,
          message: "로그인 성공",
          user: {
            id: user.id,
            username: user.username,
            name: user.name,
            phone: user.phone,
            address: user.address,
            detailed_address: user.detailed_address,
            created_at: user.created_at,
          },
        });
      } else {
        console.log("[개인] 비밀번호 불일치");
        return res.json({
          success: false,
          message: "비밀번호가 올바르지 않습니다.",
        });
      }
    } else {
      console.log("[개인] 사용자 없음");
      return res.json({ success: false, message: "아이디가 존재하지 않습니다." });
    }
  } catch (err) {
    console.error("[개인] DB 쿼리 오류:", err);
    return res
      .status(500)
      .json({ success: false, message: "서버 오류가 발생했습니다." });
  }
});

// 기업 로그인 엔드포인트
router.post("/corp", async (req, res) => {
  const { username, password } = req.body;
  console.log("[기업] 로그인 요청 데이터:", { username, password });

  if (!username || !password) {
    console.log("[기업] 아이디 또는 비밀번호가 입력되지 않음");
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

  try {
    const [rows] = await pool.query(query, [username]);

    if (rows.length > 0) {
      const user = rows[0];
      console.log("[기업] DB에서 사용자 찾음:", user);

      // 신고로 인한 숨김 상태 확인
      const [reportRows] = await pool.query(
        `SELECT is_hidden FROM report_counts WHERE target_type = 'corp' AND target_id = ?`,
        [user.id]
      );

      if (reportRows.length > 0 && reportRows[0].is_hidden) {
        console.warn("[기업] 신고로 숨김 처리된 계정 로그인 시도:", username);
        return res.json({
          success: false,
          code: "ACCOUNT_HIDDEN",
          message: "신고가 되어서 카드가 보이지 않습니다. 자세한 문의는 문의사항을 이용해주세요.",
        });
      }

      // 비밀번호 검증 (평문 비교)
      if (password === user.password) {
        console.log("[기업] 로그인 성공");
        return res.json({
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
        console.log("[기업] 비밀번호 불일치");
        return res.json({
          success: false,
          message: "비밀번호가 올바르지 않습니다.",
        });
      }
    } else {
      console.log("[기업] 사용자 없음");
      return res.json({ success: false, message: "아이디가 존재하지 않습니다." });
    }
  } catch (err) {
    console.error("[기업] DB 쿼리 오류:", err);
    return res
      .status(500)
      .json({ success: false, message: "서버 오류가 발생했습니다." });
  }
});

module.exports = router;
