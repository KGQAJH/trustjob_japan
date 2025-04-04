const express = require("express");
const router = express.Router();
const pool = require("./db");

// 캘린더 이벤트 조회
router.get("/", async (req, res) => {
  const { companyId, month } = req.query;

  if (!companyId || !month) {
    return res.status(400).json({ success: false, message: "companyId 또는 month 누락" });
  }

  const cleanId = parseInt(companyId.replace(/\D/g, ''));
  const year = parseInt(month.split('-')[0]);
  const mon = parseInt(month.split('-')[1]);
  const startDate = `${month}-01`;
  const endDate = new Date(year, mon, 0).toISOString().slice(0, 10); // ex) 2025-04-30

  const query = `
    SELECT id, user_id, title, event_date, is_all_day, start_time, end_time, event_type
    FROM hrm_events
    WHERE corp_id = ? AND event_date BETWEEN ? AND ?
    ORDER BY event_date ASC
  `;

  try {
    console.log(`[REQUEST] 캘린더 조회 - companyId: ${companyId}, cleanId: ${cleanId}, month: ${month}`);
    console.log(`[DATE RANGE] ${startDate} ~ ${endDate}`);
    const [rows] = await pool.query(query, [cleanId, startDate, endDate]);
    console.log(`[DB RESULT] 조회된 이벤트 수: ${rows.length}`);
    return res.json({ success: true, events: rows });
  } catch (err) {
    console.error("[DB ERROR] 캘린더 조회 오류:", err.message);
    return res.status(500).json({ success: false, message: "캘린더 조회 실패" });
  }
});



module.exports = router;
