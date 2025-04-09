const express = require("express");
const router = express.Router();
const pool = require("./db");
const { calculate } = require("./hrm_calculateSalary");

// ✅ 시:분 단위로 근무 시간 계산하는 함수
function calculateWorkedHours(events) {
  let totalMinutes = 0;

  for (const event of events) {
    if (event.start_time && event.end_time) {
      const [sh, sm] = event.start_time.split(":").map(Number);
      const [eh, em] = event.end_time.split(":").map(Number);

      const start = sh * 60 + sm;
      const end = eh * 60 + em;

      if (end > start) {
        totalMinutes += (end - start);
      } else {
        console.warn(`[WARN] 잘못된 시간 범위: ${event.start_time} ~ ${event.end_time}`);
      }
    } else {
      totalMinutes += 8 * 60; // 기본 8시간
    }
  }

  return Math.round(totalMinutes / 60);
}

router.get("/:userId", async (req, res) => {
  const { month } = req.query;
  const userId = parseInt(req.params.userId, 10);

  if (!month || isNaN(userId)) {
    console.warn("[WARN] 유효하지 않은 요청 파라미터:", { month, userId });
    return res.status(400).json({ success: false, message: "유효하지 않은 요청입니다." });
  }

  console.log(`[QUERY] 📆 ${month} 월 임금 정보 조회 요청 - userId: ${userId}`);

  const startDate = `${month}-01`;
  const endDate = new Date(
    new Date(startDate).getFullYear(),
    new Date(startDate).getMonth() + 1,
    0
  ).toISOString().split("T")[0];

  try {
    console.log("[REQUEST] 📡 임금 상세 조회 시도:", { userId, month });

    // 🔍 급여 정보 조회
    const [rows] = await pool.query(
      `
      SELECT salary_type AS type, salary_amount AS base_amount, incentive
      FROM employee_salary
      WHERE user_id = ?
      ORDER BY created_at DESC
      LIMIT 1
    `,
      [userId]
    );

    console.log("[DEBUG] ✅ 급여 조회 결과:", rows);

    if (!Array.isArray(rows) || rows.length === 0) {
      console.warn("[WARN] ❌ 급여 정보 없음 - user_id:", userId);
      return res.status(404).json({ success: false, message: "급여 정보 없음" });
    }

    const salaryInfo = rows[0];
    console.log("[DEBUG] 👉 최종 급여 정보:", salaryInfo);

    // 🔍 스케줄 조회
    const [scheduleRows] = await pool.query(
      `
      SELECT event_date, start_time, end_time
      FROM hrm_events
      WHERE user_id = ?
        AND event_type = '일반'
        AND event_date BETWEEN ? AND ?
      `,
      [userId, startDate, endDate]
    );

    console.log("[DEBUG] 📅 스케줄 조회 결과:", scheduleRows.length, "건");

    // ⏱ 근무 시간 계산 (시:분 단위 반영)
    const totalHours = calculateWorkedHours(scheduleRows);
    console.log("[DEBUG] ⏱ 총 근무 시간 계산 완료:", totalHours, "시간");

    // 💵 임금 계산 실행
    const result = calculate({
      salaryType: salaryInfo.type,
      baseAmount: salaryInfo.base_amount,
      workedHours: totalHours,
      foodAllowance: 100000,
      fixedOvertime: 200000,
    });

    console.log("[DEBUG] 💰 계산 결과:", result);

    // 📦 응답 반환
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
