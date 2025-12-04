/**
 * ============================================
 * 개선된 매칭 알고리즘 v2.0
 * ============================================
 *
 * 주요 개선 사항:
 * 1. 필수 조건과 선호 조건 분리 (차등 가중치)
 * 2. 불일치 시 0점 처리 (기존 3점 → 0점)
 * 3. 급여 비교 로직 추가
 * 4. 양방향 매칭 점수 고려
 * 5. 위치 인접 지역 계산
 * 6. 추천 등급 분류 (S/A/B/C)
 */

/**
 * 헬퍼 함수들
 */

// 문자열/배열 변환
function toStringArray(value) {
  if (typeof value === "string") {
    if (value.trim().startsWith("[") && value.trim().endsWith("]")) {
      try {
        const parsed = JSON.parse(value);
        if (Array.isArray(parsed)) {
          return parsed.map((s) => (typeof s === "string" ? s.trim().toLowerCase() : s));
        }
      } catch (e) {
        console.error("JSON 파싱 실패:", e);
      }
    }
    return value.split(",").map((s) => s.trim().toLowerCase());
  } else if (Array.isArray(value)) {
    return value.map((item) => (typeof item === "string" ? item.trim().toLowerCase() : item));
  } else {
    return [];
  }
}

// 위치 파싱
function parseLocation(locationStr) {
  if (!locationStr) return { sido: null, sigungu: null };
  const parts = locationStr.trim().split(/\s+/);
  return {
    sido: parts[0] || null,
    sigungu: parts[1] || null,
  };
}

// 급여 파싱 (예: "4000만원" → 4000, "400만원" → 400)
function parseSalary(salaryStr) {
  if (!salaryStr) return 0;
  const str = String(salaryStr).replace(/[^0-9]/g, "");
  return parseInt(str) || 0;
}

/**
 * ============================================
 * 1. 필수 조건 매칭 (Must-Have)
 * ============================================
 */

/**
 * 위치 매칭 점수 (0~20점)
 * - 시도+시군구 일치: 20점
 * - 시도만 일치: 13점
 * - 인접 지역: 7점
 * - 불일치: 0점
 */
function scoreLocation(userLocations, corpLocations) {
  const userLocs = toStringArray(userLocations).map(parseLocation);
  const corpLocs = toStringArray(corpLocations).map(parseLocation);

  if (userLocs.length === 0 || corpLocs.length === 0) return 0;

  let maxScore = 0;

  for (const uLoc of userLocs) {
    for (const cLoc of corpLocs) {
      let score = 0;

      // 시도+시군구 완전 일치
      if (uLoc.sido === cLoc.sido && uLoc.sigungu === cLoc.sigungu) {
        score = 20;
      }
      // 시도만 일치
      else if (uLoc.sido === cLoc.sido) {
        score = 13;
      }
      // 인접 지역 (서울-경기, 부산-경남 등)
      else if (isAdjacentRegion(uLoc.sido, cLoc.sido)) {
        score = 7;
      }

      maxScore = Math.max(maxScore, score);
    }
  }

  return maxScore;
}

// 인접 지역 판단
function isAdjacentRegion(sido1, sido2) {
  const adjacentPairs = [
    ["서울특별시", "경기도"],
    ["서울특별시", "인천광역시"],
    ["경기도", "인천광역시"],
    ["부산광역시", "경상남도"],
    ["대구광역시", "경상북도"],
    ["광주광역시", "전라남도"],
    ["대전광역시", "충청남도"],
    ["울산광역시", "경상남도"],
  ];

  return adjacentPairs.some(
    ([a, b]) =>
      (sido1?.includes(a) && sido2?.includes(b)) ||
      (sido1?.includes(b) && sido2?.includes(a))
  );
}

/**
 * 직무 매칭 점수 (0~18점)
 * - 완전 일치: 18점
 * - 부분 일치 (높은 일치율): 14점
 * - 부분 일치 (낮은 일치율): 10점
 * - 같은 카테고리: 8점
 * - 유사 직무: 6점
 * - 불일치: 0점
 */
function scoreJob(userJobs, corpJobs) {
  const uJobs = toStringArray(userJobs);
  const cJobs = toStringArray(corpJobs);

  if (uJobs.length === 0 || cJobs.length === 0) return 0;

  // 교집합 개수
  const intersection = uJobs.filter((job) => cJobs.includes(job));

  // 완전 일치
  if (intersection.length === uJobs.length && intersection.length === cJobs.length) {
    return 18;
  }

  // 부분 일치 - 일치율 계산
  if (intersection.length > 0) {
    const matchRate = intersection.length / Math.max(uJobs.length, cJobs.length);
    if (matchRate >= 0.7) return 14;  // 70% 이상 일치
    return 10;  // 70% 미만 일치
  }

  // ✅ 같은 카테고리 체크 (예: "IT/개발 앱개발" vs "IT/개발 프론트엔드")
  if (hasSameCategory(uJobs, cJobs)) {
    return 8;
  }

  // 유사 직무 체크
  if (hasSimilarJob(uJobs, cJobs)) {
    return 6;
  }

  return 0;
}

