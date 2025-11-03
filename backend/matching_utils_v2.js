/**
 * ============================================
 * 개선된 매칭 알고리즘 v2.0
 * ============================================
 *
 * 주요 개선사항:
 * 1. 가중치 시스템 도입 (중요도 반영)
 * 2. 점수 범위 확대 (3~5점 → 0~10점)
 * 3. 미사용 데이터 활용 (나이, 급여, 성별, 국적, 학력 등)
 * 4. 세분화된 점수 계산 로직
 *
 * 최종 점수: 0~118점 (기존: 21~49점)
 */

// ============================================
// 가중치 정의
// ============================================
const WEIGHTS = {
  // 필수 조건 (60%)
  location: 0.20,     // 20% - 위치 가장 중요
  job: 0.20,          // 20% - 직무 가장 중요
  salary: 0.15,       // 15% - 급여 조건
  age: 0.10,          // 10% - 나이 적합도

  // 중요 조건 (25%)
  workType: 0.10,     // 10% - 근무 형태
  career: 0.08,       // 8% - 경력
  period: 0.07,       // 7% - 근무 기간

  // 선호 조건 (15%)
  mbti: 0.04,         // 4% - MBTI
  appeal: 0.03,       // 3% - 어필 키워드
  jobExp: 0.03,       // 3% - 직무 경험
  gender: 0.02,       // 2% - 성별 선호
  nationality: 0.02,  // 2% - 국적
  education: 0.01,    // 1% - 학력

  // 보너스 (점수에 직접 가산)
  badge: 1.0,         // 배지 점수 그대로 추가
  lifestyle: 0.5,     // 생활습관 일치 보너스
};

// ============================================
// 유틸리티 함수
// ============================================

/**
 * 배열로 변환 (기존 로직 유지)
 */
function toStringArray(val) {
  if (Array.isArray(val)) return val.map(String);
  if (typeof val === 'string') {
    if (!val.trim()) return [];
    return val.split(',').map((s) => s.trim()).filter(Boolean);
  }
  return [];
}

/**
 * 위치 파싱 함수
 * "서울특별시 강남구 역삼동" → {sido: "서울특별시", sgg: "강남구", dong: "역삼동"}
 */
function parseLocation(locationStr) {
  if (!locationStr) return { sido: '', sgg: '', dong: '' };

  const parts = locationStr.trim().split(' ').filter(Boolean);
  return {
    sido: parts[0] || '',
    sgg: parts[1] || '',
    dong: parts[2] || ''
  };
}

/**
 * 인접 시/도 체크 (간단한 버전)
 */
function isAdjacentSido(sido1, sido2) {
  const adjacencyMap = {
    '서울특별시': ['경기도', '인천광역시'],
    '경기도': ['서울특별시', '인천광역시', '강원도', '충청남도', '충청북도'],
    '인천광역시': ['서울특별시', '경기도'],
    '부산광역시': ['울산광역시', '경상남도'],
    '대구광역시': ['경상북도', '경상남도'],
    '광주광역시': ['전라남도', '전라북도'],
    '대전광역시': ['충청남도', '충청북도', '세종특별자치시'],
    '울산광역시': ['부산광역시', '경상남도', '경상북도'],
  };

  const neighbors = adjacencyMap[sido1] || [];
  return neighbors.includes(sido2);
}

// ============================================
// 개별 점수 계산 함수 (0~10점)
// ============================================

/**
 * 위치 점수 (0~10점)
 * - 같은 동: 10점
 * - 같은 구/시: 8점
 * - 같은 시/도: 5점
 * - 인접 시/도: 3점
 * - 그 외: 0점
 */
function calculateLocationScore(userLocations, corpLocations) {
  const userLocs = toStringArray(userLocations);
  const corpLocs = toStringArray(corpLocations);

  if (userLocs.length === 0 || corpLocs.length === 0) return 0;

  let maxScore = 0;

  for (const userLoc of userLocs) {
    for (const corpLoc of corpLocs) {
      const user = parseLocation(userLoc);
      const corp = parseLocation(corpLoc);

      let score = 0;

      // 같은 동
      if (user.dong && corp.dong && user.dong === corp.dong) {
        score = 10;
      }
      // 같은 구/시
      else if (user.sgg && corp.sgg && user.sgg === corp.sgg) {
        score = 8;
      }
      // 같은 시/도
      else if (user.sido && corp.sido && user.sido === corp.sido) {
        score = 5;
      }
      // 인접 시/도
      else if (user.sido && corp.sido && isAdjacentSido(user.sido, corp.sido)) {
        score = 3;
      }

      maxScore = Math.max(maxScore, score);
    }
  }

  return maxScore;
}

