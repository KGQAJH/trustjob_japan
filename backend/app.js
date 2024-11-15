const express = require("express");
const path = require("path");
const app = express();
const PORT = process.env.PORT || 3000;

// JSON 데이터 처리를 위한 미들웨어 설정
app.use(express.json());

// 정적 파일 제공 설정 (CSS, JS 등)
app.use(express.static(path.join(__dirname, "public")));

// 우편번호 검색 페이지 제공
app.get("/postcode", (req, res) => {
  res.sendFile(path.join(__dirname, "public", "postcode.html"));
});

// 사업자등록 번호 확인 페이지 (JavaScript 파일 제공)
app.get("/businessNumberCheck", (req, res) => {
  res.sendFile(path.join(__dirname, "public", "businessNumberCheck.html"));
});

// 주소 검색 결과 처리
app.get("/address-result", (req, res) => {
  const address = req.query.address;
  res.json({ address: address });
});

// 서버 시작
app.listen(PORT, () => {
  console.log(`Server is running on http://localhost:${PORT}`);
});
