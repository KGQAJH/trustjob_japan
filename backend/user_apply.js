const express = require("express");
const pool = require("./db");  // MySQL2 promise pool
const router = express.Router();

// POST /user_apply/apply → favorites 테이블에 (user_id, corp_id) 추가
router.post("/apply", async (req, res) => {
  try {
    const { user_id, corp_id } = req.body;
    console.log("[POST /user_apply/apply]", user_id, corp_id);

    if (!user_id || !corp_id) {
      return res.status(400).json({
        success: false,
        message: "user_id, corp_id가 필요합니다.",
      });
    }

    const insertQuery = `INSERT INTO favorites (user_id, corp_id) VALUES (?, ?)`;
    const [result] = await pool.query(insertQuery, [user_id, corp_id]);
    console.log("[DB] favorites INSERT result:", result);

    return res.json({
      success: true,
      message: "지원(찜) 완료",
      data: { id: result.insertId, user_id, corp_id },
    });
  } catch (err) {
    console.error("❌ [ERROR] /user_apply/apply:", err);

    // 중복 키(1062) 처리
    if (err.code === "ER_DUP_ENTRY") {
      return res.status(409).json({
        success: false,
        message: "이미 지원(찜)된 상태입니다.",
      });
    }

    return res.status(500).json({
      success: false,
      message: "서버 오류 (user_apply/apply)",
    });
  }
});

// DELETE /user_apply/apply → favorites 테이블에서 (user_id, corp_id) 삭제
router.delete("/apply", async (req, res) => {
  try {
    const { user_id, corp_id } = req.body;
    console.log("[DELETE /user_apply/apply]", user_id, corp_id);

    if (!user_id || !corp_id) {
      return res.status(400).json({
        success: false,
        message: "user_id, corp_id가 필요합니다.",
      });
    }

    const deleteQuery = `
      DELETE FROM favorites
      WHERE user_id = ? AND corp_id = ?
    `;
    const [result] = await pool.query(deleteQuery, [user_id, corp_id]);
    console.log("[DB] favorites DELETE result:", result);

    if (result.affectedRows > 0) {
      return res.json({
        success: true,
        message: "지원 취소(삭제) 완료",
      });
    } else {
      return res.status(404).json({
        success: false,
        message: "해당 (user_id, corp_id) 레코드가 없습니다.",
      });
    }
  } catch (err) {
    console.error("❌ [ERROR] DELETE /user_apply/apply:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류 (user_apply/apply DELETE)",
    });
  }
});

// user_apply.js (Express)
router.get("/check", async (req, res) => {
  try {
    const { user_id, corp_id } = req.query;
    console.log("[GET /user_apply/check]", user_id, corp_id);

    if (!user_id || !corp_id) {
      return res.status(400).json({
        success: false,
        message: "user_id, corp_id가 필요합니다.",
      });
    }

    const query = `
      SELECT COUNT(*) AS cnt
      FROM favorites
      WHERE user_id = ? AND corp_id = ?
    `;
    const [rows] = await pool.query(query, [user_id, corp_id]);
    const count = rows[0].cnt;

    if (count > 0) {
      // 이미 지원(찜)됨
      return res.json({ success: true, applied: true });
    } else {
      // 아직 지원 X
      return res.json({ success: true, applied: false });
    }
  } catch (err) {
    console.error("❌ [ERROR] /user_apply/check:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류 (user_apply/check)",
    });
  }
});


module.exports = router;
