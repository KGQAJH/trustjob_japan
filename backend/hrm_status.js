// hrm_status.js
const express = require("express");
const router = express.Router();
const pool = require("./db");

router.post("/:userId/status", async (req, res) => {
  const userId = req.params.userId;
  const {
    companyId, status, startDate, endDate,
    workStartTime, workEndTime, role, breakTime = 0
  } = req.body;

  if (!userId || !companyId || !status || !workStartTime || !workEndTime) {
    return res.status(400).json({ success: false, message: "필수 정보 누락" });
  }

  try {
    const [existing] = await pool.query(
      `SELECT id FROM work_status WHERE user_id = ? AND corp_id = ?`,
      [userId, companyId]
    );

    if (existing.length > 0) {
      // UPDATE: 파라미터 순서를 breakTime → userId → companyId 로 조정
      await pool.query(`
        UPDATE work_status SET 
          status = ?, start_date = ?, end_date = ?, 
          work_start = ?, work_end = ?, role = ?, break_minutes = ?, updated_at = NOW()
        WHERE user_id = ? AND corp_id = ?
      `, [
        status,
        startDate,
        endDate,
        workStartTime,
        workEndTime,
        role,
        breakTime,    // ← 7번째
        userId,       // ← 8번째
        companyId     // ← 9번째
      ]);
    } else {
      await pool.query(`
        INSERT INTO work_status 
          (user_id, corp_id, status, start_date, end_date, work_start, work_end, role, break_minutes)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      `, [
        userId,
        companyId,
        status,
        startDate,
        endDate,
        workStartTime,
        workEndTime,
        role,
        breakTime
      ]);
    }

    return res.json({ success: true, message: "상태 저장 완료" });
  } catch (err) {
    console.error("❌ 상태 저장 중 오류:", err);
    return res.status(500).json({ success: false, message: "서버 오류" });
  }
});

module.exports = router;
