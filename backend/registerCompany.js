// registerCompany.js (routes/company.js 역할)
// 전체 교체본
const express = require("express");
const db = require("./db");                 // mysql2/promise 풀
const router = express.Router();
const crypto = require("crypto");
const uuidv4 = () => crypto.randomUUID();
const bcrypt = require("bcrypt");

// 유틸
const toMySQLDateTime = (d) => {
  const pad = (n) => String(n).padStart(2, "0");
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
};
const normUser = (s = "") => s.trim().toLowerCase();
const onlyDigits = (s = "") => s.replace(/\D/g, "");

/* =========================================================
   1) 아이디 중복 체크 (편집 대비: excludeId 지원)
   GET /company/check-username?username=foo&excludeId=123
========================================================= */
router.get("/check-username", async (req, res) => {
  try {
    const username = normUser(req.query.username || "");
    const excludeId = parseInt(req.query.excludeId, 10) || null;
    if (!username) return res.status(400).json({ success: false, message: "username 파라미터가 필요합니다." });

    const sql = `
      SELECT 1
      FROM company
      WHERE username = ?
      ${excludeId ? "AND id <> ?" : ""}
      LIMIT 1
    `;
    const params = excludeId ? [username, excludeId] : [username];
    const [rows] = await db.query(sql, params);
    return res.json({ success: true, duplicate: rows.length > 0 });
  } catch (err) {
    console.error("[ERROR] 기업 아이디 중복 체크 실패:", err);
    return res.status(500).json({ success: false, message: "DB 오류" });
  }
});

/* =========================================================
   2) 사업자등록번호 중복 체크 (편집 대비: excludeId 지원)
   GET /company/check-bizno?bizNo=xxx&excludeId=123
========================================================= */
router.get("/check-bizno", async (req, res) => {
  try {
    const bizNo = onlyDigits(req.query.bizNo || req.query.business_number || "");
    const excludeId = parseInt(req.query.excludeId, 10) || null;
    if (!bizNo) return res.status(400).json({ success: false, message: "bizNo 파라미터가 필요합니다." });

    const sql = `
      SELECT 1
      FROM company
      WHERE business_number = ?
      ${excludeId ? "AND id <> ?" : ""}
      LIMIT 1
    `;
    const params = excludeId ? [bizNo, excludeId] : [bizNo];
    const [rows] = await db.query(sql, params);
    return res.json({ success: true, duplicate: rows.length > 0 });
  } catch (err) {
    console.error("[ERROR] 사업자등록번호 중복 체크 실패:", err);
    return res.status(500).json({ success: false, message: "DB 오류" });
  }
});

/* =========================================================
   3) 기업 정보 조회 (ID 기준)
   GET /company/:id
========================================================= */
router.get("/:id", async (req, res) => {
  try {
    const companyId = parseInt(req.params.id, 10);
    if (!companyId || isNaN(companyId)) {
      return res.status(400).json({ success: false, message: "유효한 ID가 필요합니다." });
    }

    const [rows] = await db.query(
      `SELECT
        id,
        username,
        business_name,
        business_type,
        representative_name,
        business_number,
        address,
        detailed_address,
        companyphonenumber,
        proof_file,
        status,
        created_at,
        google_uid,
        google_email,
        corp_email,
        affiliation_code,
        profile_hidden,
        profile_view_count,
        contact_name,
        contact_phone,
        contact_birthdate
      FROM company
      WHERE id = ?
      LIMIT 1`,
      [companyId]
    );

    if (rows.length === 0) {
      return res.status(404).json({ success: false, message: "기업 정보를 찾을 수 없습니다." });
    }

    // 🔍 디버깅 로그
    console.log('========== GET /company/:id 응답 ==========');
    console.log('ID:', companyId);
    console.log('business_name:', rows[0].business_name);
    console.log('business_type:', rows[0].business_type);
    console.log('representative_name:', rows[0].representative_name);
    console.log('address:', rows[0].address);
    console.log('==========================================');

    return res.json({ success: true, data: rows[0], ...rows[0] });
  } catch (err) {
    console.error("[ERROR] 기업 정보 조회 실패:", err);
    return res.status(500).json({ success: false, message: "DB 오류" });
  }
});

