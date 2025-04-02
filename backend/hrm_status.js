const express = require("express");
const router = express.Router();
const pool = require("./db"); // mysql2/promise 기반 pool 사용

// 상태 변경 API
router.post("/:userId/status", async (req, res) => {
  const userId = req.params.userId;
  const { status, startDate, endDate, quitDate, companyId } = req.body;

  console.log(`[REQUEST] 상태 변경 요청 - userId: ${userId}, status: ${status} | Time: ${new Date().toISOString()}`);

  if (!userId || !status || !companyId) {
    return res.status(400).json({
      success: false,
      message: "필수 정보 누락 (userId, status, companyId)",
    });
  }

  const start = Date.now();

  try {
    // 기존 상태 있는지 확인
    const [existingRows] = await pool.query(
      `SELECT id FROM work_status WHERE user_id = ? AND company_id = ?`,
      [userId, companyId]
    );

    if (existingRows.length > 0) {
      // 상태 업데이트
      const updateQuery = `
        UPDATE work_status 
        SET status = ?, start_date = ?, end_date = ?, quit_date = ?, updated_at = NOW()
        WHERE user_id = ? AND company_id = ?
      `;
      await pool.query(updateQuery, [status, startDate, endDate, quitDate, userId, companyId]);

      console.log(`[DB] 상태 업데이트 완료`);
    } else {
      // 새로 추가
      const insertQuery = `
        INSERT INTO work_status (user_id, company_id, status, start_date, end_date, quit_date)
        VALUES (?, ?, ?, ?, ?, ?)
      `;
      await pool.query(insertQuery, [userId, companyId, status, startDate, endDate, quitDate]);

      console.log(`[DB] 상태 신규 등록 완료`);
    }

    const duration = Date.now() - start;
    console.log(`[SUCCESS] 상태 변경 처리 완료 (${duration}ms)`);

    return res.json({
      success: true,
      message: "직원 상태가 성공적으로 변경되었습니다."
    });

  } catch (err) {
    console.error("[DB ERROR] 상태 변경 중 오류 발생:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류 (상태 변경 실패)",
    });
  }
});

module.exports = router;
