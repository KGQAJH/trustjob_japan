const express = require("express");
const router = express.Router();
const pool = require("./db");

// ✅ 요청 목록 조회
router.get("/", async (req, res) => {
  const { companyId } = req.query;

  if (!companyId) {
    return res.status(400).json({ success: false, message: "companyId 누락" });
  }

  try {
    const [rows] = await pool.query(
      `SELECT * FROM hrm_events_requests WHERE corp_id = ? AND status IS NULL ORDER BY event_date ASC`,
      [companyId]
    );
    return res.json({ success: true, requests: rows });
  } catch (err) {
    console.error("❌ 요청 목록 조회 실패:", err.message);
    return res.status(500).json({ success: false, message: "서버 오류" });
  }
});

// ✅ 요청 승인
router.post("/approve", async (req, res) => {
  const { requestId } = req.body;

  if (!requestId) {
    return res.status(400).json({ success: false, message: "requestId 누락" });
  }

  try {
    const [reqRows] = await pool.query(`SELECT * FROM hrm_event_requests WHERE id = ?`, [requestId]);
    if (reqRows.length === 0) return res.status(404).json({ success: false, message: "요청 없음" });

    const reqData = reqRows[0];

    // 1. 이벤트 정식 등록
    await pool.query(`
      INSERT INTO hrm_events (user_id, corp_id, event_type, event_date, title, is_all_day, start_time, end_time)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    `, [
      reqData.user_id,
      reqData.corp_id,
      reqData.event_type,
      reqData.event_date,
      reqData.title,
      reqData.is_all_day,
      reqData.start_time,
      reqData.end_time
    ]);

    // 2. 요청 삭제
    await pool.query(`DELETE FROM hrm_events_requests WHERE id = ?`, [requestId]);

    return res.json({ success: true, message: "요청 승인 완료" });
  } catch (err) {
    console.error("❌ 요청 승인 실패:", err.message);
    return res.status(500).json({ success: false, message: "서버 오류" });
  }
});

// ✅ 요청 거절
router.post("/reject", async (req, res) => {
  const { requestId } = req.body;

  if (!requestId) {
    return res.status(400).json({ success: false, message: "requestId 누락" });
  }

  try {
    await pool.query(`UPDATE hrm_events_requests SET status = 'rejected' WHERE id = ?`, [requestId]);
    return res.json({ success: true, message: "요청 거절 완료" });
  } catch (err) {
    console.error("❌ 요청 거절 실패:", err.message);
    return res.status(500).json({ success: false, message: "서버 오류" });
  }
});

module.exports = router;
