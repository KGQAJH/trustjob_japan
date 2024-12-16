const express = require("express");
const path = require("path");
const axios = require("axios");
const cors = require("cors");
const bodyParser = require("body-parser");
const db = require("./db");
const locationRoutes = require("./location");
const postcodeRoutes = require("./postcode");
const businessRoutes = require("./businessNumber");
const loginRoutes = require("./login");
const registerUserRoutes = require("./registerUser"); // 회원 데이터 저장 API 라우트 추가




const app = express();
const PORT = process.env.PORT || 3000;


// 미들웨어 설정
app.use(cors());
app.use(bodyParser.json());
app.use(express.json());
app.use(express.static(path.join(__dirname, "public"))); // 정적 파일 제공

app.use("/api/location", locationRoutes);
app.use("/api/postcode", postcodeRoutes);
app.use("/api/check-business-number", businessRoutes);
app.use("/login", loginRoutes); // login.js에서 정의한 라우트 사용
app.use("/api/register", registerUserRoutes); // 회원 데이터 저장 라우트 연결




// 회원 데이터 저장 API
app.post("/register", (req, res) => {
  const { isPersonal, data } = req.body;

  if (isPersonal) {
    // 개인 회원 데이터 저장
    const query = `
      INSERT INTO users (username, password, name, birthdate, phone, address, detailed_address)
      VALUES (?, ?, ?, ?, ?, ?, ?)
    `;
    const values = [
      data.username,
      data.password,
      data.name,
      data.birthdate,
      data.phone,
      data.address,
      data.detailedAddress,
    ];

    db.query(query, values, (err, result) => {
      if (err) {
        console.error("개인 회원 저장 실패:", err);
        return res.status(500).json({ message: "개인 회원 저장 실패", error: err });
      }
      res.status(201).json({ message: "개인 회원 저장 성공", id: result.insertId });
    });
  } else {
    // 기업 회원 데이터 저장
    const query = `
      INSERT INTO company (username, password, business_name, business_number, companyphonenumber, address, detailed_address, representative_name)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    `;
    const values = [
      data.username,
      data.password,
      data.businessName,
      data.businessNumber,
      data.companyphonenumber,
      data.address,
      data.detailedAddress,
      data.representativeName,
    ];

    db.query(query, values, (err, result) => {
      if (err) {
        console.error("기업 회원 저장 실패:", err);
        return res.status(500).json({ message: "기업 회원 저장 실패", error: err });
      }
      res.status(201).json({ message: "기업 회원 저장 성공", id: result.insertId });
    });
  }
});

// 서버 실행
app.listen(PORT, () => {
  console.log(`서버가 http://localhost:${PORT}에서 실행 중입니다.`);
});