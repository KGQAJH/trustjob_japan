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

  // ✅ 배열 → CSV 문자열 변환 (JSON 형태 방지)
  function normalizeJsonInput(val) {
    if (typeof val === "string") return val;
    if (Array.isArray(val)) {
      // ✅ 배열을 쉼표로 구분된 문자열로 변환 (JSON.stringify 대신)
      return val.length > 0
        ? val.map(v => String(v).trim()).filter(v => v !== "").join(",")
        : "";
    }
    return ""; // fallback
  }

  function safeText(value) {
    return value !== undefined && value !== null ? value : "";
  }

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

    // ======= [2] 학력 =======
    if (educationList && educationList.length > 0) {
      const validEducationList = educationList.filter(
        edu => edu.level && edu.state && edu.school_name && edu.duration
      );

      if (validEducationList.length > 0) {
        await conn.query("DELETE FROM user_education WHERE user_id = ?", [userId]);

        for (const edu of validEducationList) {
          await conn.query(
            `INSERT INTO user_education (user_id, level, state, school_name, duration) VALUES (?, ?, ?, ?, ?)`,
            [userId, edu.level, edu.state, edu.school_name, edu.duration]
          );
        }
      } else {
        console.warn("[SKIP] 유효한 학력 정보가 없어 기존 데이터를 유지합니다.");
      }
    }

    // ======= [3] 경력 =======
    if (careerList !== undefined) {
      // 빈 배열이어도 경력 삭제를 위해 처리
      if (Array.isArray(careerList)) {
        console.log("[CAREER] 경력 처리 시작 (개수: " + careerList.length + ")");

        if (careerList.length > 3) {
          return res.status(400).json({ success: false, message: "경력은 최대 3개까지만 등록 가능합니다." });
        }

        // 기존 경력 삭제
        await conn.query("DELETE FROM user_career WHERE user_id = ?", [userId]);
        console.log("[CAREER] 기존 경력 삭제 완료");

        // 경력이 있으면 재삽입
        if (careerList.length > 0) {
          for (const career of careerList) {
            console.log("[CAREER] 삽입 시도:", career);

            if (!career.company || !career.task || !career.duration) {
              console.warn("[SKIP] 필수 필드 누락 →", career);
              continue;
            }

            try {
              await conn.query(
                `INSERT INTO user_career (user_id, company, task, duration) VALUES (?, ?, ?, ?)`,
                [userId, career.company, career.task, career.duration]
              );
              console.log("[CAREER] 삽입 성공:", career);
            } catch (err) {
              console.error("[CAREER] 삽입 실패:", err);
            }
          }
        } else {
          console.log("[CAREER] 빈 배열 → 모든 경력 삭제 완료");
        }
      }
    }

    // ======= [4] 채용조건 =======
    if (jobPreferences) {
      const [jobRows] = await conn.query("SELECT id FROM job_preferences WHERE user_id = ?", [userId]);

      const workTypes = normalizeJsonInput(jobPreferences.work_types);
      const locations = normalizeJsonInput(jobPreferences.locations);
      const jobs = normalizeJsonInput(jobPreferences.jobs);
      const period = jobPreferences.period ?? "";
      const date = jobPreferences.date ?? "";
      const pay = jobPreferences.pay ?? "";

      if (jobRows.length > 0) {
        await conn.query(
          `UPDATE job_preferences SET work_types=?, locations=?, jobs=?, period=?, date=?, pay=? WHERE user_id=?`,
          [workTypes, locations, jobs, period, date, pay, userId]
        );
      } else {
        await conn.query(
          `INSERT INTO job_preferences (user_id, work_types, locations, jobs, period, date, pay) VALUES (?, ?, ?, ?, ?, ?, ?)`,
          [userId, workTypes, locations, jobs, period, date, pay]
        );
      }
    }

    // ======= [5] 키워드 =======
    if (keywords) {
      console.log("[KEYWORDS] 받은 값:", keywords);

      const [keywordRows] = await conn.query("SELECT id FROM user_keywords WHERE user_id = ?", [userId]);

      const jobExpLog = normalizeJsonInput(keywords.job_experience);
      const mbtiLog = normalizeJsonInput(keywords.mbti);
      const appealLog = normalizeJsonInput(keywords.appeal_status);
      const introLog = safeText(keywords.self_intro);
      const introLog2 = safeText(keywords.self_intro2);

      const introLog3 = safeText(keywords.self_intro3);

      const height = keywords.height ?? "";
      const body = keywords.body ?? "";
      const face = keywords.face ?? "";

      console.log("[KEYWORDS] UPDATE 시도 값:", { jobExpLog, mbtiLog, appealLog, introLog });

      const [updateResult] = await conn.query(
        `UPDATE user_keywords SET job_experience=?, mbti=?, appeal_status=?, self_intro=?, self_intro2=?, self_intro3=?, height=?, body=?, face=? WHERE user_id=?`,
        [jobExpLog, mbtiLog, appealLog, introLog, introLog2, introLog3, height, body, face, userId]
      );

      if (updateResult.affectedRows === 0) {
        console.log("[KEYWORDS] INSERT 실행");

        await conn.query(
          `INSERT INTO user_keywords (user_id, job_experience, mbti, appeal_status, self_intro, self_intro2, self_intro3, height, body, face) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
          [jobExpLog, mbtiLog, appealLog, introLog, introLog2, introLog3, height, body, face, userId]
        );
      } else {
        console.log("[KEYWORDS] UPDATE 완료");
      }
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
