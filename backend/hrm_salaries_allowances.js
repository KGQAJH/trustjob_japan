const express = require("express");
const router = express.Router();
const pool = require("./db");

router.post("/", async (req, res) => {
  const { userId, companyId, items } = req.body;

  const corpId = companyId; // ✅ 일치하도록 변수 명명

  console.log(`[REQUEST] 수당 저장 요청 - userId: ${userId}, corpId: ${corpId}, 항목 수: ${items?.length}`);

  if (!userId || !corpId || !Array.isArray(items)) {
    return res.status(400).json({ success: false, message: "항목 누락" });
  }

  try {
    await pool.query(
      `DELETE FROM employee_salary_allowances WHERE user_id = ? AND corp_id = ?`,
      [userId, corpId]
    );

    for (const item of items) {
      if (!item.name || !item.amount) continue;

      await pool.query(
        `INSERT INTO employee_salary_allowances (user_id, corp_id, name, amount)
         VALUES (?, ?, ?, ?)`,
        [userId, corpId, item.name, item.amount]
      );

      console.log(`[DB] 수당 항목 저장 - ${item.name}: ${item.amount}`);
    }

    res.json({ success: true, message: "수당 저장 완료" });
  } catch (err) {
    console.error("[DB ERROR] 수당 저장 실패:", err);
    res.status(500).json({ success: false, message: "수당 저장 실패" });
  }
});

module.exports = router;
