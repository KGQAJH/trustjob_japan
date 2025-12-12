const express = require("express");
const router  = express.Router();
const pool    = require("./db");
const { getPresignedUrl_corp } = require("./getPresignedUrl_corp");

// 문자열/JSON/배열/Buffer → "JSON 배열 문자열"로 통일
function toJsonArrayString(raw) {
  function splitTokens(s) {
    // "/"를 구분자에서 제거하여 "프론트엔드/백엔드" 같은 직군명이 분리되지 않도록 수정
    // 쉼표(,), 연속 공백(2개 이상), 탭(\t)만 구분자로 사용
    return s.split(/[,]| {2,}|\t/).map(v => v.trim()).filter(Boolean);
  }
  if (!raw) return "[]";
  if (Array.isArray(raw)) {
    return JSON.stringify(raw.map(x => x != null ? String(x) : "").filter(Boolean));
  }
  if (Buffer.isBuffer(raw)) {
    const s = raw.toString().trim();
    if (!s) return "[]";
    try {
      const parsed = JSON.parse(s);
      if (Array.isArray(parsed)) return JSON.stringify(parsed.map(String));
      if (parsed && typeof parsed === "object") return JSON.stringify(Object.values(parsed).map(String));
    } catch (_) { /* fallthrough */ }
    return JSON.stringify(splitTokens(s));
  }
  if (typeof raw === "string") {
    const s = raw.trim();
    if (!s) return "[]";
    if (s.startsWith("[") || s.startsWith("{")) {
      try {
        const parsed = JSON.parse(s);
        if (Array.isArray(parsed)) return JSON.stringify(parsed.map(String));
        if (parsed && typeof parsed === "object") return JSON.stringify(Object.values(parsed).map(String));
      } catch (_) { /* fallthrough */ }
    }
    return JSON.stringify(splitTokens(s));
  }
  return JSON.stringify([String(raw)]);
}

router.get("/", async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT
        ct.corp_id                        AS corpId,
        cm.business_name                  AS corpName,
        cm.address                        AS corpAdrees,
        COALESCE(cm.profile_hidden,0)     AS corpHidden,
        ci.category                       AS category,
        ci.employee                       AS corpemployee,
        ci.sales                          AS corpsales,
        ct.career                         AS careerNoPref,
        ct.gender                         AS genderNoPref,
        ct.nationality                    AS nationalityNoPref,
        ct.jobs                           AS corpJobs,
        ct.locations                      AS corpLocations,
        ct.work_types                     AS corpWorkTypes,
        ct.date                           AS workDate,
        ct.pay                            AS workPay,
        ct.period                         AS workPeriod,
        ct.age                            AS workAge,
        ct.work_positions                 AS workpositions,
        ct.work_location                  AS worklocation,
        ct.work_days                      AS workdays,
        ct.work_times                     AS worktimes,
        ct.work_holidays                  AS workholidays,
        ct.work_benefits                  AS workbenefits,
        ck.appeal_status                  AS corpAppeal,
        ck.job_experience                 AS corpExp,
        ck.mbti                           AS corpMbti,
        ck.body                           AS corpBody,
        ck.face                           AS corpFace,
        ck.height                         AS corpHeight,
        ck.smoke                          AS corpSmoke,
        ck.drunk                          AS corpDrunk,
        ck.religion                       AS corpReligion,
        ck.specialty                      AS corpSpecialty,
        cr.corp_introduce                 AS corpIntro,
        cr.corp_different                 AS corpDifferent,
        CASE WHEN f.id IS NOT NULL THEN 1 ELSE 0 END AS applied
      FROM corp_target        ct
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id
      LEFT JOIN corp_intro    cr ON cr.corp_id = ct.corp_id
      LEFT JOIN company       cm ON cm.id       = ct.corp_id
      LEFT JOIN favorites     f  ON f.corp_id   = ct.corp_id   -- ✅ 수정
      WHERE COALESCE(cm.profile_hidden,0) = 0
      ORDER BY ct.id DESC                                         -- 또는 ct.updated_at
    `);

    // presigned URL 생성 (main 우선, 나머지는 업로드 순서대로)
    const imgSQL = `
      SELECT compressed_s3_key
      FROM uploaded_images_corp
      WHERE corp_id = ?
      ORDER BY 
        CASE WHEN type = 'main' THEN 0 ELSE 1 END,
        upload_date ASC
      LIMIT 3
    `;
    for (const row of rows) {
      // 1) 이미지 3장 presigned
      const [imgRows] = await pool.query(imgSQL, [row.corpId]);
      row.corp_images = imgRows.map(img => getPresignedUrl_corp(img.compressed_s3_key));

      // 2) 프론트 호환을 위해 "모든 필드"를 JSON 배열 '문자열'로 통일
      //    (프론트는 jsonDecode(문자열)을 기대하므로 타입을 문자열로 맞춤)
      const stringListFields = [
        "corpJobs","corpLocations","corpWorkTypes",
        "workpositions","worklocation","workdays","worktimes",
        "workholidays","workbenefits",
        "corpAppeal","corpExp","corpMbti","corpBody","corpFace","corpHeight",
        "corpSmoke","corpDrunk","corpReligion","corpSpecialty",
        "workDate","workPay","workPeriod","workAge"
      ];
      for (const k of stringListFields) {
        row[k] = toJsonArrayString(row[k]);
      }
    }

    res.json({ success: true, data: rows });
  } catch (err) {
    console.error("[ERROR] 모든 기업 정보 조회 실패:", err);
    res.status(500).json({ success: false, message: "서버 오류" });
  }
});

module.exports = router;
