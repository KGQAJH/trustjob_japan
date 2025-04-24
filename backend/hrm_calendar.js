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

// 출근 이벤트 등록
router.post("/", async (req, res) => {
  const {
    userId,
    companyId,
    eventType = '출근',
    eventDate,
    title,
    startTime,
    endTime
  } = req.body;

  const cleanCompanyId = parseInt(companyId.toString().replace(/\D/g, ''));
  const cleanUserId = parseInt(userId.toString().replace(/\D/g, ''));

  if (!cleanUserId || !cleanCompanyId || !eventDate || !title) {
    return res.status(400).json({ success: false, message: "필수 필드 누락 또는 형식 오류" });
  }

  try {
    const [result] = await pool.query(`
      INSERT INTO hrm_events (user_id, corp_id, event_type, event_date, title, is_all_day, start_time, end_time)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    `, [
      cleanUserId,
      cleanCompanyId,
      eventType,
      eventDate,
      title,
      false,
      startTime || null,
      endTime || null,
    ]);

    console.log("✅ 출근 이벤트 저장 완료:", result.insertId);
    return res.json({ success: true, message: "출근 이벤트 저장됨", eventId: result.insertId });
  } catch (err) {
    console.error("❌ 출근 이벤트 저장 실패:", err.message);
    return res.status(500).json({ success: false, message: "서버 오류" });
  }
});


// ✅ 이벤트 요청 등록 API
router.post("/request", async (req, res) => {
  const {
    userId,
    companyId,
    eventType = '일반',
    eventDate,
    title,
    startTime,
    endTime,
    isAllDay = false,
  } = req.body;

  // 값 검증
  if (!userId || !companyId || !eventDate || !title) {
    return res.status(400).json({ success: false, message: "필수 필드 누락" });
  }

  const cleanUserId = parseInt(userId.toString().replace(/\D/g, ''));
  const cleanCompanyId = parseInt(companyId.toString().replace(/\D/g, ''));

  try {
    const [result] = await pool.query(`
      INSERT INTO hrm_events_requests (user_id, corp_id, event_type, event_date, title, is_all_day, start_time, end_time)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    `, [
      cleanUserId,
      cleanCompanyId,
      eventType,
      eventDate,
      title,
      isAllDay,
      startTime || null,
      endTime || null,
    ]);

    console.log("✅ 이벤트 요청 저장 완료:", result.insertId);
    return res.json({ success: true, message: "이벤트 요청 저장됨", requestId: result.insertId });
  } catch (err) {
    console.error("❌ 이벤트 요청 저장 실패:", err.message);
    return res.status(500).json({ success: false, message: "서버 오류" });
  }
});

module.exports = router;
