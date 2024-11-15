const express = require("express");
const path = require("path");
const fetch = require("node-fetch"); // Node.js에서 fetch 사용을 위한 라이브러리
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

// 주소 검색 결과 처리
app.get("/address-result", (req, res) => {
  const address = req.query.address;
  res.json({ address: address });
});

// 사업자 등록번호 조회 API 엔드포인트 추가
app.post("/api/check-business-number", async (req, res) => {
  const { businessNumber } = req.body;

  if (!businessNumber) {
    return res.status(400).json({ error: "사업자 등록번호를 입력해주세요." });
  }

  const data = { b_no: [businessNumber] };
  const apiUrl =
    "https://api.odcloud.kr/api/nts-businessman/v1/status?serviceKey=NAnDJmVVo6kF%2Fx%2BIcRWhSW%2BWP2gSrJhLgKw4LnQZcEWNRzhLX%2FpMdmuL75XFrMZ07p3%2BFdVBVQ7PAEGhF3pnOw%3D%3D";

  try {
    const response = await fetch(apiUrl, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Accept: "application/json",
      },
      body: JSON.stringify(data),
    });

    if (!response.ok) {
      throw new Error("API 호출에 실패했습니다.");
    }

    const result = await response.json();
    const businessData = result.data?.[0];

    if (businessData?.b_stt_cd === "01") {
      res.json({ status: "registered", message: "업체가 등록되어 있습니다." });
    } else {
      res.json({
        status: "not_registered",
        message: "업체가 등록되어 있지 않습니다.",
      });
    }
  } catch (error) {
    console.error("API 호출 에러:", error);
    res.status(500).json({ error: "사업자 정보를 불러오는데 실패했습니다." });
  }
});

// 버튼 클릭 이벤트 설정
document.getElementById("check-business-btn").addEventListener("click", () => {
  const businessNumber = document
    .getElementById("business-number-input")
    .value.trim();
  checkBusinessNumber(businessNumber);
});

// 서버 시작
app.listen(PORT, () => {
  console.log(`Server is running on http://localhost:${PORT}`);
});
