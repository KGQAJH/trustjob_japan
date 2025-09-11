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
    const b = req.body || {};
    const payload = {
      username: (b.username || "").trim().toLowerCase(),
      password: b.password, // TODO: hash 권장 (bcrypt 등)

      service_terms: b.service_terms ? 1 : 0,
      information_terms: b.information_terms ? 1 : 0,
      gps_terms: b.gps_terms ? 1 : 0,
      marketing_terms: b.marketing_terms ? 1 : 0,
      terms_agree_time: toMySQLDateTime(
        b.terms_agree_time ? new Date(b.terms_agree_time) : new Date()
      ),

      // ✅ company_temp 스키마(= company 기준)로 정규화
      business_name: b.business_name ?? b.corp_name ?? b.businessName ?? null,
      business_number: b.business_number ?? b.businessNumber ?? null,
      representative_name: b.representative_name ?? b.ceo_name ?? b.representativeName ?? null,
      companyphonenumber: b.companyphonenumber ?? b.corp_phone ?? null,
      corp_email: b.corp_email ?? b.email ?? null,

      address: b.address ?? null,
      detailed_address: b.detailed_address ?? b.detailedAddress ?? null,
      proof_file: b.proof_file ?? b.proofFile ?? null,
    };

    // ✅ 필수값 체크
    const missing = [];
    if (!payload.username) missing.push("username");
    if (!payload.password) missing.push("password");
    if (!payload.business_name) missing.push("business_name");
    if (!payload.business_number) missing.push("business_number");
    if (missing.length) {
      return res.status(400).json({
        success: false,
        message: "필수 데이터 누락",
        missing,
      });
    }

    // ✅ username 중복(company + company_temp) 방지
    const [[dup]] = await db.query(
      `SELECT 
         (SELECT COUNT(*) FROM company WHERE username = ?) +
         (SELECT COUNT(*) FROM company_temp WHERE username = ?) AS cnt`,
      [payload.username, payload.username]
    );
    if (dup.cnt > 0) {
      return res.status(409).json({ success: false, message: "이미 사용 중인 아이디입니다." });
    }

    // ✅ INSERT (스키마와 1:1 일치)
    const sql = `
      INSERT INTO company_temp (
        username, password,
        service_terms, information_terms, gps_terms, marketing_terms, terms_agree_time,
        business_name, business_number, representative_name, companyphonenumber, corp_email,
        address, detailed_address, proof_file
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `;
    const values = [
      payload.username, payload.password,
      payload.service_terms, payload.information_terms, payload.gps_terms, payload.marketing_terms, payload.terms_agree_time,
      payload.business_name, payload.business_number, payload.representative_name, payload.companyphonenumber, payload.corp_email,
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
  console.log("[COMPANY MIGRATE] HIT:", req.originalUrl, "username=", username);

  if (!username) {
    return res.status(400).json({ success: false, message: "username 파라미터가 필요합니다." });
  }

  let conn;
  try {
    conn = await db.getConnection();
    await conn.beginTransaction();

    // 0) temp/target 컬럼 목록
    const [tempColsRaw] = await conn.query("SHOW COLUMNS FROM company_temp");
    const [companyColsRaw] = await conn.query("SHOW COLUMNS FROM company");
    const tempCols = new Set(tempColsRaw.map(r => r.Field));
    const companyCols = new Set(companyColsRaw.map(r => r.Field));

    // 1) 이동 대상(가장 최근 1건) 찾기
    const [targetRows] = await conn.query(
      "SELECT id FROM company_temp WHERE username = ? ORDER BY id DESC LIMIT 1",
      [username]
    );
    if (targetRows.length === 0) {
      await conn.rollback();
      return res.status(404).json({ success: false, message: "해당 username의 대기 데이터가 없습니다." });
    }
    const tempId = targetRows[0].id;

    // 2) 승인 테이블 중복 username 방지
    const [[dup]] = await conn.query(
      "SELECT COUNT(*) AS cnt FROM company WHERE username = ?",
      [username]
    );
    if (dup.cnt > 0) {
      await conn.rollback();
      return res.status(409).json({ success: false, message: "이미 승인 테이블(company)에 존재하는 username 입니다." });
    }

    // 3) 컬럼 매핑 정의 (tempCol -> companyCol)
    //    같은 이름은 자동으로 매핑되고, 아래는 '이름이 다른' 대표 매핑들
    const renamePairs = [
      // 상호명
      ["corp_name", "business_name"],
      ["business_name", "corp_name"], // DB 상황에 따라 반대도 지원
      // 대표자
      ["ceo_name", "representative_name"],
      ["representative_name", "ceo_name"],
      // 회사 전화
      ["corp_phone", "companyphonenumber"],
      ["companyphonenumber", "corp_phone"],
    ];

    // 3-1) 우선 ‘동명이(같은 이름)’ 컬럼들은 자동 매핑
    const toCols = [];
    const selectExprs = [];
    for (const col of companyCols) {
      if (col === "id") continue; // AI PK 제외
      // 같은 이름이 temp에도 있으면 그대로 사용
      if (tempCols.has(col)) {
        toCols.push(col);
        selectExprs.push("`" + col + "`");
      }
    }

    // 3-2) 이름이 다른 컬럼들 보강 매핑
    for (const [fromTemp, toCompany] of renamePairs) {
      if (!companyCols.has(toCompany)) continue;      // 타겟 컬럼 없으면 스킵
      if (!tempCols.has(fromTemp)) continue;          // 소스 컬럼 없으면 스킵
      if (toCols.includes(toCompany)) continue;       // 이미 같은 이름으로 매핑된 경우 스킵
      toCols.push(toCompany);
      selectExprs.push("`" + fromTemp + "`");
    }

    // 3-3) 기본값(상수)로 채울 컬럼 (존재하지만 temp에 없을 때)
    // created_at: company에서 DEFAULT CURRENT_TIMESTAMP면 굳이 넣지 않아도 됨
    // status: 기본값이 없다면 pending으로 강제 주입 (기본값이 있으면 생략 가능)
    if (companyCols.has("status") && !toCols.includes("status")) {
      toCols.push("status");
      selectExprs.push("'pending'"); // 필요 시 'approved' 등으로 조정
    }

    if (toCols.length === 0) {
      await conn.rollback();
      return res.status(500).json({
        success: false,
        message: "이동할 매핑 컬럼이 없습니다. 두 테이블 스키마를 확인해주세요."
      });
    }

    const insertSql = `
      INSERT INTO company (${toCols.map(c => `\`${c}\``).join(", ")})
      SELECT ${selectExprs.join(", ")}
      FROM company_temp
      WHERE id = ?
      LIMIT 1
    `;

    console.log("[MIGRATE] toCols =", toCols);
    console.log("[MIGRATE] selectExprs =", selectExprs);
    const [insertResult] = await conn.query(insertSql, [tempId]);

    // 4) 원본 삭제
    await conn.query("DELETE FROM company_temp WHERE id = ?", [tempId]);

    await conn.commit();
    return res.json({
      success: true,
      message: "이동 완료",
      new_company_id: insertResult.insertId,
      mapped_columns: toCols
    });
  } catch (err) {
    console.error("[COMPANY MIGRATE] ERROR:", err);
    if (conn) {
      try { await conn.rollback(); } catch (_) {}
    }
    if (err && err.code === "ER_DUP_ENTRY") {
      return res.status(409).json({ success: false, message: "중복 키로 인해 이동 실패(이미 존재)." });
    }
    return res.status(500).json({ success: false, message: "서버 오류" });
  } finally {
    if (conn) conn.release();
  }
});

router.post('/uploadProof', async (req, res) => {
  try {
    if (!req.files || !req.files.file) {
      return res.status(400).json({ success: false, message: 'file 필수' });
    }
    const file = req.files.file;
    const corpId = (req.body.corpId || '').toString();
    if (!corpId) {
      return res.status(400).json({ success: false, message: 'corpId 필수' });
    }

    const ts = Date.now();
    const ext = (file.name.split('.').pop() || 'bin').toLowerCase();
    const base = file.name.replace(/[^\w.\-()]/g, '_').replace(/\.[^.]+$/, '');
    const key  = `${corpId}-${ts}-${uuidv4()}-${base}-original.${ext}`;

    const url = await uploadBufferToS3(file.data, key, file.mimetype || 'application/octet-stream');

    // ✅ 요구사항: company.proof_file 에만 저장 (company_temp 절대 X)
    await db.query('UPDATE company SET proof_file = ? WHERE id = ?', [url, corpId]);

    return res.json({ success: true, url });
  } catch (e) {
    console.error('[uploadProof ERROR]', e);
    return res.status(500).json({ success: false, message: '서버 오류(uploadProof)' });
  }
});

router.post("/ensure", async (req, res) => {
  try {
    const b = req.body || {};
    const userId = b.userId || null;   // 로그인 사용자 id (있으면 매핑)
    const name   = (b.name || "").trim();
    const owner  = (b.owner || "").trim();
    const addr   = (b.address || "").trim();
    const addr2  = (b.addressDetail || "").trim();
    const bizNo  = (b.bizNo || "").replace(/\D/g, "");

    if (!userId && !bizNo && !name) {
      return res.status(400).json({ ok: false, msg: "userId 또는 bizNo 또는 name 중 하나는 필요합니다." });
    }

    // 0) company 스키마 확인
    const [cols] = await db.query("SHOW COLUMNS FROM company");
    const has = (c) => cols.some((x) => x.Field === c);

    // 스키마별 컬럼명 정리
    const nameCol = has("corp_name") ? "corp_name" : (has("business_name") ? "business_name" : null);
    const userIdCol = has("user_id") ? "user_id" : null; // 있을 때만 사용
    const repCol = has("representative_name") ? "representative_name" : (has("ceo_name") ? "ceo_name" : null);
    const bizNoCol = has("business_number") ? "business_number" : null;
    const addrCol = has("address") ? "address" : null;
    const addr2Col = has("detailed_address") ? "detailed_address" : null;
    const statusCol = has("status") ? "status" : null;

    // 1) 기존 회사 찾기: user 매핑 컬럼이 있을 때만 user_id로 조회
    if (userId && userIdCol) {
      const [rowsByUser] = await db.query(
        `SELECT id FROM company WHERE ${userIdCol} = ? LIMIT 1`,
        [userId]
      );
      if (rowsByUser.length > 0) {
        return res.json({ ok: true, corpId: rowsByUser[0].id });
      }
    }

    // 2) 사업자번호로 중복 확인
    if (bizNo && bizNoCol) {
      const [rowsByBiz] = await db.query(
        `SELECT id FROM company WHERE ${bizNoCol} = ? LIMIT 1`,
        [bizNo]
      );
      if (rowsByBiz.length > 0) {
        // userId 매핑 보강 (user_id 컬럼이 있을 때만)
        if (userId && userIdCol) {
          await db.query(
            `UPDATE company SET ${userIdCol} = ? WHERE id = ? AND (${userIdCol} IS NULL OR ${userIdCol} = 0)`,
            [userId, rowsByBiz[0].id]
          );
        }
        return res.json({ ok: true, corpId: rowsByBiz[0].id });
      }
    }

    // 3) 신규 생성 (AUTO_INCREMENT id 사용 권장: id 직접 세팅 X)
    const insertCols = [];
    const insertVals = [];
    const placeholders = [];

    if (userIdCol && userId != null) { insertCols.push(userIdCol); insertVals.push(userId); placeholders.push("?"); }
    if (nameCol) { insertCols.push(nameCol); insertVals.push(name || null); placeholders.push("?"); }
    if (repCol) { insertCols.push(repCol); insertVals.push(owner || null); placeholders.push("?"); }
    if (bizNoCol) { insertCols.push(bizNoCol); insertVals.push(bizNo || null); placeholders.push("?"); }
    if (addrCol) { insertCols.push(addrCol); insertVals.push(addr || null); placeholders.push("?"); }
    if (addr2Col) { insertCols.push(addr2Col); insertVals.push(addr2 || null); placeholders.push("?"); }
    if (statusCol) { insertCols.push(statusCol); insertVals.push("pending"); placeholders.push("?"); }

    if (insertCols.length === 0) {
      return res.status(500).json({ ok: false, msg: "company 스키마 확인 필요(매핑할 컬럼이 없습니다)." });
    }

    const sql = `
      INSERT INTO company (${insertCols.map(c => `\`${c}\``).join(", ")})
      VALUES (${placeholders.join(", ")})
    `;
    const [ins] = await db.query(sql, insertVals);

    return res.json({ ok: true, corpId: ins.insertId });
  } catch (e) {
    console.error("[company/ensure ERROR]", e);
    return res.status(500).json({ ok: false, msg: "server error" });
  }
});


module.exports = router;
