/**
 * ============================================
 * 매칭 알고리즘 테스트
 * ============================================
 */

const {
  computeImprovedMatchScore,
  computeBidirectionalScore,
} = require('./matching_improved');

console.log('🧪 매칭 알고리즘 테스트 시작\n');
console.log('='.repeat(80));

/**
 * 테스트 시나리오 1: 완벽한 매칭 (S급 예상)
 */
console.log('\n📋 시나리오 1: 완벽한 매칭');
console.log('-'.repeat(80));

const user1 = {
  userLocations: '서울특별시 강남구',
  userJobs: '웹개발자',
  userWorkTypes: '정규직',
  userPay: '4000만원',
  userAppeal: '책임감,협업능력',
  userExp: 'React,Node.js',
  userMbti: 'ENFP',
};

const corp1 = {
  corpLocations: '서울특별시 강남구',
  corpJobs: '웹개발자',
  corpWorkTypes: '정규직',
  workPay: '4500만원',
  careerNoPref: 2,
  corpAppeal: '책임감,협업능력',
  corpExp: 'React,Node.js',
  corpMbti: 'ENFP',
};

const score1 = computeImprovedMatchScore(user1, corp1, 3, 10);
console.log('유저:', user1);
console.log('기업:', corp1);
console.log('\n📊 매칭 결과:');
console.log('총점:', score1.total, '점');
console.log('등급:', score1.grade);
console.log('상세 점수:', score1.detail);
console.log('예상: 85~90점 (S급)');

/**
 * 테스트 시나리오 2: 양호한 매칭 (A급 예상)
 */
console.log('\n\n📋 시나리오 2: 양호한 매칭');
console.log('-'.repeat(80));

const user2 = {
  userLocations: '서울특별시 서초구',
  userJobs: '백엔드개발자',
  userWorkTypes: '정규직',
  userPay: '5000만원',
  userAppeal: '문제해결능력',
  userExp: 'Java,Spring',
  userMbti: 'INTJ',
};

const corp2 = {
  corpLocations: '서울특별시 강남구',
  corpJobs: '서버개발자,백엔드개발자',
  corpWorkTypes: '정규직,계약직',
  workPay: '4800만원',
  careerNoPref: 1,
  corpAppeal: '문제해결능력,성실성',
  corpExp: 'Java,Python',
  corpMbti: 'ISTJ',
};

const score2 = computeImprovedMatchScore(user2, corp2, 2, 7);
console.log('유저:', user2);
console.log('기업:', corp2);
console.log('\n📊 매칭 결과:');
console.log('총점:', score2.total, '점');
console.log('등급:', score2.grade);
console.log('상세 점수:', score2.detail);
console.log('예상: 60~70점 (A급)');

/**
 * 테스트 시나리오 3: 보통 매칭 (B급 예상)
 */
console.log('\n\n📋 시나리오 3: 보통 매칭');
console.log('-'.repeat(80));

const user3 = {
  userLocations: '경기도 성남시',
  userJobs: '프론트엔드개발자',
  userWorkTypes: '정규직',
  userPay: '4000만원',
  userAppeal: '창의성',
  userExp: 'Vue.js',
  userMbti: 'ENFP',
};

const corp3 = {
  corpLocations: '서울특별시 강남구',
  corpJobs: '풀스택개발자',
  corpWorkTypes: '정규직',
  workPay: '3500만원',
  careerNoPref: 0, // 경력 무관
  corpAppeal: '책임감',
  corpExp: 'React',
  corpMbti: 'INTJ',
};

const score3 = computeImprovedMatchScore(user3, corp3, 1, 5);
console.log('유저:', user3);
console.log('기업:', corp3);
console.log('\n📊 매칭 결과:');
console.log('총점:', score3.total, '점');
console.log('등급:', score3.grade);
console.log('상세 점수:', score3.detail);
console.log('예상: 45~55점 (B급)');

/**
 * 테스트 시나리오 4: 부적합 매칭 (C급 또는 X급 예상)
 */
console.log('\n\n📋 시나리오 4: 부적합 매칭');
console.log('-'.repeat(80));

const user4 = {
  userLocations: '부산광역시 해운대구',
  userJobs: '디자이너',
  userWorkTypes: '정규직',
  userPay: '4000만원',
  userAppeal: '창의성',
  userExp: 'Photoshop',
  userMbti: 'ISFP',
};

const corp4 = {
  corpLocations: '서울특별시 강남구',
  corpJobs: '백엔드개발자',
  corpWorkTypes: '계약직',
  workPay: '3000만원',
  careerNoPref: 5,
  corpAppeal: '논리적사고',
  corpExp: 'Python',
  corpMbti: 'ENTJ',
};

