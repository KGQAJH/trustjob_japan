const express = require("express");
const path = require("path");
const axios = require("axios");
const cors = require("cors");
const bodyParser = require("body-parser");
const db = require("./db");
const locationRoutes = require("./location");

const app = express();
const PORT = process.env.PORT || 3000;

// 미들웨어 설정
app.use(cors());
app.use(bodyParser.json());
app.use(express.json());
app.use(express.static(path.join(__dirname, "public"))); // 정적 파일 제공

// 위치 관련 라우트 추가
app.use("/api/location", locationRoutes);

// 우편번호 검색 페이지 제공
app.get("/postcode", (req, res) => {
  res.sendFile(path.join(__dirname, "public", "postcode.html"));
});

// 주소 검색 결과 처리
app.get("/address-result", (req, res) => {
  const address = req.query.address;
  res.json({ address: address });
});

// 사업자 등록번호 조회 API
app.post("/api/check-business-number", async (req, res) => {
  const { businessNumber } = req.body;

  if (!businessNumber) {
    return res
      .status(400)
      .json({ success: false, error: "사업자 등록번호를 입력해주세요." });
  }

  const data = { b_no: [businessNumber] };
  const apiUrl =
    "https://api.odcloud.kr/api/nts-businessman/v1/status?serviceKey=y2Z2s3fIyF8PDylTWp4HLkxpaQZz4b8nKPB3%2Bv2M%2BwmQsRlKOaIWo%2FrezekVB9pYohiDSGenCkipEQq9goPz%2BA%3D%3D";

  try {
    const response = await axios.post(apiUrl, data, {
      headers: { "Content-Type": "application/json" },
    });

    const businessData = response.data?.data?.[0];

    if (businessData?.b_stt_cd === "01") {
      res.json({
        success: true,
        status: "registered",
        message: "업체가 등록되어 있습니다.",
      });
    } else {
      res.json({
        success: true,
        status: "not_registered",
        message: "업체가 등록되어 있지 않습니다.",
      });
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      error: "사업자 정보를 불러오는데 실패했습니다.",
    });
  }
});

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