/**
 * 급여 점수 (0~10점)
 * - 완전 일치: 10점
 * - 5% 이내 차이: 9점
 * - 10% 이내: 7점
 * - 15% 이내: 5점
 * - 20% 이내: 3점
 * - 20% 초과: 0점
 */
function calculateSalaryScore(userPay, corpPay) {
  if (!userPay || !corpPay) return 5; // 급여 정보 없으면 중립 점수

  const diff = Math.abs(userPay - corpPay);
  const diffPercent = (diff / Math.max(userPay, corpPay)) * 100;

  if (diffPercent === 0) return 10;
  if (diffPercent <= 5) return 9;
  if (diffPercent <= 10) return 7;
  if (diffPercent <= 15) return 5;
  if (diffPercent <= 20) return 3;
  return 0;
}

/**
 * 나이 점수 (0~10점)
 * - 범위 안: 10점
 * - 2살 차이: 7점
 * - 5살 차이: 4점
 * - 5살 이상: 0점
 */
function calculateAgeScore(userBirthdate, corpAgeRange) {
  if (!userBirthdate || !corpAgeRange) return 5; // 정보 없으면 중립

  // 나이 계산
  const today = new Date();
  const birthDate = new Date(userBirthdate);
  let userAge = today.getFullYear() - birthDate.getFullYear();
  const monthDiff = today.getMonth() - birthDate.getMonth();
  if (monthDiff < 0 || (monthDiff === 0 && today.getDate() < birthDate.getDate())) {
    userAge--;
  }

  // corpAgeRange가 배열인 경우 처리
  let ageRanges = toStringArray(corpAgeRange);
  if (ageRanges.length === 0) return 5;

  let maxScore = 0;

  for (const range of ageRanges) {
    if (range === '무관' || range === '연령무관') return 10;

    // "20~30" 형식 파싱
    const match = range.match(/(\d+)~(\d+)/);
    if (!match) continue;

    const [, minStr, maxStr] = match;
    const min = parseInt(minStr, 10);
    const max = parseInt(maxStr, 10);

    let score = 0;

    if (userAge >= min && userAge <= max) {
      score = 10; // 범위 안
    } else {
      const diff = userAge < min ? min - userAge : userAge - max;
      if (diff <= 2) score = 7;
      else if (diff <= 5) score = 4;
    }

    maxScore = Math.max(maxScore, score);
  }

  return maxScore;
}

/**
 * 경력 점수 (0~10점)
 */
function calculateCareerScore(userCareerCount, corpCareerPref) {
  if (!corpCareerPref) return 5;

  const careerPrefStr = String(corpCareerPref).toLowerCase();

  // "무관" 또는 "경력무관"
  if (careerPrefStr.includes('무관')) return 10;

  // "신입"
  if (careerPrefStr.includes('신입')) {
    return userCareerCount === 0 ? 10 : 5;
  }

  // "경력 N년 이상" 파싱
  const match = careerPrefStr.match(/(\d+)/);
  if (!match) return 5;

  const requiredYears = parseInt(match[1], 10);

  if (userCareerCount >= requiredYears) return 10;
  if (userCareerCount >= requiredYears - 1) return 7;

  const gap = requiredYears - userCareerCount;
  return Math.max(0, 10 - gap * 3);
}

/**
 * 근무 형태 점수 (0~10점)
 * - Jaccard 유사도 기반
 */
function calculateWorkTypeScore(userTypes, corpTypes) {
  const userSet = new Set(toStringArray(userTypes));
  const corpSet = new Set(toStringArray(corpTypes));

  if (userSet.size === 0 || corpSet.size === 0) return 5;

  const intersection = new Set([...userSet].filter(x => corpSet.has(x)));
  const union = new Set([...userSet, ...corpSet]);

  if (intersection.size === 0) return 0;

  const similarity = intersection.size / union.size;
  return Math.round(similarity * 10);
}

/**
 * 근무 기간 점수 (0~10점)
 */