/* =========================================================
   4) 최종 등록(업서트)
   POST /company
   body: username, password, corp_name(회사명), representative_name, business_number,
         address, detailed_address, proof_file,
         contact_name, contact_phone, contact_birthdate(YYYY-MM-DD),
         service_terms, information_terms|infomation_terms, gps_terms, terms_agree_time
========================================================= */
router.post("/", async (req, res) => {
  try {
    const b = req.body || {};

    // 기본 정규화
    const username = normUser(b.username || "");
    const rawPassword = (b.password || "").trim();
    const corp_name = (b.corp_name || b.business_name || b.name || "").trim(); // ← 들어오는 어떤 키든 받되 내부 변수는 corp_name으로 통일
    const representative_name = (b.representative_name || b.ceo_name || "").trim();
    const business_number = onlyDigits(b.business_number || "");
    const address = (b.address || "").trim();
    const detailed_address = (b.detailed_address || "").trim();
    const proof_file = (b.proof_file || "").trim();
    const proof_ok = parseInt(b.proof_ok, 10) || 0; // ✅ 사업자등록증 인증 상태 (0/2/3)

    const contact_name = (b.contact_name || "").trim();
    const contact_phone = onlyDigits(b.contact_phone || "");
    const contact_birthdate = b.contact_birthdate ? new Date(b.contact_birthdate) : null;

    // 약관(오타 컬럼 DB 호환: infomation_terms)
    const service_terms = !!b.service_terms;
    const information_terms = !!(b.information_terms ?? b.infomation_terms);
    const gps_terms = !!b.gps_terms;
    const terms_agree_time = b.terms_agree_time ? new Date(b.terms_agree_time) : new Date();

    if (!username || !rawPassword) {
      return res.status(400).json({ success: false, message: "username/password는 필수입니다." });
    }
    if (!corp_name || !business_number) {
      return res.status(400).json({ success: false, message: "상호(회사명)/사업자번호는 필수입니다." });
    }

    // ✅ 비밀번호 해시화
    const hashedPassword = await bcrypt.hash(rawPassword, 10);
    console.log("[DEBUG] 기업 비밀번호 해시화 완료");

    // 아이디 중복 (동일 회사면 업데이트 허용)
    const [u] = await db.query("SELECT id FROM company WHERE username = ? LIMIT 1", [username]);
    if (u.length) {
      const [bn] = await db.query("SELECT id FROM company WHERE business_number = ? LIMIT 1", [business_number]);
      if (!bn.length || bn[0].id !== u[0].id) {
        return res.status(409).json({ success: false, message: "아이디가 이미 사용 중입니다." });
      }
    }

    // 업서트: business_number 기준
    const [exist] = await db.query("SELECT id FROM company WHERE business_number = ? LIMIT 1", [business_number]);

    if (exist.length) {
      const id = exist[0].id;
      await db.query(
        `UPDATE company SET
           username = ?, password = ?,
           business_name = ?, representative_name = ?,            -- ★ 회사명 컬럼은 business_name
           address = ?, detailed_address = ?, proof_file = ?, proof_ok = ?,  -- ✅ proof_ok 추가
           contact_name = ?, contact_phone = ?, contact_birthdate = ?,
           service_terms = ?, information_terms = ?, gps_terms = ?,
           terms_agree_time = ?
         WHERE id = ?`,
        [
          username, hashedPassword, // ✅ 해시화된 비밀번호
          corp_name, representative_name,                        // ← JS 변수는 corp_name
          address, detailed_address, proof_file, proof_ok,       // ✅ proof_ok 추가
          contact_name, contact_phone, contact_birthdate ? toMySQLDateTime(contact_birthdate) : null,
          service_terms ? 1 : 0, information_terms ? 1 : 0, gps_terms ? 1 : 0,
          toMySQLDateTime(terms_agree_time),
          id
        ]
      );
      return res.status(200).json({ success: true, id });
    } else {
      const [ins] = await db.query(
        `INSERT INTO company
         (username, password,
          business_name, representative_name, business_number,   -- ★ INSERT도 business_name
          address, detailed_address, proof_file, proof_ok,       -- ✅ proof_ok 추가
          contact_name, contact_phone, contact_birthdate,
          service_terms, information_terms, gps_terms, terms_agree_time)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          username, hashedPassword, // ✅ 해시화된 비밀번호
          corp_name, representative_name, business_number,        // ← JS 변수는 corp_name
          address, detailed_address, proof_file, proof_ok,        // ✅ proof_ok 추가
          contact_name, contact_phone, contact_birthdate ? toMySQLDateTime(contact_birthdate) : null,
          service_terms ? 1 : 0, information_terms ? 1 : 0, gps_terms ? 1 : 0,
          toMySQLDateTime(terms_agree_time)
        ]
      );
      return res.status(201).json({ success: true, id: ins.insertId });
    }
  } catch (e) {
    console.error("[POST /company ERROR]", e);
    return res.status(500).json({ success: false, message: "server error" });
  }
});

module.exports = router;
