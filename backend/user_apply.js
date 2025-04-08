const express = require("express");
const pool = require("./db");  // MySQL2 promise pool
const router = express.Router();

// ✅ 지원 여부를 확인하는 함수 (공통으로 활용)
async function checkIfApplied(user_id, corp_id) {
  const [rows] = await pool.query(
    `SELECT COUNT(*) AS cnt FROM favorites WHERE user_id = ? AND corp_id = ?`,
    [user_id, corp_id]
  );
  return rows[0].cnt > 0;
}

// ✅ POST /user_apply/apply → favorites 테이블에 (user_id, corp_id) 추가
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

    // 이미 지원했는지 확인
    const alreadyApplied = await checkIfApplied(user_id, corp_id);
    if (alreadyApplied) {
      return res.status(409).json({
        success: false,
        alreadyApplied: true,
        message: "이미 지원(찜)된 상태입니다.",
      });
    }

    // favorites 테이블에 지원 기록 추가
    const insertQuery = `INSERT INTO favorites (user_id, corp_id) VALUES (?, ?)`;
    const [result] = await pool.query(insertQuery, [user_id, corp_id]);
    console.log("[DB] favorites INSERT result:", result);

    // 🔔 기업에게 알림 전송 (corp_notifications 테이블)
    const alarmQuery = `
      INSERT INTO corp_notifications (corp_id, user_id, message)
      VALUES (?, ?, ?)
    `;
    const message = `유저 ${user_id}가 귀사에 지원했습니다.`;
    await pool.query(alarmQuery, [corp_id, user_id, message]);
    console.log("[알람 전송 완료] corp_id:", corp_id, "user_id:", user_id);

    return res.json({
      success: true,
      message: "지원(찜) 완료 + 알람 전송",
      data: { id: result.insertId, user_id, corp_id },
    });
  } catch (err) {
    console.error("❌ [ERROR] /user_apply/apply:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류 (user_apply/apply)",
    });
  }
});

// ✅ DELETE /user_apply/apply → favorites 테이블에서 (user_id, corp_id) 삭제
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

// ✅ GET /user_apply/check → 특정 유저가 해당 기업에 지원했는지 여부 반환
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

    const applied = await checkIfApplied(user_id, corp_id);

    return res.json({ success: true, applied });
  } catch (err) {
    console.error("❌ [ERROR] /user_apply/check:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류 (user_apply/check)",
    });
  }
});

module.exports = router;
