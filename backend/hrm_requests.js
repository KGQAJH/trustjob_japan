const express = require("express");
const router = express.Router();
const pool = require("./db");

// 요청 등록
router.post("/", async (req, res) => {
  const { userId, companyId, type, reason } = req.body;

  console.log(`[REQUEST] 휴가/휴직 요청 - userId: ${userId}, type: ${type}`);

  if (!userId || !companyId || !type) {
    return res.status(400).json({ success: false, message: "필수 항목 누락" });
  }

  try {
    await pool.query(`
      INSERT INTO vacation_requests (user_id, company_id, type, reason)
      VALUES (?, ?, ?, ?)
    `, [userId, companyId, type, reason || null]);

    console.log(`[DB] 요청 등록 완료`);
    return res.json({ success: true, message: "요청이 등록되었습니다." });
  } catch (err) {
    console.error("[DB ERROR] 요청 등록 실패:", err);
    return res.status(500).json({ success: false, message: "요청 등록 실패" });
  }
});

// 요청 목록 조회
router.get("/", async (req, res) => {
  const { companyId } = req.query;

  if (!companyId) {
    return res.status(400).json({ success: false, message: "companyId 누락" });
  }

  try {
    const [rows] = await pool.query(`
      SELECT vr.*, u.name AS user_name
      FROM vacation_requests vr
      JOIN users u ON vr.user_id = u.id
      WHERE vr.company_id = ?
      ORDER BY vr.requested_at DESC
    `, [companyId]);

    return res.json({ success: true, requests: rows });
  } catch (err) {
    console.error("[DB ERROR] 요청 목록 조회 실패:", err);
    return res.status(500).json({ success: false, message: "조회 실패" });
  }
});

// 요청 승인
router.post("/:id/approve", async (req, res) => {
  const requestId = req.params.id;
  const adminId = req.body.adminId || null;

  try {
    await pool.query(`
      UPDATE vacation_requests
      SET status = '승인', processed_at = NOW(), processed_by = ?
      WHERE id = ?
    `, [adminId, requestId]);

    return res.json({ success: true, message: "요청이 승인되었습니다." });
  } catch (err) {
    console.error("[DB ERROR] 승인 처리 실패:", err);
    return res.status(500).json({ success: false, message: "승인 실패" });
  }
});

// 요청 반려
router.post("/:id/reject", async (req, res) => {
  const requestId = req.params.id;
  const adminId = req.body.adminId || null;

  try {
    await pool.query(`
      UPDATE vacation_requests
      SET status = '반려', processed_at = NOW(), processed_by = ?
      WHERE id = ?
    `, [adminId, requestId]);

    return res.json({ success: true, message: "요청이 반려되었습니다." });
  } catch (err) {
    console.error("[DB ERROR] 반려 처리 실패:", err);
    return res.status(500).json({ success: false, message: "반려 실패" });
  }
});

module.exports = router;
