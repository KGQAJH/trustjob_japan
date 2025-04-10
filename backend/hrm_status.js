const express = require("express");
const router = express.Router();
const pool = require("./db"); // mysql2/promise 기반 pool 사용

// 상태 변경 API
router.post("/:userId/status", async (req, res) => {
  const userId = req.params.userId;
  const {
    companyId, status, startDate, endDate,
    workStartTime, workEndTime, role, breakTime = 0
  } = req.body;

  console.log("[POST] /hrm/status/:userId/status 요청 도착 ✅");
  console.log("요청 데이터:", { userId, companyId, status, startDate, endDate, workStartTime, workEndTime, role });

  if (!userId || !companyId || !status || !workStartTime || !workEndTime) {
    return res.status(400).json({ success: false, message: "필수 정보 누락" });
  }

  try {
    const [existing] = await pool.query(
      `SELECT id FROM work_status WHERE user_id = ? AND corp_id = ?`,
      [userId, companyId]
    );

    if (existing.length > 0) {
      console.log("🔁 기존 정보가 있어 UPDATE 실행");
      await pool.query(`
        UPDATE work_status SET 
        status = ?, start_date = ?, end_date = ?, 
        work_start = ?, work_end = ?, role = ?, break_minutes = ?, updated_at = NOW()
        WHERE user_id = ? AND corp_id = ?
      `, [status, startDate, endDate, workStartTime, workEndTime, role, userId, companyId, breakTime]);
    } else {
      console.log("🆕 신규 정보로 INSERT 실행");
      await pool.query(`
        INSERT INTO work_status 
        (user_id, corp_id, status, start_date, end_date, work_start, work_end, role, break_minutes)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      `, [userId, companyId, status, startDate, endDate, workStartTime, workEndTime, role, breakTime]);
    }

    console.log("✅ 상태 저장 완료");
    res.json({ success: true, message: "상태 저장 완료" });
  } catch (err) {
    console.error("❌ 상태 저장 중 오류:", err);
    res.status(500).json({ success: false, message: "서버 오류" });
  }
});

module.exports = router;
