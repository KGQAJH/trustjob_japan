const express = require("express");
const db = require("./db");
const router = express.Router();

// ✅ 아이디 중복 체크 (그대로 사용 가능: company + company_temp 둘 다 조회)
router.get("/check-username", async (req, res) => {
  const { username } = req.query;
  console.log("[LOG] 기업 회원 중복 아이디 체크 요청:", username);

  if (!username) {
    return res.status(400).json({ success: false, message: "username 파라미터가 필요합니다." });
  }

  try {
    const [companyResults] = await db.query(
      "SELECT COUNT(*) AS count FROM company WHERE username = ?",
      [username]
    );
    const [tempResults] = await db.query(
      "SELECT COUNT(*) AS count FROM company_temp WHERE username = ?",
      [username]
    );
    const isDuplicate = (companyResults[0].count + tempResults[0].count) > 0;
    return res.json({ success: true, duplicate: isDuplicate });
  } catch (err) {
    console.error("[ERROR] 기업 아이디 중복 체크 실패:", err);
    return res.status(500).json({ success: false, message: "DB 오류" });
  }
});

// ✅ 임시 저장
router.post("/", async (req, res) => {
  try {
    // 1) 들어오는 키를 스키마에 맞춰 매핑 (과거 키도 fallback 처리)
    const body = req.body || {};
    const payload = {
      username: body.username,
      password: body.password,

      service_terms: body.service_terms ? 1 : 0,
      information_terms: body.information_terms ? 1 : 0,
      gps_terms: body.gps_terms ? 1 : 0,
      marketing_terms: body.marketing_terms ? 1 : 0,
      terms_agree_time: toMySQLDateTime(
        body.terms_agree_time ? new Date(body.terms_agree_time) : new Date()
      ),

      // ⚠️ company_temp 스키마 이름으로 맞춤
      corp_name: body.corp_name ?? body.businessName ?? null,
      business_number: body.business_number ?? body.businessNumber ?? null,
      ceo_name: body.ceo_name ?? body.representativeName ?? null,
      corp_phone: body.corp_phone ?? body.companyphonenumber ?? null,
      corp_email: body.corp_email ?? body.email ?? null,

      address: body.address ?? null,
      detailed_address: body.detailed_address ?? body.detailedAddress ?? null,
      proof_file: body.proof_file ?? body.proofFile ?? null,
    };

    // 2) 필수값 검증 (NOT NULL)
    const missing = [];
    if (!payload.username) missing.push("username");
    if (!payload.password) missing.push("password");
    if (!payload.corp_name) missing.push("corp_name");
    if (!payload.business_number) missing.push("business_number");
    if (!payload.terms_agree_time) missing.push("terms_agree_time");
    if (missing.length) {
      return res.status(400).json({
        success: false,
        message: "필수 데이터 누락",
        missing,
      });
    }

    // 3) INSERT (스키마와 1:1 일치)
    const sql = `
      INSERT INTO company_temp (
        username, password,
        service_terms, information_terms, gps_terms, marketing_terms, terms_agree_time,
        corp_name, business_number, ceo_name, corp_phone, corp_email,
        address, detailed_address, proof_file
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `;
    const values = [
      payload.username, payload.password,
      payload.service_terms, payload.information_terms, payload.gps_terms, payload.marketing_terms, payload.terms_agree_time,
      payload.corp_name, payload.business_number, payload.ceo_name, payload.corp_phone, payload.corp_email,
      payload.address, payload.detailed_address, payload.proof_file,
    ];

    console.log("[COMPANY TEMP INSERT] payload =", payload);
    const [result] = await db.query(sql, values);
    return res.status(201).json({
      success: true,
      message: "기업 회원 임시 저장 성공",
      id: result.insertId,
    });

  } catch (err) {
    console.error("[ERROR] 기업 회원 임시 저장 실패:", err);
    return res.status(500).json({ success: false, error: "기업 회원 임시 저장 실패" });
  }
});

