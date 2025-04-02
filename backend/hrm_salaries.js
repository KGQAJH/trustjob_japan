const express = require("express");
const router = express.Router();
const pool = require("./db");

// 임금 조회
router.get("/:userId", async (req, res) => {
  const userId = req.params.userId;
  console.log(`[REQUEST] 임금 조회 - userId: ${userId} | Time: ${new Date().toISOString()}`);

  if (!userId) {
    return res.status(400).json({ success: false, message: "유효하지 않은 사용자 ID" });
  }

  const query = `
    SELECT type, base_amount, incentive, company_id
    FROM salaries
    WHERE user_id = ?
    ORDER BY updated_at DESC
    LIMIT 1
  `;

  try {
    const [rows] = await pool.query(query, [userId]);
    console.log(`[DB RESULT] salary: ${JSON.stringify(rows[0])}`);

    return res.json({
      success: true,
      salary: rows[0] || null
    });
  } catch (err) {
    console.error("[DB ERROR] 임금 조회 오류:", err);
    return res.status(500).json({ success: false, message: "서버 오류 (임금 조회 실패)" });
  }
});


// 임금 설정 또는 수정
router.post("/", async (req, res) => {
    const { userId, companyId, type, baseAmount, incentive = 0 } = req.body;
    console.log(`[REQUEST] 임금 설정 - userId: ${userId}, type: ${type}, base: ${baseAmount}, incentive: ${incentive}`);
  
    if (!userId || !companyId || !type || !baseAmount) {
      return res.status(400).json({
        success: false,
        message: "필수 항목 누락 (userId, companyId, type, baseAmount)"
      });
    }
  
    const start = Date.now();
  
    try {
      const [existing] = await pool.query(
        `SELECT id FROM salaries WHERE user_id = ? AND company_id = ?`,
        [userId, companyId]
      );
  
      if (existing.length > 0) {
        // 업데이트
        await pool.query(`
          UPDATE salaries
          SET type = ?, base_amount = ?, incentive = ?, updated_at = NOW()
          WHERE user_id = ? AND company_id = ?
        `, [type, baseAmount, incentive, userId, companyId]);
  
        console.log(`[DB] 임금 정보 업데이트 완료`);
      } else {
        // 삽입
        await pool.query(`
          INSERT INTO salaries (user_id, company_id, type, base_amount, incentive)
          VALUES (?, ?, ?, ?, ?)
        `, [userId, companyId, type, baseAmount, incentive]);
  
        console.log(`[DB] 임금 정보 신규 등록 완료`);
      }
  
      const duration = Date.now() - start;
      return res.json({ success: true, message: "임금 정보가 저장되었습니다.", duration });
    } catch (err) {
      console.error("[DB ERROR] 임금 설정 오류:", err);
      return res.status(500).json({ success: false, message: "서버 오류 (임금 설정 실패)" });
    }
  });
  
  module.exports = router;
