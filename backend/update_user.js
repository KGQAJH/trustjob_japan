const express = require("express");
const pool = require("./db");
const router = express.Router();

router.post("/:id", async (req, res) => {
  const userId = Number(req.params.id);
  const {
    username,
    password,
    name,
    birthdate,
    phone,
    address,
    detailed_address,
    gender,
    nationality,
    educationList,
    careerList,
    jobPreferences,
    keywords
  } = req.body;

  if (!userId) {
    return res.status(400).json({ success: false, message: "유효한 ID가 없습니다." });
  }

  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();

    // ======= [1] 기본 정보 업데이트 =======
    const updateFields = [];
    const updateValues = [];

    function addUpdateField(column, value) {
      if (value !== undefined && value !== null && value !== '') {
        updateFields.push(`${column} = ?`);
        updateValues.push(value);
      }
    }

    addUpdateField("username", username);
    addUpdateField("password", password);
    addUpdateField("name", name);
    addUpdateField("birthdate", birthdate);
    addUpdateField("phone", phone);
    addUpdateField("address", address);
    addUpdateField("detailed_address", detailed_address);
    addUpdateField("gender", gender);
    addUpdateField("nationality", nationality);

    if (updateFields.length > 0) {
      const query = `
        UPDATE users
        SET ${updateFields.join(", ")}
        WHERE id = ?
      `;
      updateValues.push(userId);
      await conn.query(query, updateValues);
    }

    // ======= [2] 학력 → 전부 삭제 후 다시 삽입 =======
    await conn.query("DELETE FROM user_education WHERE user_id = ?", [userId]);
    for (const edu of educationList ?? []) {
      await conn.query(
        `INSERT INTO user_education (user_id, level, state, school_name, duration) VALUES (?, ?, ?, ?, ?)`,
        [userId, edu.level, edu.state, edu.school_name, edu.duration]
      );
    }

    // ======= [3] 경력 → 전부 삭제 후 다시 삽입 =======
    await conn.query("DELETE FROM user_career WHERE user_id = ?", [userId]);
    for (const career of careerList ?? []) {
      await conn.query(
        `INSERT INTO user_career (user_id, company, task, duration) VALUES (?, ?, ?, ?)`,
        [userId, career.company, career.task, career.duration]
      );
    }

    // ======= [4] 채용조건 → 있으면 UPDATE, 없으면 INSERT =======
    const [jobRows] = await conn.query("SELECT id FROM job_preferences WHERE user_id = ?", [userId]);
    if (jobRows.length > 0) {
      await conn.query(
        `UPDATE job_preferences SET work_types=?, locations=?, jobs=?, period=?, date=?, pay=? WHERE user_id=?`,
        [jobPreferences.work_types, jobPreferences.locations, jobPreferences.jobs, jobPreferences.period, jobPreferences.date, jobPreferences.pay, userId]
      );
    } else {
      await conn.query(
        `INSERT INTO job_preferences (user_id, work_types, locations, jobs, period, date, pay) VALUES (?, ?, ?, ?, ?, ?, ?)`,
        [userId, jobPreferences.work_types, jobPreferences.locations, jobPreferences.jobs, jobPreferences.period, jobPreferences.date, jobPreferences.pay]
      );
    }

    // ======= [5] 키워드 → 있으면 UPDATE, 없으면 INSERT =======
    const [keywordRows] = await conn.query("SELECT id FROM user_keywords WHERE user_id = ?", [userId]);
    if (keywordRows.length > 0) {
      await conn.query(
        `UPDATE user_keywords SET job_experience=?, mbti=?, appeal_status=?, self_intro=? WHERE user_id=?`,
        [keywords.job_experience, keywords.mbti, keywords.appeal_status, keywords.self_intro, userId]
      );
    } else {
      await conn.query(
        `INSERT INTO user_keywords (user_id, job_experience, mbti, appeal_status, self_intro) VALUES (?, ?, ?, ?, ?)`,
        [userId, keywords.job_experience, keywords.mbti, keywords.appeal_status, keywords.self_intro]
      );
    }

    await conn.commit();
    res.json({ success: true, message: "유저 전체 정보가 성공적으로 업데이트되었습니다." });
  } catch (err) {
    console.error(err);
    await conn.rollback();
    res.status(500).json({ success: false, message: "서버 오류" });
  } finally {
    conn.release();
  }
});

module.exports = router;
