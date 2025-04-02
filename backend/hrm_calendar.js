const express = require("express");
const router = express.Router();
const pool = require("./db");

// 캘린더 이벤트 조회
router.get("/", async (req, res) => {
  const { companyId, month } = req.query;

  console.log(`[REQUEST] 캘린더 조회 - companyId: ${companyId}, month: ${month}`);

  if (!companyId || !month) {
    return res.status(400).json({ success: false, message: "companyId 또는 month 누락" });
  }

  const startDate = `${month}-01`;
  const endDate = `${month}-31`;

  const query = `
    SELECT id, user_id, title, date, is_all_day, start_time, end_time, type
    FROM work_events
    WHERE company_id = ? AND date BETWEEN ? AND ?
    ORDER BY date ASC
  `;

  try {
    const [rows] = await pool.query(query, [companyId, startDate, endDate]);
    console.log(`[DB RESULT] 조회된 이벤트 수: ${rows.length}`);

    return res.json({ success: true, events: rows });
  } catch (err) {
    console.error("[DB ERROR] 캘린더 조회 오류:", err);
    return res.status(500).json({ success: false, message: "캘린더 조회 실패" });
  }
});

// 캘린더 이벤트 등록
router.post("/", async (req, res) => {
    const { userId, companyId, title, date, isAllDay, startTime, endTime, type } = req.body;
  
    console.log(`[REQUEST] 이벤트 등록 - ${JSON.stringify(req.body)}`);
  
    if (!userId || !companyId || !title || !date) {
      return res.status(400).json({ success: false, message: "필수 항목 누락" });
    }
  
    const query = `
      INSERT INTO work_events 
      (user_id, company_id, title, date, is_all_day, start_time, end_time, type)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    `;
  
    try {
      await pool.query(query, [
        userId,
        companyId,
        title,
        date,
        isAllDay ?? true,
        isAllDay ? null : startTime,
        isAllDay ? null : endTime,
        type || '일반'
      ]);
  
      console.log(`[DB] 이벤트 등록 성공`);
      return res.json({ success: true, message: "이벤트가 등록되었습니다." });
    } catch (err) {
      console.error("[DB ERROR] 이벤트 등록 오류:", err);
      return res.status(500).json({ success: false, message: "이벤트 등록 실패" });
    }
  });

  module.exports = router;

  