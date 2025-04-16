// ping.js
const express = require("express");
const router = express.Router();

// /ping 엔드포인트: 서버 상태를 확인하기 위한 간단한 응답 반환
router.get("/", (req, res) => {
  res.status(200).send("ok");
});

module.exports = router;