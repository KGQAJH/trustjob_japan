/**
 * 종합 매칭 알고리즘 테스트 스크립트
 * 다양한 실전 시나리오 테스트
 */

const {
  computeImprovedMatchScore,
  computeBidirectionalScore,
} = require("./matching_improved");

// 테스트 시나리오 정의
const testScenarios = [
  {
    name: "완벽 매칭 (Perfect Match)",
    user: {
      userLocations: "서울특별시 강남구",
      userJobs: "웹개발자",
      userWorkTypes: "정규직",
      userPay: "4000만원",
      userAppeal: "책임감,협업능력",
      userExp: "React,Node.js",
      userMbti: "ENFP",
    },
    corp: {
      corpLocations: "서울특별시 강남구",
      corpJobs: "웹개발자",
      corpWorkTypes: "정규직",
      workPay: "4500만원",
      careerNoPref: 2,
      corpAppeal: "책임감,협업능력",
      corpExp: "React,Node.js",
      corpMbti: "ENFP",
    },
    userCareer: 3,
    badge: 10,
    expected: { grade: "S", minScore: 90 },
  },
  {
    name: "동일 시/도, 다른 구 (Same City)",
    user: {
      userLocations: "서울특별시 서초구",
      userJobs: "백엔드개발자",
      userWorkTypes: "정규직",
      userPay: "5000만원",
      userAppeal: "문제해결능력",
      userExp: "Java,Spring",
      userMbti: "INTJ",
    },
    corp: {
      corpLocations: "서울특별시 강남구",
      corpJobs: "서버개발자,백엔드개발자",
      corpWorkTypes: "정규직,계약직",
      workPay: "4800만원",
      careerNoPref: 1,
      corpAppeal: "문제해결능력,성실성",
      corpExp: "Java,Python",
      corpMbti: "ISTJ",
    },
    userCareer: 2,
    badge: 7,
    expected: { grade: "A", minScore: 65 },
  },
  {
    name: "인접 지역 매칭 (Adjacent Region)",
    user: {
      userLocations: "경기도 성남시",
      userJobs: "프론트엔드개발자",
      userWorkTypes: "정규직",
      userPay: "4000만원",
      userAppeal: "창의성",
      userExp: "Vue.js",
      userMbti: "ENFP",
    },
    corp: {
      corpLocations: "서울특별시 강남구",
      corpJobs: "풀스택개발자",
      corpWorkTypes: "정규직",
      workPay: "3500만원",
      careerNoPref: 0,
      corpAppeal: "책임감",
      corpExp: "React",
      corpMbti: "INTJ",
    },
    userCareer: 1,
    badge: 5,
    expected: { grade: "B", minScore: 50 },
  },
  {
    name: "급여 95% 충족 (95% Salary Match)",
    user: {
      userLocations: "서울특별시 강남구",
      userJobs: "데이터분석가",
      userWorkTypes: "정규직",
      userPay: "5000만원",
      userAppeal: "분석능력,통계",
      userExp: "Python,R",
      userMbti: "INTJ",
    },
    corp: {
      corpLocations: "서울특별시 강남구",
      corpJobs: "데이터분석가",
      corpWorkTypes: "정규직",
      workPay: "4750만원",
      careerNoPref: 2,
      corpAppeal: "분석능력,문제해결",
      corpExp: "Python,SQL",
      corpMbti: "INTJ",
    },
    userCareer: 3,
    badge: 8,
    expected: { grade: "A", minScore: 80 },
  },
  {
    name: "급여 85% 충족 (85% Salary Match)",
    user: {
      userLocations: "서울특별시 강남구",
      userJobs: "디자이너",
      userWorkTypes: "정규직",
      userPay: "4000만원",
      userAppeal: "창의성,미적감각",
      userExp: "Figma,Photoshop",
      userMbti: "ISFP",
    },
    corp: {
      corpLocations: "서울특별시 강남구",
      corpJobs: "디자이너",
      corpWorkTypes: "정규직",
      workPay: "3400만원",
      careerNoPref: 1,
      corpAppeal: "창의성",
      corpExp: "Figma,Sketch",
      corpMbti: "ISFP",
    },
    userCareer: 2,
    badge: 6,
    expected: { grade: "A", minScore: 70 },
  },
  {
    name: "직무 부분 일치 (Partial Job Match)",
    user: {
      userLocations: "서울특별시 강남구",
      userJobs: "웹개발자,앱개발자",
      userWorkTypes: "정규직",
      userPay: "5000만원",
      userAppeal: "책임감",
      userExp: "React,Flutter",
      userMbti: "ENFP",
    },
    corp: {
      corpLocations: "서울특별시 강남구",
      corpJobs: "웹개발자",
      corpWorkTypes: "정규직",
      workPay: "5000만원",
      careerNoPref: 2,
      corpAppeal: "책임감",
      corpExp: "React",
      corpMbti: "ENFP",
    },
    userCareer: 3,
    badge: 9,
    expected: { grade: "A", minScore: 75 },
  },
  {
    name: "경력 부족 (Insufficient Career)",
    user: {
      userLocations: "서울특별시 강남구",
      userJobs: "백엔드개발자",
      userWorkTypes: "정규직",
      userPay: "5000만원",
      userAppeal: "학습능력",
      userExp: "Node.js",
      userMbti: "INTP",
    },
    corp: {
      corpLocations: "서울특별시 강남구",
      corpJobs: "백엔드개발자",
      corpWorkTypes: "정규직",
      workPay: "5500만원",
      careerNoPref: 5,
      corpAppeal: "전문성,경험",
      corpExp: "Node.js,AWS",
      corpMbti: "INTJ",
    },
    userCareer: 2,
    badge: 4,
    expected: { grade: "B", minScore: 50 },
  },
  {
    name: "다중 위치 매칭 (Multiple Locations)",
    user: {
      userLocations: "서울특별시 강남구,경기도 성남시",
      userJobs: "마케터",
      userWorkTypes: "정규직,계약직",
      userPay: "4000만원",
      userAppeal: "기획력,커뮤니케이션",
      userExp: "SNS,광고",
      userMbti: "ENFJ",
    },
    corp: {
      corpLocations: "경기도 성남시",
      corpJobs: "디지털마케터,마케터",
      corpWorkTypes: "정규직",
      workPay: "4200만원",
      careerNoPref: 1,
      corpAppeal: "기획력,창의성",
      corpExp: "SNS,콘텐츠",
      corpMbti: "ENFP",
    },
    userCareer: 2,
    badge: 7,
    expected: { grade: "A", minScore: 70 },
  },
  {
    name: "유사 직무 매칭 (Similar Jobs)",
    user: {
      userLocations: "서울특별시 강남구",
      userJobs: "웹개발자",
      userWorkTypes: "정규직",
      userPay: "4500만원",
      userAppeal: "책임감",
      userExp: "HTML,CSS,JavaScript",
      userMbti: "ISTJ",
    },
    corp: {
      corpLocations: "서울특별시 강남구",
      corpJobs: "프론트엔드개발자",
      corpWorkTypes: "정규직",
      workPay: "4500만원",
      careerNoPref: 2,
      corpAppeal: "책임감,꼼꼼함",
      corpExp: "React,JavaScript",
      corpMbti: "ISTJ",
    },
    userCareer: 3,
    badge: 8,
    expected: { grade: "A", minScore: 70 },
  },
  {
    name: "완전 불일치 (Complete Mismatch)",
    user: {
      userLocations: "부산광역시 해운대구",
      userJobs: "디자이너",
      userWorkTypes: "정규직",
      userPay: "4000만원",
      userAppeal: "창의성",
      userExp: "Photoshop",
      userMbti: "ISFP",
    },
    corp: {
      corpLocations: "서울특별시 강남구",
      corpJobs: "백엔드개발자",
      corpWorkTypes: "계약직",
      workPay: "3000만원",
      careerNoPref: 5,
      corpAppeal: "논리적사고",
      corpExp: "Python",
      corpMbti: "ENTJ",
    },
    userCareer: 3,
    badge: 0,
    expected: { grade: "X", minScore: 0 },
  },
  {
    name: "키워드 완전 불일치 (No Keyword Match)",
    user: {
      userLocations: "서울특별시 강남구",
      userJobs: "백엔드개발자",
      userWorkTypes: "정규직",
      userPay: "5000만원",
      userAppeal: "Python,Django",
      userExp: "Python,PostgreSQL",
      userMbti: "INTP",
    },
    corp: {
      corpLocations: "서울특별시 강남구",
      corpJobs: "백엔드개발자",
      corpWorkTypes: "정규직",
      workPay: "5000만원",
      careerNoPref: 2,
      corpAppeal: "Java,Spring",
      corpExp: "Java,MySQL",
      corpMbti: "ISTJ",
    },
    userCareer: 3,
    badge: 7,
    expected: { grade: "A", minScore: 65 },
  },
  {
    name: "양방향 매칭 - 균형 (Balanced Bidirectional)",
    user: {
      userLocations: "서울특별시 강남구",
      userJobs: "웹개발자",
      userWorkTypes: "정규직",
      userPay: "4000만원",
      userAppeal: "책임감",
      userExp: "React",
      userMbti: "ENFP",
    },
    corp: {
      corpLocations: "서울특별시 강남구",
      corpJobs: "웹개발자",
      corpWorkTypes: "정규직",
      workPay: "4500만원",
      careerNoPref: 2,
      corpAppeal: "책임감",
      corpExp: "React",
      corpMbti: "ENFP",
    },
    userCareer: 3,
    badge: 10,
    testBidirectional: true,
    expected: { minScore: 80 },
  },
  {
    name: "양방향 매칭 - 불균형 (Unbalanced Bidirectional)",
    user: {
      userLocations: "서울특별시 강남구",
      userJobs: "백엔드개발자",
      userWorkTypes: "정규직",
      userPay: "6000만원",
      userAppeal: "전문성",
      userExp: "Node.js",
      userMbti: "INTJ",
    },
    corp: {
      corpLocations: "서울특별시 강남구",
      corpJobs: "백엔드개발자",
      corpWorkTypes: "정규직",
      workPay: "4500만원",
      careerNoPref: 1,
      corpAppeal: "성실성",
      corpExp: "Python",
      corpMbti: "ISFJ",
    },
    userCareer: 2,
    badge: 5,
    testBidirectional: true,
    expected: { maxScore: 75 },
  },
];