const score4 = computeImprovedMatchScore(user4, corp4, 3, 0);
console.log('유저:', user4);
console.log('기업:', corp4);
console.log('\n📊 매칭 결과:');
console.log('총점:', score4.total, '점');
console.log('등급:', score4.grade);
console.log('상세 점수:', score4.detail);
console.log('예상: 0~20점 (X급 - 추천 제외)');

/**
 * 테스트 시나리오 5: 양방향 매칭
 */
console.log('\n\n📋 시나리오 5: 양방향 매칭 점수 계산');
console.log('-'.repeat(80));

// 유저 → 기업 점수
const userToCorpScore = computeImprovedMatchScore(user1, corp1, 3, 10);

// 기업 → 유저 점수 (역방향)
const user1AsCorpView = {
  corpLocations: user1.userLocations,
  corpJobs: user1.userJobs,
  corpWorkTypes: user1.userWorkTypes,
  workPay: user1.userPay,
  careerNoPref: 3,
  corpAppeal: user1.userAppeal,
  corpExp: user1.userExp,
  corpMbti: user1.userMbti,
};

const corp1AsUserView = {
  userLocations: corp1.corpLocations,
  userJobs: corp1.corpJobs,
  userWorkTypes: corp1.corpWorkTypes,
  userPay: corp1.workPay,
  userAppeal: corp1.corpAppeal,
  userExp: corp1.corpExp,
  userMbti: corp1.corpMbti,
};

const corpToUserScore = computeImprovedMatchScore(corp1AsUserView, user1AsCorpView, 2, 10);

console.log('유저 → 기업 점수:', userToCorpScore.total, '점');
console.log('기업 → 유저 점수:', corpToUserScore.total, '점');

const finalScore = computeBidirectionalScore(userToCorpScore.total, corpToUserScore.total);
console.log('양방향 종합 점수:', finalScore.toFixed(2), '점');

/**
 * 테스트 시나리오 6: 위치 인접 지역
 */
console.log('\n\n📋 시나리오 6: 인접 지역 매칭');
console.log('-'.repeat(80));

const user6 = {
  userLocations: '서울특별시 강남구',
  userJobs: '개발자',
  userWorkTypes: '정규직',
  userPay: '4000만원',
  userAppeal: '협업',
  userExp: 'React',
  userMbti: 'ENFP',
};

const corp6 = {
  corpLocations: '경기도 성남시',
  corpJobs: '개발자',
  corpWorkTypes: '정규직',
  workPay: '4500만원',
  careerNoPref: 0,
  corpAppeal: '협업',
  corpExp: 'React',
  corpMbti: 'ENFP',
};

const score6 = computeImprovedMatchScore(user6, corp6, 2, 8);
console.log('유저 위치:', user6.userLocations);
console.log('기업 위치:', corp6.corpLocations);
console.log('\n📊 매칭 결과:');
console.log('총점:', score6.total, '점');
console.log('위치 점수:', score6.detail.location, '점 (인접 지역 5점 예상)');
console.log('등급:', score6.grade);

/**
 * 테스트 요약
 */
console.log('\n\n' + '='.repeat(80));
console.log('📈 테스트 요약');
console.log('='.repeat(80));

const testResults = [
  { name: '시나리오 1 (완벽 매칭)', score: score1.total, grade: score1.grade, expected: 'S급' },
  { name: '시나리오 2 (양호 매칭)', score: score2.total, grade: score2.grade, expected: 'A급' },
  { name: '시나리오 3 (보통 매칭)', score: score3.total, grade: score3.grade, expected: 'B급' },
  { name: '시나리오 4 (부적합)', score: score4.total, grade: score4.grade, expected: 'X급' },
  { name: '시나리오 5 (양방향)', score: finalScore.toFixed(2), grade: 'N/A', expected: '80점 이상' },
  { name: '시나리오 6 (인접지역)', score: score6.total, grade: score6.grade, expected: 'A~B급' },
];

console.log('\n');
testResults.forEach((result, index) => {
  const pass = result.grade === result.expected || result.grade.includes(result.expected.charAt(0));
  const emoji = pass ? '✅' : '⚠️';
  console.log(`${emoji} ${result.name}`);
  console.log(`   점수: ${result.score}점 | 등급: ${result.grade} | 예상: ${result.expected}`);
});

console.log('\n' + '='.repeat(80));
console.log('🎉 테스트 완료!\n');

// 통계
const avgScore = testResults.slice(0, 4).reduce((sum, r) => sum + parseFloat(r.score), 0) / 4;
console.log(`평균 점수: ${avgScore.toFixed(2)}점`);
console.log(`S급: ${testResults.filter(r => r.grade === 'S').length}개`);
console.log(`A급: ${testResults.filter(r => r.grade === 'A').length}개`);
console.log(`B급: ${testResults.filter(r => r.grade === 'B').length}개`);
console.log(`C급 이하: ${testResults.filter(r => r.grade === 'C' || r.grade === 'X').length}개`);