// ✅ 같은 카테고리인지 판단 (카테고리는 첫 번째 공백 이전 문자열)
function hasSameCategory(userJobs, corpJobs) {
  // 카테고리 추출 함수
  const extractCategory = (job) => {
    const parts = job.trim().split(' ');
    return parts.length > 1 ? parts[0] : job;
  };

  const userCategories = userJobs.map(extractCategory);
  const corpCategories = corpJobs.map(extractCategory);

  // 카테고리가 하나라도 일치하면 true
  return userCategories.some((uCat) => corpCategories.includes(uCat));
}

// 유사 직무 판단 (예: 웹개발자 ↔ 프론트엔드개발자)
function hasSimilarJob(userJobs, corpJobs) {
  const similarGroups = [
    ["웹개발자", "프론트엔드개발자", "백엔드개발자", "풀스택개발자"],
    ["디자이너", "ui/ux디자이너", "그래픽디자이너", "웹디자이너"],
    ["마케터", "디지털마케터", "퍼포먼스마케터", "콘텐츠마케터"],
  ];

  for (const group of similarGroups) {
    const userHas = userJobs.some((job) => group.some((g) => job.includes(g)));
    const corpHas = corpJobs.some((job) => group.some((g) => job.includes(g)));
    if (userHas && corpHas) return true;
  }

  return false;
}

/**
 * 근무 형태 매칭 점수 (0~10점)
 * - 완전 일치: 10점
 * - 부분 일치: 7점
 * - 불일치: 0점
 */
function scoreWorkType(userWorkTypes, corpWorkTypes) {
  const uTypes = toStringArray(userWorkTypes);
  const cTypes = toStringArray(corpWorkTypes);

  if (uTypes.length === 0 || cTypes.length === 0) return 0;

  const intersection = uTypes.filter((type) => cTypes.includes(type));

  // 완전 일치
  if (intersection.length === uTypes.length && intersection.length === cTypes.length) {
    return 10;
  }

  // 부분 일치
  if (intersection.length > 0) {
    return 7;
  }

  return 0;
}

/**
 * 급여 매칭 점수 (0~10점)
 * - 희망급여 ≤ 제시급여: 10점
 * - 희망급여 × 0.95 ≤ 제시급여: 9점
 * - 희망급여 × 0.9 ≤ 제시급여: 7점
 * - 희망급여 × 0.85 ≤ 제시급여: 5점
 * - 희망급여 × 0.8 ≤ 제시급여: 3점
 * - 그 외: 0점
 */
function scoreSalary(userSalary, corpSalary) {
  const userPay = parseSalary(userSalary);
  const corpPay = parseSalary(corpSalary);

  if (userPay === 0 || corpPay === 0) return 5; // 급여 정보 없으면 중립

  if (corpPay >= userPay) return 10;        // 100% 이상
  if (corpPay >= userPay * 0.95) return 9;  // 95~99%
  if (corpPay >= userPay * 0.9) return 7;   // 90~94%
  if (corpPay >= userPay * 0.85) return 5;  // 85~89%
  if (corpPay >= userPay * 0.8) return 3;   // 80~84%

  return 0;  // 80% 미만
}

/**
 * ============================================
 * 2. 선호 조건 매칭 (Nice-to-Have)
 * ============================================
 */

/**
 * 경력 매칭 점수 (0~8점)
 * - 보유 경력 ≥ 요구 경력: 8점
 * - 보유 경력 ≥ 요구 경력 × 0.9: 6점
 * - 보유 경력 ≥ 요구 경력 × 0.8: 4점
 * - 그 외: 0점
 */
function scoreCareer(userCareerCount, corpCareerRequired) {
  // 경력 무관이면 만점
  if (!corpCareerRequired || corpCareerRequired === "무관" || corpCareerRequired === 0) {
    return 8;
  }

  const requiredYears = parseInt(corpCareerRequired) || 0;
  const userYears = parseInt(userCareerCount) || 0;

  if (userYears >= requiredYears) return 8;
  if (userYears >= requiredYears * 0.9) return 6;
  if (userYears >= requiredYears * 0.8) return 4;

  return 0;
}

/**
 * 어필 키워드 매칭 점수 (0~7점)
 */
function scoreAppeal(userAppeal, corpAppeal) {
  return scoreArray(userAppeal, corpAppeal, 7, 5);
}

/**
 * 직무 경험 키워드 매칭 점수 (0~7점)
 */
function scoreJobExperience(userExp, corpExp) {
  return scoreArray(userExp, corpExp, 7, 5);
}

/**
 * MBTI 매칭 점수 (0~5점)
 */