// 테스트 실행 함수
function runTest(scenario) {
  const result = computeImprovedMatchScore(
    scenario.user,
    scenario.corp,
    scenario.userCareer,
    scenario.badge
  );

  let bidirectionalScore = null;
  if (scenario.testBidirectional) {
    // 반대 방향 점수 계산
    const reverseResult = computeImprovedMatchScore(
      {
        userLocations: scenario.corp.corpLocations,
        userJobs: scenario.corp.corpJobs,
        userWorkTypes: scenario.corp.corpWorkTypes,
        userPay: scenario.corp.workPay,
        userAppeal: scenario.corp.corpAppeal,
        userExp: scenario.corp.corpExp,
        userMbti: scenario.corp.corpMbti,
      },
      {
        corpLocations: scenario.user.userLocations,
        corpJobs: scenario.user.userJobs,
        corpWorkTypes: scenario.user.userWorkTypes,
        workPay: scenario.user.userPay,
        careerNoPref: scenario.userCareer,
        corpAppeal: scenario.user.userAppeal,
        corpExp: scenario.user.userExp,
        corpMbti: scenario.user.userMbti,
      },
      scenario.corp.careerNoPref || 0,
      scenario.badge
    );

    bidirectionalScore = computeBidirectionalScore(result.total, reverseResult.total);
  }

  return { ...result, bidirectionalScore };
}

