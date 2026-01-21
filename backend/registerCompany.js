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
    const marketing_terms = !!b.marketing_terms;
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
           service_terms = ?, information_terms = ?, gps_terms = ?, marketing_terms = ?,
           terms_agree_time = ?
         WHERE id = ?`,
        [
          username, hashedPassword, // ✅ 해시화된 비밀번호
          corp_name, representative_name,                        // ← JS 변수는 corp_name
          address, detailed_address, proof_file, proof_ok,       // ✅ proof_ok 추가
          contact_name, contact_phone, contact_birthdate ? toMySQLDateTime(contact_birthdate) : null,
          service_terms ? 1 : 0, information_terms ? 1 : 0, gps_terms ? 1 : 0, marketing_terms ? 1 : 0,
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
          service_terms, information_terms, gps_terms, marketing_terms, terms_agree_time)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          username, hashedPassword, // ✅ 해시화된 비밀번호
          corp_name, representative_name, business_number,        // ← JS 변수는 corp_name
          address, detailed_address, proof_file, proof_ok,        // ✅ proof_ok 추가
          contact_name, contact_phone, contact_birthdate ? toMySQLDateTime(contact_birthdate) : null,
          service_terms ? 1 : 0, information_terms ? 1 : 0, gps_terms ? 1 : 0, marketing_terms ? 1 : 0,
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

/* =========================================================
   5) SNS 기업 회원가입
   POST /company/sns-register
   body: snsType, snsId, corp_name, representative_name,
         business_number, address, detailed_address, phone
========================================================= */
router.post("/sns-register", async (req, res) => {
  try {
    const {
      snsType,
      snsId,
      snsUserInfo = {},
      username,
      corp_name,
      representative_name,
      business_number,
      address,
      detailed_address,
      phone,
      termsAgreed  // ✅ 약관 동의 정보
    } = req.body;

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

    console.log('[SNS 기업회원가입] 요청:', { snsType, snsId, corp_name, business_number });

    // 필수 값 검증
    if (!snsType || !snsId) {
      return res.status(400).json({ success: false, message: 'snsType, snsId는 필수입니다.' });
    }
    if (!corp_name || !business_number) {
      return res.status(400).json({ success: false, message: '회사명, 사업자번호는 필수입니다.' });
    }

    const normalizedBizNo = onlyDigits(business_number);
    const normalizedPhone = onlyDigits(phone || '');

    // 사업자번호 중복 체크
    const [existingBiz] = await db.query(
      "SELECT id FROM company WHERE business_number = ? LIMIT 1",
      [normalizedBizNo]
    );
    if (existingBiz.length > 0) {
      return res.status(409).json({
        success: false,
        message: '이미 등록된 사업자번호입니다.'
      });
    }

    // SNS UID 중복 체크 (SNS 타입별 컬럼이 있다면)
    let snsUidColumn = null;
    switch (snsType.toLowerCase()) {
      case 'kakao':
        snsUidColumn = 'kakao_uid';
        break;
      case 'naver':
        snsUidColumn = 'naver_uid';
        break;
      case 'google':
        snsUidColumn = 'google_uid';
        break;
      case 'apple':
        snsUidColumn = 'apple_uid';
        break;
    }

    if (snsUidColumn) {
      try {
        const [existingSns] = await db.query(
          `SELECT id FROM company WHERE ${snsUidColumn} = ? LIMIT 1`,
          [snsId]
        );
        if (existingSns.length > 0) {
          return res.status(409).json({
            success: false,
            message: '이미 가입된 SNS 계정입니다.'
          });
        }
      } catch (err) {
        // 컬럼이 없을 수 있으므로 무시하고 계속 진행
        console.log(`[SNS 기업회원가입] ${snsUidColumn} 컬럼 없음, 계속 진행`);
      }
    }

    // 자동 생성 username (SNS 기반)
    const autoUsername = username || `${snsType}_${snsId}_corp`;

    // INSERT 쿼리 구성
    let insertQuery = `
      INSERT INTO company
      (username, password, business_name, representative_name, business_number,
       address, detailed_address, companyphonenumber,
       service_terms, information_terms, gps_terms, marketing_terms, terms_agree_time`;

    const insertValues = [
      autoUsername,
      '', // 비밀번호 빈값 (SNS 로그인)
      corp_name,
      representative_name,
      normalizedBizNo,
      address || '',
      detailed_address || '',
      normalizedPhone,
      service_terms,
      information_terms,
      gps_terms,
      marketing_terms,
      terms_agree_time
    ];

    // SNS UID 컬럼 추가 (컬럼이 있는 경우만)
    if (snsUidColumn) {
      try {
        // 컬럼 존재 여부 확인을 위해 테스트 쿼리
        await db.query(`SELECT ${snsUidColumn} FROM company LIMIT 0`);
        insertQuery += `, ${snsUidColumn}`;
        insertValues.push(snsId);
      } catch (err) {
        console.log(`[SNS 기업회원가입] ${snsUidColumn} 컬럼 없음`);
      }
    }

    // Google email 처리
    if (snsType.toLowerCase() === 'google' && snsUserInfo.googleEmail) {
      try {
        await db.query('SELECT google_email FROM company LIMIT 0');
        insertQuery += ', google_email';
        insertValues.push(snsUserInfo.googleEmail);
      } catch (err) {
        console.log('[SNS 기업회원가입] google_email 컬럼 없음');
      }
    }

    // ✅ Apple email 처리
    if (snsType.toLowerCase() === 'apple' && snsUserInfo.appleEmail) {
      try {
        await db.query('SELECT apple_email FROM company LIMIT 0');
        insertQuery += ', apple_email';
        insertValues.push(snsUserInfo.appleEmail);
      } catch (err) {
        console.log('[SNS 기업회원가입] apple_email 컬럼 없음');
      }
    }

    insertQuery += `) VALUES (${insertValues.map(() => '?').join(', ')})`;

    const [result] = await db.query(insertQuery, insertValues);
    const newCorpId = result.insertId;

    // ✅ corp_information 테이블에 초기 레코드 생성 (프로필 조회를 위해 필요)
    try {
      await db.query(
        `INSERT INTO corp_information (corp_id, sales, employee, category)
         VALUES (?, '', '', '')`,
        [newCorpId]
      );
      console.log('[SNS 기업회원가입] corp_information 초기 레코드 생성 완료');
    } catch (corpInfoErr) {
      console.log('[SNS 기업회원가입] corp_information 생성 실패 (무시):', corpInfoErr.message);
    }

    // ✅ corp_intro 테이블에 초기 레코드 생성
    try {
      await db.query(
        `INSERT INTO corp_intro (corp_id, corp_introduce, corp_different)
         VALUES (?, '', '')`,
        [newCorpId]
      );
      console.log('[SNS 기업회원가입] corp_intro 초기 레코드 생성 완료');
    } catch (corpIntroErr) {
      console.log('[SNS 기업회원가입] corp_intro 생성 실패 (무시):', corpIntroErr.message);
    }

    // ✅ corp_target 테이블에 초기 레코드 생성
    try {
      await db.query(
        `INSERT INTO corp_target (corp_id)
         VALUES (?)`,
        [newCorpId]
      );
      console.log('[SNS 기업회원가입] corp_target 초기 레코드 생성 완료');
    } catch (corpTargetErr) {
      console.log('[SNS 기업회원가입] corp_target 생성 실패 (무시):', corpTargetErr.message);
    }

    // ✅ corp_keywords 테이블에 초기 레코드 생성
    try {
      await db.query(
        `INSERT INTO corp_keywords (corp_id)
         VALUES (?)`,
        [newCorpId]
      );
      console.log('[SNS 기업회원가입] corp_keywords 초기 레코드 생성 완료');
    } catch (corpKeywordsErr) {
      console.log('[SNS 기업회원가입] corp_keywords 생성 실패 (무시):', corpKeywordsErr.message);
    }

    console.log('[SNS 기업회원가입] 성공, corpId:', newCorpId);
    return res.status(200).json({
      success: true,
      corpId: newCorpId,
      message: 'SNS 기업회원가입이 완료되었습니다.'
    });

  } catch (error) {
    console.error('[SNS 기업회원가입] 오류:', error);
    return res.status(500).json({
      success: false,
      message: '서버 오류가 발생했습니다.',
      error: error.message
    });
  }
});

module.exports = router;
