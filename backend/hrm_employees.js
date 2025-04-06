const express = require('express');
const router = express.Router();
const pool = require('./db'); // ✅ 이 줄 추가


router.get("/:corpId/list", async (req, res) => {
    const corpId = req.params.corpId; // ✅ 수정됨
    console.log(`[REQUEST] 직원 조회 - corpId: ${corpId}`);
  
    if (!corpId || corpId === "-1") {
      return res.status(400).json({ success: false, message: "유효하지 않은 corpId" });
    }
  
    const connection = await pool.getConnection();
    try {
      const [corpRows] = await connection.query(
        `SELECT affiliation_code FROM company WHERE affiliation_code = ?`,
        [corpId]
      );
  
      if (corpRows.length === 0) {
        return res.status(404).json({ success: false, message: "해당 회사 없음" });
      }
  
      const affiliationCode = corpRows[0].affiliation_code;
  
      const [users] = await connection.query(`
        SELECT 
          u.id AS id,  -- ✅ alias를 'id'로 변경
          u.name AS userName,
          ws.status,
          s.salary_type AS salaryType,
          s.salary_amount AS salary
        FROM users u
        LEFT JOIN work_status ws ON u.id = ws.user_id
        LEFT JOIN employee_salary s ON u.id = s.user_id
        WHERE u.affiliation_code = ?
      `, [affiliationCode]);
      
      
  
      return res.json({ success: true, employees: users });
    } catch (err) {
      console.error("[DB ERROR] 직원 조회 실패:", err);
      return res.status(500).json({ success: false, message: "직원 조회 실패" });
    } finally {
      connection.release();
    }
  });

  module.exports = router;

  

  