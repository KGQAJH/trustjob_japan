const express = require("express");
const router = express.Router();
const pool = require("./db");
const { calculate } = require("./hrm_calculateSalary");

function calculateWorkedHours(events, breakMinutes = 0) {
  let totalMinutes = 0;

  for (const event of events) {
    if (event.start_time && event.end_time) {
      const [sh, sm] = event.start_time.split(":").map(Number);
      const [eh, em] = event.end_time.split(":").map(Number);

      const start = sh * 60 + sm;
      const end = eh * 60 + em;
      const worked = Math.max(end - start - breakMinutes, 0);

      totalMinutes += worked;
    } else {
      totalMinutes += (8 * 60) - breakMinutes;
    }
  }

  return Math.round(totalMinutes / 60);
}


router.get("/:userId", async (req, res) => {
  const { month } = req.query;
  const userId = parseInt(req.params.userId, 10);

  if (!month || isNaN(userId)) {
    return res.status(400).json({ success: false, message: "유효하지 않은 요청입니다." });
  }

  const startDate = `${month}-01`;
  const endDate = new Date(new Date(startDate).getFullYear(), new Date(startDate).getMonth() + 1, 0)
    .toISOString()
    .split("T")[0];

  try {
    // 🔍 급여 기본 정보
    const [salaryRows] = await pool.query(
      `SELECT salary_type AS type, salary_amount AS base_amount, incentive FROM employee_salary
       WHERE user_id = ? ORDER BY created_at DESC LIMIT 1`,
      [userId]
    );

    if (salaryRows.length === 0) {
      return res.status(404).json({ success: false, message: "급여 정보 없음" });
    }

    const salaryInfo = salaryRows[0];

    // 🔍 수당 정보
    const [allowanceRows] = await pool.query(
      `SELECT name, amount FROM employee_salary_allowances
       WHERE user_id = ? ORDER BY created_at DESC`,
      [userId]
    );

    let foodAllowance = 0;
    let fixedOvertime = 0;
    for (const item of allowanceRows) {
      if (item.name === "식대") foodAllowance = item.amount;
      if (item.name === "고정연장근무수당") fixedOvertime = item.amount;
    }

    // 🔍 근무 스케줄
    const [scheduleRows] = await pool.query(
      `SELECT event_date, start_time, end_time FROM hrm_events
       WHERE user_id = ? AND event_type = '일반'
       AND event_date BETWEEN ? AND ?`,
      [userId, startDate, endDate]
    );

    const [ws] = await pool.query(
      `SELECT break_minutes FROM work_status WHERE user_id = ? ORDER BY updated_at DESC LIMIT 1`,
      [userId]
    );
    
    const breakMinutes = ws[0]?.break_minutes ?? 0;
    const totalHours = calculateWorkedHours(scheduleRows, breakMinutes);
    

    // 💵 계산 실행
    const result = calculate({
      salaryType: salaryInfo.type,
      baseAmount: salaryInfo.base_amount,
      workedHours: totalHours,
      foodAllowance,
      fixedOvertime,
    });

    // 📦 응답
    return res.json({
      success: true,
      month,
      userId,
      hours: totalHours,
      details: {
        "지급": {
          "기본급": result.basePay,
          "고정연장근무수당": result.fixedOvertime,
          "식대": result.foodAllowance,
        },
        "공제": {
          "소득세": result.incomeTax,
          "주민세": result.localTax,
          "국민연금": result.pension,
          "건강 보험": result.healthInsurance,
          "고용 보험": result.employmentInsurance,
          "식대(공제)": result.foodDeduction,
          "사내식당(공제)": result.cafeteriaDeduction,
        },
        "공제 총액": result.totalDeductions,
        "실지급액": result.netPay,
      },
    });

  } catch (err) {
    console.error("[SERVER ERROR] ❌ 예외 발생:", err);
    return res.status(500).json({ success: false, message: "서버 오류 발생" });
  }
});

module.exports = router;
