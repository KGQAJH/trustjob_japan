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
const userCareerInput1Routes = require("./user_career_input1"); // 경력 입력 관련 라우트
const userCareerInput2Routes = require("./user_career_input2");
const userCareerInput3Routes = require("./user_career_input3");
const userCareerInput4Routes = require("./user_career_input4");
const dataRoutes = require("./data");  // data.js 불러오기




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
app.use("/register", registerUserRoutes); // 회원 데이터 저장 라우트 연결
app.use("/user_career_input1", userCareerInput1Routes); // 라우트 연결 수정
app.use("/user_career_input2", userCareerInput2Routes);
app.use("/user_career_input3", userCareerInput3Routes);
app.use("/user_career_input4", userCareerInput4Routes);
app.use("/user-data", dataRoutes);  // /user-data로 등록




// 서버 실행
app.listen(PORT, () => {
  console.log(`서버가 http://localhost:${PORT}에서 실행 중입니다.`);
});