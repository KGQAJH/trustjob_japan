const express = require("express");
const axios = require("axios");
const router = express.Router();

// 사업자 등록번호 조회 API
router.post("/", async (req, res) => {
  const { businessNumber } = req.body;

  if (!businessNumber) {
    console.error("사업자 등록번호가 입력되지 않았습니다.");
    return res
      .status(400)
      .json({ success: false, error: "사업자 등록번호를 입력해주세요." });
  }

  const data = { b_no: [businessNumber] }; // 사업자 등록번호 데이터
  const apiUrl =
    "https://api.odcloud.kr/api/nts-businessman/v1/status?serviceKey=y2Z2s3fIyF8PDylTWp4HLkxpaQZz4b8nKPB3%2Bv2M%2BwmQsRlKOaIWo%2FrezekVB9pYohiDSGenCkipEQq9goPz%2BA%3D%3D";

  try {
    console.log("API 호출 데이터:", data);

    const response = await axios.post(apiUrl, data, {
      headers: { "Content-Type": "application/json" },
      timeout: 10000, // 타임아웃 설정 (10초)
    });

    console.log("API 응답 데이터:", response.data);

    const businessData = response.data?.data?.[0];

    if (businessData?.b_stt_cd === "01") {
      console.log("업체가 등록되어 있습니다.");
      res.json({
        success: true,
        status: "registered",
        message: "업체가 등록되어 있습니다.",
      });
    } else {
      console.log("업체가 등록되어 있지 않습니다.");
      res.json({
        success: true,
        status: "not_registered",
        message: "업체가 등록되어 있지 않습니다.",
      });
    }
  } catch (error) {
    console.error("API 호출 중 오류:", error.message);
    console.error("API 응답 데이터:", error.response?.data || "응답 데이터 없음");

    res.status(500).json({
      success: false,
      error: "사업자 정보를 불러오는데 실패했습니다.",
    });
  }
});

module.exports = router;
