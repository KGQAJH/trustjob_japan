require('dotenv').config();
const express = require("express");
const router = express.Router();
const mysql = require("mysql2/promise"); // Promise 기반으로 사용
const bcrypt = require("bcrypt");

// MySQL 연결 풀 생성 (환경변수 사용)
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

      // ✅ 비밀번호 검증 (bcrypt 해시 또는 평문 지원 - 점진적 마이그레이션)
      let isPasswordValid = false;

      if (user.password && user.password.startsWith('$2')) {
        // bcrypt 해시된 비밀번호
        isPasswordValid = await bcrypt.compare(password, user.password);
        console.log("[개인] bcrypt 해시 비밀번호 검증:", isPasswordValid);
      } else {
        // 평문 비밀번호 (기존 사용자)
        if (password === user.password) {
          isPasswordValid = true;
          console.log("[개인] 평문 비밀번호 일치 - 자동 해시화 진행");

          // ✅ 로그인 성공 시 자동으로 해시화 (점진적 마이그레이션)
          try {
            const hashedPassword = await bcrypt.hash(password, 10);
            await pool.query('UPDATE users SET password = ? WHERE id = ?', [hashedPassword, user.id]);
            console.log(`[마이그레이션] 사용자 ${user.id} 비밀번호 해시화 완료`);
          } catch (hashError) {
            console.error("[개인] 비밀번호 해시화 실패:", hashError);
            // 해시화 실패해도 로그인은 허용
          }
        }
      }

      if (isPasswordValid) {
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
           representative_name, created_at, proof_ok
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

      // ✅ 사업자등록증 인증 확인 (2개 이상 일치하면 로그인 허용)
      const proofOk = user.proof_ok || 0;
      if (proofOk < 2) {
        console.warn("[기업] 사업자등록증 미인증 계정 로그인 시도:", username, "proof_ok:", proofOk);
        return res.json({
          success: false,
          code: "PROOF_NOT_VERIFIED",
          message: "사업자등록증 확인 필요합니다.",
        });
      }

      // ✅ 비밀번호 검증 (bcrypt 해시 또는 평문 지원 - 점진적 마이그레이션)
      let isPasswordValid = false;

      if (user.password && user.password.startsWith('$2')) {
        // bcrypt 해시된 비밀번호
        isPasswordValid = await bcrypt.compare(password, user.password);
        console.log("[기업] bcrypt 해시 비밀번호 검증:", isPasswordValid);
      } else {
        // 평문 비밀번호 (기존 사용자)
        if (password === user.password) {
          isPasswordValid = true;
          console.log("[기업] 평문 비밀번호 일치 - 자동 해시화 진행");

          // ✅ 로그인 성공 시 자동으로 해시화 (점진적 마이그레이션)
          try {
            const hashedPassword = await bcrypt.hash(password, 10);
            await pool.query('UPDATE company SET password = ? WHERE id = ?', [hashedPassword, user.id]);
            console.log(`[마이그레이션] 기업 ${user.id} 비밀번호 해시화 완료`);
          } catch (hashError) {
            console.error("[기업] 비밀번호 해시화 실패:", hashError);
            // 해시화 실패해도 로그인은 허용
          }
        }
      }

      if (isPasswordValid) {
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
