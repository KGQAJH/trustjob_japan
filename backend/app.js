const express = require("express");
const path = require("path");
const app = express();
const PORT = process.env.PORT || 3000;

// 정적 파일 제공 설정 (CSS, JS 등)
app.use(express.static(path.join(__dirname, "public")));

// 우편번호 검색 페이지 제공
app.get("/postcode", (req, res) => {
  res.sendFile(path.join(__dirname, "postcode.html"));
});

// 주소 검색 결과 처리
app.get("/address-result", (req, res) => {
  const address = req.query.address;
  // 검색된 주소를 JSON 형식으로 반환
  res.json({ address: address });
});

// 서버 시작
app.listen(PORT, () => {
  console.log(`Server is running on port ${PORT}`);
});
