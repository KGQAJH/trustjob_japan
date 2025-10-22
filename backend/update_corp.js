const express = require("express");
const pool = require("./db");
const router = express.Router();

router.post("/:id", async (req, res) => {
  const companyId = Number(req.params.id);
  const {
    username,
    password,
    business_name,
    business_number,
    companyphonenumber,
    address,
    detailed_address,
    representative_name,
    intro,
    job_preferences,
    user_keywords,
  } = req.body;

  if (!companyId) {
    return res.status(400).json({ success: false, message: "유효한 ID가 없습니다." });
  }

  const conn = await pool.getConnection();

  try {
    await conn.beginTransaction();

    // ✅ 유틸 함수
    const safeText = (v) => (v !== undefined && v !== null ? String(v) : "");
    // ✅ 배열 → CSV 문자열 변환 (JSON 형태 방지)
    const safeJson = (v) => {
      if (v === undefined || v === null) return null;
      if (Array.isArray(v)) {
        // ✅ 배열을 쉼표로 구분된 문자열로 변환 (JSON.stringify 대신)
        return v.length > 0
          ? v.map(x => String(x).trim()).filter(x => x !== "").join(",")
          : null;
      }
      return String(v);
    };

    // ✅ 기본 회사 정보 업데이트
    const updateFields = [];
    const updateValues = [];

    function addUpdateField(column, value) {
      if (value !== undefined && value !== null && value !== "") {
        updateFields.push(`${column} = ?`);
        updateValues.push(value);
      }
    }

    addUpdateField("username", username);
    addUpdateField("password", password);
    addUpdateField("business_name", business_name);
    addUpdateField("business_number", business_number);
    addUpdateField("companyphonenumber", companyphonenumber);
    addUpdateField("address", address);
    addUpdateField("detailed_address", detailed_address);
    addUpdateField("representative_name", representative_name);

    if (updateFields.length > 0) {
      const query = `
        UPDATE company
        SET ${updateFields.join(", ")}
        WHERE id = ?
      `;
      updateValues.push(companyId);
      await conn.query(query, updateValues);
    }

    // ✅ corp_intro 저장
    if (intro) {
      await conn.query(
        `REPLACE INTO corp_intro (corp_id, corp_introduce, corp_different)
         VALUES (?, ?, ?)`,
        [companyId, safeText(intro.corp_introduce), safeText(intro.corp_different)]
      );
    }

    // ✅ corp_target 저장 (채용 조건)
    if (job_preferences) {
      await conn.query(
        `REPLACE INTO corp_target (
          corp_id, selected_work_types, selected_locations, selected_jobs,
          work_period, work_date, work_pay,
          gender_no_pref, career_no_pref, nationality_no_pref, worker_age
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          companyId,
          safeJson(job_preferences.selected_work_types),
          safeJson(job_preferences.selected_locations),
          safeJson(job_preferences.selected_jobs),
          safeText(job_preferences.work_period),
          safeText(job_preferences.work_date),
          safeText(job_preferences.work_pay),
          Number(job_preferences.gender_no_pref ?? 2),
          Number(job_preferences.career_no_pref ?? 2),
          Number(job_preferences.nationality_no_pref ?? 2),
          job_preferences.worker_age !== "" ? safeText(job_preferences.worker_age) : null
        ]
      );
    }

    // ✅ corp_keywords 저장
    if (user_keywords) {
      await conn.query(
        `REPLACE INTO corp_keywords (
          corp_id, job_experience, mbti, appeal_status, self_intro
        ) VALUES (?, ?, ?, ?, ?)`,
        [
          companyId,
          safeJson(user_keywords.job_experience),
          safeJson(user_keywords.mbti),
          safeJson(user_keywords.appeal_status),
          safeText(user_keywords.self_intro)
        ]
      );
    }

    await conn.commit();
    return res.json({ success: true, message: "기업 정보가 성공적으로 업데이트되었습니다." });

  } catch (err) {
    await conn.rollback();
    console.error("❌ DB 저장 실패:", err);
    return res.status(500).json({ success: false, message: "서버 오류" });
  } finally {
    conn.release();
  }
});

module.exports = router;
