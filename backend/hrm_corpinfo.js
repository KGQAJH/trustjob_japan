const express = require('express');
const router = express.Router();
const pool = require('./db'); // ⬅️ DB 연결 불러오기

router.get("/:corpId/info", async (req, res) => {
    let corpId = req.params.corpId; // 'corp000000029'
    let numericId = corpId.replace(/\D/g, ''); // '29'
  
    try {
        const [rows] = await pool.query(
            "SELECT business_name FROM company WHERE id = ? OR id = ?",
            [corpId, numericId]
        );
            
  
      if (rows.length === 0) {
        return res.status(404).json({ success: false, message: "해당 회사 없음" });
      }
  
      res.json({ success: true, corp: rows[0] });
    } catch (err) {
      console.error("[회사 정보 조회 실패]", err);
      res.status(500).json({ success: false, message: "서버 오류" });
    }
  });

module.exports = router;