function calculatePeriodScore(userPeriod, corpPeriod) {
  const userPeriods = toStringArray(userPeriod);
  const corpPeriods = toStringArray(corpPeriod);

  if (userPeriods.length === 0 || corpPeriods.length === 0) return 5;

  const intersection = userPeriods.filter(x => corpPeriods.includes(x));

  if (intersection.length === 0) return 3;
  if (intersection.length === userPeriods.length && intersection.length === corpPeriods.length) {
    return 10; // 완전 일치
  }
  return 7; // 부분 일치
}

/**
 * 직무 점수 (0~10점)
 */
function calculateJobScore(userJobs, corpJobs) {
  const userSet = new Set(toStringArray(userJobs));
  const corpSet = new Set(toStringArray(corpJobs));

  if (userSet.size === 0 || corpSet.size === 0) return 5;

  const intersection = new Set([...userSet].filter(x => corpSet.has(x)));

  if (intersection.size === 0) return 0;

  const userMatch = intersection.size / userSet.size;
  const corpMatch = intersection.size / corpSet.size;
  const avgMatch = (userMatch + corpMatch) / 2;

  return Math.round(avgMatch * 10);
}

/**
 * MBTI 점수 (0~10점)
 */
function calculateMbtiScore(userMbti, corpMbti) {
  const userMbtis = toStringArray(userMbti);
  const corpMbtis = toStringArray(corpMbti);

  if (userMbtis.length === 0 || corpMbtis.length === 0) return 5;

  for (const uMbti of userMbtis) {
    for (const cMbti of corpMbtis) {
      if (uMbti === cMbti) return 10; // 완전 일치

      // 앞 2글자 일치 체크 (예: ISTJ vs ISFJ)
      if (uMbti.substring(0, 2) === cMbti.substring(0, 2)) return 7;
    }
  }

  return 3;
}

/**
 * 어필 키워드 점수 (0~10점)
 */
function calculateAppealScore(userAppeal, corpAppeal) {
  return calculateArrayMatchScore(userAppeal, corpAppeal);
}

/**
 * 직무 경험 점수 (0~10점)
 */
function calculateJobExpScore(userJobExp, corpJobExp) {
  return calculateArrayMatchScore(userJobExp, corpJobExp);
}

/**
 * 성별 점수 (0~10점)
 */
function calculateGenderScore(userGender, corpGenderPref) {
  if (!corpGenderPref || corpGenderPref === '무관') return 10;
  if (!userGender) return 5;

  return userGender === corpGenderPref ? 10 : 0;
}

/**
 * 국적 점수 (0~10점)
 */
function calculateNationalityScore(userNationality, corpNationalityPref) {
  const userNats = toStringArray(userNationality);
  const corpNats = toStringArray(corpNationalityPref);

  if (corpNats.length === 0 || corpNats.includes('무관')) return 10;
  if (userNats.length === 0) return 5;

  const intersection = userNats.filter(x => corpNats.includes(x));
  return intersection.length > 0 ? 10 : 3;
}

/**
 * 학력 점수 (0~10점)
 */
function calculateEducationScore(userEducation, corpEducationReq) {
  if (!corpEducationReq || corpEducationReq === '무관') return 10;
  if (!userEducation) return 5;

  const educationLevels = {
    '중졸': 1,
    '고졸': 2,
    '전문대졸': 3,
    '대졸': 4,
    '대학원졸': 5,
  };

  const userLevel = educationLevels[userEducation] || 0;
  const corpLevel = educationLevels[corpEducationReq] || 0;

  if (userLevel >= corpLevel) return 10;
  if (userLevel === corpLevel - 1) return 7;
  return Math.max(0, 10 - (corpLevel - userLevel) * 3);
}

/**
 * 범용 배열 매칭 점수 (0~10점)
 */
function calculateArrayMatchScore(userVal, corpVal) {
  const userArr = toStringArray(userVal);
  const corpArr = toStringArray(corpVal);

  if (userArr.length === 0 || corpArr.length === 0) return 5;

  const intersection = userArr.filter(x => corpArr.includes(x));

  if (intersection.length === 0) return 3;

  const userMatch = intersection.length / userArr.length;
  const corpMatch = intersection.length / corpArr.length;
  const avgMatch = (userMatch + corpMatch) / 2;

  if (avgMatch === 1.0) return 10;
  if (avgMatch >= 0.7) return 8;
  if (avgMatch >= 0.5) return 6;
  return 4;
}

/**
 * 생활습관 보너스 (0~5점)
 */