function scoreMBTI(userMbti, corpMbti) {
  if (!userMbti || !corpMbti) return 0;

  const u = String(userMbti).trim().toUpperCase();
  const c = String(corpMbti).trim().toUpperCase();

  if (u === c) return 5;
  if (u.slice(0, 2) === c.slice(0, 2)) return 3;

  return 0;
}

/**
 * 배열 비교 공통 함수
 */
function scoreArray(userVal, corpVal, fullScore, partialScore) {
  const uArr = toStringArray(userVal);
  const cArr = toStringArray(corpVal);

  if (uArr.length === 0 || cArr.length === 0) return 0;

  const intersection = uArr.filter((item) => cArr.includes(item));

  // 완전 일치
  if (intersection.length === uArr.length && intersection.length === cArr.length) {
    return fullScore;
  }

  // 부분 일치
  if (intersection.length > 0) {
    return partialScore;
  }

  return 0;
}

/**
 * ============================================
 * 3. 종합 매칭 점수 계산
 * ============================================
 */

/**
 * 개선된 매칭 점수 계산 함수
 *
 * @param {Object} user - 유저 데이터
 * @param {Object} corp - 기업 데이터
 * @param {Number} userCareerCount - 유저 경력 연수
 * @param {Number} badgePoints - 배지 점수 (0~13)
 * @returns {Object} { total, detail, grade }
 */
function computeImprovedMatchScore(user, corp, userCareerCount, badgePoints = 0) {
  const detailScores = {
    // 필수 조건 (58점)
    location: scoreLocation(user.userLocations, corp.corpLocations),  // 20점
    job: scoreJob(user.userJobs, corp.corpJobs),  // 18점
    workType: scoreWorkType(user.userWorkTypes, corp.corpWorkTypes),  // 10점
    salary: scoreSalary(user.userPay, corp.workPay),  // 10점

    // 선호 조건 (27점)
    career: scoreCareer(userCareerCount, corp.careerNoPref),  // 8점
    appeal: scoreAppeal(user.userAppeal, corp.corpAppeal),  // 7점
    jobExp: scoreJobExperience(user.userExp, corp.corpExp),  // 7점
    mbti: scoreMBTI(user.userMbti, corp.corpMbti),  // 5점

    // 보너스 (13점)
    badge: badgePoints,
  };

  // 총점 계산
  const total = Object.values(detailScores).reduce((sum, score) => sum + score, 0);

  // 등급 분류 (총점 범위 0~98점)
  let grade = "C";
  if (total >= 85) grade = "S";
  else if (total >= 70) grade = "A";
  else if (total >= 55) grade = "B";

  // 필수 조건 미달 체크
  const isDisqualified =
    detailScores.salary === 0 ||
    detailScores.location === 0 ||
    detailScores.job === 0;

  if (isDisqualified) {
    grade = "X"; // 추천 제외
  }

  return {
    total,
    detail: detailScores,
    grade,
  };
}

/**
 * ============================================
 * 4. 양방향 매칭 점수 계산
 * ============================================
 */

/**
 * 유저→기업, 기업→유저 양방향 점수를 종합
 *
 * @param {Number} userToCorpScore - 유저 입장 점수
 * @param {Number} corpToUserScore - 기업 입장 점수
 * @returns {Number} 최종 종합 점수
 */
function computeBidirectionalScore(userToCorpScore, corpToUserScore) {
  // 산술 평균
  const avgScore = (userToCorpScore + corpToUserScore) / 2;

  // 조화 평균 (한쪽이 너무 낮으면 페널티)
  const harmonicMean =
    userToCorpScore + corpToUserScore > 0
      ? (2 * userToCorpScore * corpToUserScore) / (userToCorpScore + corpToUserScore)
      : 0;

  // 최종 점수 = 산술평균 70% + 조화평균 30%
  return avgScore * 0.7 + harmonicMean * 0.3;
}

/**
 * ============================================
 * 5. 우선순위 부스팅
 * ============================================
 */

/**
 * 추가 가산점 계산
 */
function calculateBoost(profile) {
  let boost = 0;

  // 최근 활동 (7일 이내)
  if (profile.lastActiveDate) {
    const daysSinceActive = (Date.now() - new Date(profile.lastActiveDate)) / (1000 * 60 * 60 * 24);
    if (daysSinceActive <= 7) boost += 5;
  }

  // 프로필 완성도 (90% 이상)
  if (profile.profileCompleteness >= 90) boost += 3;

  // 응답률 (70% 이상)
  if (profile.responseRate >= 70) boost += 2;

  return boost;
}

module.exports = {
  computeImprovedMatchScore,
  computeBidirectionalScore,
  calculateBoost,
  scoreLocation,
  scoreJob,
  scoreWorkType,
  scoreSalary,
  scoreCareer,
  scoreAppeal,
  scoreJobExperience,
  scoreMBTI,
};
