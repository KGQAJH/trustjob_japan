const express = require("express");
const pool = require("./db");
const router = express.Router();

router.post("/:id", async (req, res) => {
  const companyId = Number(req.params.id);
  const {
    username,
    password,
    business_name,
    business_number,
    companyphonenumber,
    address,
    detailed_address,
    representative_name
  } = req.body;

  if (!companyId) {
    return res.status(400).json({ success: false, message: "유효한 ID가 없습니다." });
  }

  try {
    const updateFields = [];
    const updateValues = [];

    function addUpdateField(column, value) {
      if (value !== undefined && value !== null && value !== '') {
        updateFields.push(`${column} = ?`);
        updateValues.push(value);
      }
    }

    addUpdateField("username", username);
    addUpdateField("password", password);
    addUpdateField("business_name", business_name);
    addUpdateField("business_number", business_number);
    addUpdateField("companyphonenumber", companyphonenumber);
    addUpdateField("address", address);
    addUpdateField("detailed_address", detailed_address);
    addUpdateField("representative_name", representative_name);

    if (updateFields.length === 0) {
      return res.status(400).json({ success: false, message: "수정할 데이터가 없습니다." });
    }

    const query = `
      UPDATE company
      SET ${updateFields.join(", ")}
      WHERE id = ?
    `;

    updateValues.push(companyId);
    await pool.query(query, updateValues);

    return res.json({ success: true, message: "기업 정보가 성공적으로 업데이트되었습니다." });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ success: false, message: "서버 오류" });
  }
});

module.exports = router;