function calculateLifestyleBonus(user, corp) {
  let bonus = 0;

  // 흡연 일치
  if (user.smoke && corp.smoke && user.smoke === corp.smoke) {
    bonus += 1;
  }

  // 음주 일치
  if (user.drunk && corp.drunk && user.drunk === corp.drunk) {
    bonus += 1;
  }

  // 종교 일치
  if (user.religion && corp.religion && user.religion === corp.religion) {
    bonus += 1;
  }

  // 외모 조건 (기업이 요구한 조건을 유저가 만족)
  if (corp.height && user.height && user.height >= corp.height) {
    bonus += 0.5;
  }

  if (corp.body && user.body && user.body === corp.body) {
    bonus += 0.5;
  }

  if (corp.face && user.face && user.face === corp.face) {
    bonus += 1;
  }

  return bonus;
}

// ============================================
// 최종 매칭 점수 계산
// ============================================

/**
 * 가중치 기반 최종 점수 계산
 * @param {object} user - 유저 정보
 * @param {object} corp - 기업 정보
 * @param {number} badgePoints - 배지 점수 (0~13)
 * @returns {object} { total: 최종점수, detail: 세부점수 }
 */
function computeWeightedMatchScore(user, corp, badgePoints = 0) {
  const detailScores = {
    location: calculateLocationScore(user.userLocations, corp.corpLocations),
    job: calculateJobScore(user.selectedJobs, corp.selectedJobs),
    salary: calculateSalaryScore(user.pay, corp.pay),
    age: calculateAgeScore(user.birthdate, corp.target_age),
    workType: calculateWorkTypeScore(user.work_types, corp.work_types),
    career: calculateCareerScore(user.careerCount || 0, corp.career_pref),
    period: calculatePeriodScore(user.period, corp.period),
    mbti: calculateMbtiScore(user.mbti, corp.mbti),
    appeal: calculateAppealScore(user.appeal, corp.appeal),
    jobExp: calculateJobExpScore(user.job_experience, corp.job_experience),
    gender: calculateGenderScore(user.gender, corp.target_gender),
    nationality: calculateNationalityScore(user.nationality, corp.target_nationality),
    education: calculateEducationScore(user.education_level, corp.education_requirement),
  };

  // 가중치 적용 점수 계산 (0~100점 스케일)
  let weightedScore = 0;
  weightedScore += detailScores.location * WEIGHTS.location;
  weightedScore += detailScores.job * WEIGHTS.job;
  weightedScore += detailScores.salary * WEIGHTS.salary;
  weightedScore += detailScores.age * WEIGHTS.age;
  weightedScore += detailScores.workType * WEIGHTS.workType;
  weightedScore += detailScores.career * WEIGHTS.career;
  weightedScore += detailScores.period * WEIGHTS.period;
  weightedScore += detailScores.mbti * WEIGHTS.mbti;
  weightedScore += detailScores.appeal * WEIGHTS.appeal;
  weightedScore += detailScores.jobExp * WEIGHTS.jobExp;
  weightedScore += detailScores.gender * WEIGHTS.gender;
  weightedScore += detailScores.nationality * WEIGHTS.nationality;
  weightedScore += detailScores.education * WEIGHTS.education;

  // 100점 만점으로 스케일링
  weightedScore = weightedScore * 10;

  // 배지 점수 추가
  const totalWithBadge = weightedScore + badgePoints;

  // 생활습관 보너스 추가
  const lifestyleBonus = calculateLifestyleBonus(user, corp);
  const finalScore = totalWithBadge + lifestyleBonus;

  return {
    total: Math.round(finalScore * 10) / 10, // 소수점 1자리
    weightedBase: Math.round(weightedScore * 10) / 10,
    badgePoints: badgePoints,
    lifestyleBonus: lifestyleBonus,
    detail: detailScores,
  };
}

// ============================================
// 내보내기
// ============================================
module.exports = {
  // 가중치
  WEIGHTS,

  // 개별 점수 함수
  calculateLocationScore,
  calculateSalaryScore,
  calculateAgeScore,
  calculateCareerScore,
  calculateWorkTypeScore,
  calculatePeriodScore,
  calculateJobScore,
  calculateMbtiScore,
  calculateAppealScore,
  calculateJobExpScore,
  calculateGenderScore,
  calculateNationalityScore,
  calculateEducationScore,
  calculateLifestyleBonus,

  // 최종 점수 계산
  computeWeightedMatchScore,

  // 유틸리티
  toStringArray,
  parseLocation,
};