function toMySQLDateTime(d) {
  const pad = (n) => String(n).padStart(2, "0");
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
}

// ✅ temp → company 승격: GET /company/migrate/:username
router.get("/migrate/:username", async (req, res) => {
  const username = (req.params.username || "").trim();
  console.log("[COMPANY MIGRATE] HIT:", req.originalUrl);

  if (!username) {
    return res.status(400).json({ success: false, message: "username 파라미터가 필요합니다." });
  }

  let conn;
  try {
    conn = await db.getConnection();
    await conn.beginTransaction();

    // 1) 스키마 점검: company_temp에 username 컬럼이 있는지 확인
    const [tempColsRaw] = await conn.query("SHOW COLUMNS FROM company_temp");
    const tempCols = tempColsRaw.map(r => r.Field);
    if (!tempCols.includes("username")) {
      await conn.rollback();
      return res.status(400).json({
        success: false,
        message: "company_temp 테이블에 username 컬럼이 없습니다. username 기준으로 이동하려면 username 컬럼이 필요합니다."
      });
    }

    // 2) 이동할 대상 row id 선별 (가장 최근 1건)
    const [targetRows] = await conn.query(
      "SELECT id FROM company_temp WHERE username = ? ORDER BY id DESC LIMIT 1",
      [username]
    );
    if (targetRows.length === 0) {
      await conn.rollback();
      return res.status(404).json({ success: false, message: "해당 username의 대기 데이터가 없습니다." });
    }
    const tempId = targetRows[0].id;

    // 3) company에 동일 username이 이미 있는지 확인 (중복 방지)
    const [dupRows] = await conn.query(
      "SELECT COUNT(*) AS cnt FROM company WHERE username = ?",
      [username]
    );
    if (dupRows[0].cnt > 0) {
      await conn.rollback();
      return res.status(409).json({ success: false, message: "이미 승인 테이블(company)에 존재하는 username 입니다." });
    }

    // 4) 두 테이블의 공통 컬럼만 골라서 INSERT … SELECT 구성 (id 제외)
    const [companyColsRaw] = await conn.query("SHOW COLUMNS FROM company");
    const companyCols = companyColsRaw.map(r => r.Field);

    // 공통 컬럼 교집합
    let overlap = companyCols.filter(c => tempCols.includes(c));
    // 자동증가 키 등 제외
    overlap = overlap.filter(c => c !== "id");

    if (overlap.length === 0) {
      await conn.rollback();
      return res.status(500).json({
        success: false,
        message: "두 테이블 간 공통 컬럼이 없습니다. 스키마를 확인해주세요."
      });
    }

    const colList = overlap.map(c => `\`${c}\``).join(", ");
    const insertSql = `
      INSERT INTO company (${colList})
      SELECT ${colList}
      FROM company_temp
      WHERE id = ? 
      LIMIT 1
    `;
    const [insertResult] = await conn.query(insertSql, [tempId]);

    // 5) 원본 삭제
    await conn.query("DELETE FROM company_temp WHERE id = ?", [tempId]);

    await conn.commit();

    console.log(`[COMPANY MIGRATE] username=${username} → company id=${insertResult.insertId}`);
    return res.json({
      success: true,
      message: "이동 완료",
      new_company_id: insertResult.insertId,
      moved_columns: overlap
    });
  } catch (err) {
    console.error("[COMPANY MIGRATE] ERROR:", err);
    if (conn) {
      try { await conn.rollback(); } catch (_) {}
    }
    // 중복키 등 DB 에러를 409로 매핑
    if (err && err.code === "ER_DUP_ENTRY") {
      return res.status(409).json({ success: false, message: "중복 키로 인해 이동 실패(이미 존재)." });
    }
    return res.status(500).json({ success: false, message: "서버 오류" });
  } finally {
    if (conn) conn.release();
  }
});


module.exports = router;
