const express = require("express");
const router = express.Router();
const pool = require("./db");


// 📌 캘린더 이벤트 조회 (username을 JOIN으로 가져오도록 수정)
router.get("/", async (req, res) => {
  const { companyId, month } = req.query;

  if (!companyId || !month) {
    return res.status(400).json({ success: false, message: "companyId 또는 month 누락" });
  }

  const cleanId = parseInt(companyId.replace(/\D/g, ''));
  const year = parseInt(month.split('-')[0]);
  const mon = parseInt(month.split('-')[1]);
  const startDate = `${month}-01`;
  const endDate = new Date(year, mon, 0).toISOString().slice(0, 10);

  const query = `
    SELECT 
      e.id, e.user_id, u.name AS username, e.title,
      e.event_date, e.is_all_day, e.start_time, e.end_time, e.event_type
    FROM hrm_events e
    JOIN users u ON e.user_id = u.id
    WHERE e.corp_id = ? AND e.event_date BETWEEN ? AND ?
    ORDER BY e.event_date ASC
  `;

  try {
    const [rows] = await pool.query(query, [cleanId, startDate, endDate]);
    return res.json({ success: true, events: rows });
  } catch (err) {
    console.error("❌ 조회 실패:", err.message);
    console.error("❌ 조회 실패:", err.message);
    return res.status(500).json({ success: false, message: "캘린더 조회 실패" });
  }
});


// 📌 출근 및 일반 이벤트 등록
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

  if (!cleanUserId || !cleanCompanyId || !eventDate) {
    return res.status(400).json({ success: false, message: "필수 필드 누락 또는 형식 오류" });
  }

  try {
    const [users] = await pool.query(`SELECT name FROM users WHERE id = ?`, [cleanUserId]);
    const username = users[0]?.name || '';

    const finalTitle =
      eventType === '일반'
        ? title
        : `${username} 출근${startTime && endTime ? ` (${startTime} ~ ${endTime})` : ''}`;


    const [result] = await pool.query(`
      INSERT INTO hrm_events 
      (user_id, username, corp_id, event_type, event_date, title, is_all_day, start_time, end_time)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      INSERT INTO hrm_events 
      (user_id, username, corp_id, event_type, event_date, title, is_all_day, start_time, end_time)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `, [
      cleanUserId,
      username,
      username,
      cleanCompanyId,
      eventType,
      eventDate,
      finalTitle,
      finalTitle,
      false,
      startTime || null,
      endTime || null,
    ]);

    return res.json({ success: true, message: "출근 이벤트 저장됨", eventId: result.insertId });
  } catch (err) {
    console.error("❌ 출근 이벤트 저장 실패:", err.message);
    return res.status(500).json({ success: false, message: "서버 오류" });
  }
});

// 📌 이벤트 요청 등록
// 📌 이벤트 요청 등록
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

  if (!userId || !companyId || !eventDate || !title) {
    return res.status(400).json({ success: false, message: "필수 필드 누락" });
  }

  const cleanUserId = parseInt(userId.toString().replace(/\D/g, ''));
  const cleanCompanyId = parseInt(companyId.toString().replace(/\D/g, ''));

  try {
    const [users] = await pool.query(`SELECT name FROM users WHERE id = ?`, [cleanUserId]);
    const username = users[0]?.name || '';
    const [result] = await pool.query(`
      INSERT INTO hrm_events_requests 
      (user_id, username, corp_id, event_type, event_date, title, is_all_day, start_time, end_time)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      INSERT INTO hrm_events_requests 
      (user_id, username, corp_id, event_type, event_date, title, is_all_day, start_time, end_time)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `, [
      cleanUserId,
      username,
      username,
      cleanCompanyId,
      eventType,
      eventDate,
      title,
      isAllDay,
      startTime || null,
      endTime || null,
    ]);

    return res.json({ success: true, message: "요청 저장됨", requestId: result.insertId });
    return res.json({ success: true, message: "요청 저장됨", requestId: result.insertId });
  } catch (err) {
    console.error("❌ 요청 저장 실패:", err.message);
    console.error("❌ 요청 저장 실패:", err.message);
    return res.status(500).json({ success: false, message: "서버 오류" });
  }
});

module.exports = router;