// 테스트 결과 출력
console.log("🧪 종합 매칭 알고리즘 테스트 시작\n");
console.log("=".repeat(80));

const results = [];

testScenarios.forEach((scenario, index) => {
  console.log(`\n📋 시나리오 ${index + 1}: ${scenario.name}`);
  console.log("-".repeat(80));

  const result = runTest(scenario);

  console.log(`총점: ${result.total}점`);
  console.log(`등급: ${result.grade}`);
  console.log(`상세 점수:`, result.detail);

  if (scenario.testBidirectional) {
    console.log(`양방향 종합 점수: ${result.bidirectionalScore?.toFixed(2)}점`);
  }

  // 예상 결과와 비교
  let status = "✅";
  let message = "통과";

  if (scenario.expected.grade && result.grade !== scenario.expected.grade) {
    status = "❌";
    message = `예상 등급: ${scenario.expected.grade}, 실제: ${result.grade}`;
  } else if (scenario.expected.minScore && result.total < scenario.expected.minScore) {
    status = "❌";
    message = `예상 최소 점수: ${scenario.expected.minScore}, 실제: ${result.total}`;
  } else if (scenario.expected.maxScore && result.total > scenario.expected.maxScore) {
    status = "⚠️";
    message = `예상 최대 점수: ${scenario.expected.maxScore}, 실제: ${result.total}`;
  }

  console.log(`\n${status} 결과: ${message}`);

  results.push({
    scenario: scenario.name,
    total: result.total,
    grade: result.grade,
    bidirectional: result.bidirectionalScore,
    status,
    expected: scenario.expected,
  });
});

// 요약 통계
console.log("\n" + "=".repeat(80));
console.log("📊 테스트 요약 통계");
console.log("=".repeat(80) + "\n");

const passCount = results.filter((r) => r.status === "✅").length;
const failCount = results.filter((r) => r.status === "❌").length;
const warnCount = results.filter((r) => r.status === "⚠️").length;

console.log(`총 시나리오: ${testScenarios.length}개`);
console.log(`통과: ${passCount}개 ✅`);
console.log(`실패: ${failCount}개 ❌`);
console.log(`경고: ${warnCount}개 ⚠️`);
console.log(`통과율: ${((passCount / testScenarios.length) * 100).toFixed(1)}%`);

// 등급별 분포
const gradeDistribution = results.reduce((acc, r) => {
  acc[r.grade] = (acc[r.grade] || 0) + 1;
  return acc;
}, {});

console.log("\n등급 분포:");
Object.entries(gradeDistribution).forEach(([grade, count]) => {
  console.log(`  ${grade}급: ${count}개`);
});

// 평균 점수
const avgScore = results.reduce((sum, r) => sum + r.total, 0) / results.length;
console.log(`\n평균 점수: ${avgScore.toFixed(2)}점`);

// 상세 결과 테이블
console.log("\n" + "=".repeat(80));
console.log("📋 상세 결과 요약");
console.log("=".repeat(80) + "\n");

results.forEach((r, i) => {
  const bidirectional = r.bidirectional ? ` (양방향: ${r.bidirectional.toFixed(2)})` : "";
  console.log(`${r.status} ${i + 1}. ${r.scenario}`);
  console.log(`   점수: ${r.total}점 | 등급: ${r.grade}${bidirectional}`);
});

console.log("\n" + "=".repeat(80));
console.log("🎉 테스트 완료!\n");
