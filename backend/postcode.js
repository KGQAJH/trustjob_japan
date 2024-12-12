const express = require("express");
const path = require("path");
const router = express.Router();

// 우편번호 검색 페이지 제공
router.get("/postcode", (req, res) => {
  res.sendFile(path.join(__dirname, "public", "postcode.html"));
});

// 주소 검색 결과 처리
router.get("/address-result", (req, res) => {
  const address = req.query.address;
  res.json({ address: address });
});

module.exports = router;
