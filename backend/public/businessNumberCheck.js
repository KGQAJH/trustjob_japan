// 사업자 등록번호 조회 함수
async function checkBusinessNumber(businessNumber) {
  if (!businessNumber) {
    alert("사업자 등록번호를 입력해주세요.");
    return;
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
      alert("업체가 등록되어 있습니다.");
    } else {
      alert("업체가 등록되어 있지 않습니다.");
    }
  } catch (error) {
    console.error("API 호출 에러:", error);
    alert("사업자 정보를 불러오는데 실패했습니다.");
  }
}

// 버튼 클릭 이벤트 설정
document.getElementById("check-business-btn").addEventListener("click", () => {
  const businessNumber = document
    .getElementById("business-number-input")
    .value.trim();
  checkBusinessNumber(businessNumber);
});
