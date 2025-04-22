const express = require('express');
const router = express.Router();
const pool = require('./db'); // ✅ DB 연결

// 직원 user id로 데이터 호출
router.get("/user/:userId/profile", async (req, res) => {
  const userId = req.params.userId;

  try {
    const [profile] = await pool.query(
      `SELECT 
        u.id AS id,
        u.name AS userName,
        u.affiliation_code AS affiliationCode,
        ws.status,
        ws.start_date AS startDate,
        ws.end_date AS endDate,
        ws.last_work_date AS quitDate,
        ws.work_start AS workStart,
        ws.work_end AS workEnd,
        ws.role,
        ws.break_minutes AS breakMinutes,

        (SELECT MIN(event_date) FROM hrm_events WHERE user_id = u.id AND event_type = '휴직') AS leaveStart,
        (SELECT MAX(event_date) FROM hrm_events WHERE user_id = u.id AND event_type = '휴직') AS leaveEnd,

        s.salary_type AS salaryType,
        s.salary_amount AS salary,
        s.incentive AS bonus,

        (SELECT amount FROM employee_salary_allowances WHERE user_id = u.id AND name = '고정연장근무수당' ORDER BY created_at DESC LIMIT 1) AS fixedOvertime,
        (SELECT amount FROM employee_salary_allowances WHERE user_id = u.id AND name = '식대' ORDER BY created_at DESC LIMIT 1) AS foodAllowance

      FROM users u
      LEFT JOIN work_status ws ON u.id = ws.user_id
      LEFT JOIN employee_salary s ON u.id = s.user_id
      WHERE u.id = ?
      LIMIT 1`,
      [userId]
    );

    if (profile.length === 0) {
      return res.status(404).json({ success: false, message: "사용자 정보 없음" });
    }

    const employee = profile[0];

    return res.json({
      success: true,
      employee,
      corpId: employee.affiliationCode,
      role: employee.role || '일반',
    });
  } catch (err) {
    console.error("[DB ERROR] 사용자 정보 조회 실패:", err);
    return res.status(500).json({ success: false, message: "서버 오류" });
  }
});

// 직원 리스트 조회 API
router.get("/:corpId/list", async (req, res) => {
  const corpId = req.params.corpId;
  console.log(`[REQUEST] 직원 조회 - corpId: ${corpId}`);

  if (!corpId || corpId === "-1") {
    return res.status(400).json({ success: false, message: "유효하지 않은 corpId" });
  }

  const connection = await pool.getConnection();
  try {
    // 🔍 숫자형 ID 또는 affiliation_code로 회사 정보 조회
    const [corpRows] = await connection.query(
      `SELECT affiliation_code FROM company WHERE id = ? OR affiliation_code = ?`,
      [corpId, corpId]
    );

    if (corpRows.length === 0) {
      return res.status(404).json({ success: false, message: "해당 회사 없음" });
    }

    const affiliationCode = corpRows[0].affiliation_code;

    // 👥 해당 회사의 직원 정보 조회
    const [users] = await connection.query(`
      SELECT 
        u.id AS id,
        u.name AS userName,

        -- work_status
        ws.status,
        ws.start_date AS startDate,
        ws.end_date AS endDate,
        ws.last_work_date AS quitDate,
        ws.work_start AS workStart,
        ws.work_end AS workEnd,
        ws.role,
        ws.break_minutes AS breakMinutes,

        -- 휴직 시작일과 종료일 (가장 오래된/최근 날짜)
        (SELECT MIN(event_date) FROM hrm_events WHERE user_id = u.id AND event_type = '휴직') AS leaveStart,
        (SELECT MAX(event_date) FROM hrm_events WHERE user_id = u.id AND event_type = '휴직') AS leaveEnd,

        -- employee_salary
        s.salary_type AS salaryType,
        s.salary_amount AS salary,
        s.incentive AS bonus,

        -- 수당 테이블에서 고정연장/식대 추출 (서브쿼리)
        (SELECT amount FROM employee_salary_allowances WHERE user_id = u.id AND name = '고정연장근무수당' ORDER BY created_at DESC LIMIT 1) AS fixedOvertime,
        (SELECT amount FROM employee_salary_allowances WHERE user_id = u.id AND name = '식대' ORDER BY created_at DESC LIMIT 1) AS foodAllowance

      FROM users u
      LEFT JOIN work_status ws ON u.id = ws.user_id
      LEFT JOIN employee_salary s ON u.id = s.user_id
      WHERE u.affiliation_code = ?
    `, [affiliationCode]);

    return res.json({ success: true, employees: users });
  } catch (err) {
    console.error("[DB ERROR] 직원 조회 실패:", err);
    return res.status(500).json({ success: false, message: "직원 조회 실패" });
  } finally {
    connection.release();
  }
});


module.exports = router;
