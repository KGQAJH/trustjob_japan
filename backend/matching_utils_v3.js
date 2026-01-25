/**
 * ============================================
 * 개선된 매칭 알고리즘 v3.0
 * ============================================
 *
 * v2.0 대비 주요 개선사항:
 * 1. 교집합 기반 점수 산정 방식 강화
 * 2. Jaccard similarity + Coverage 혼합 방식 적용
 * 3. 매칭 상세 로깅 추가 (교집합 내용 표시)
 * 4. 세분화된 점수 체계 (0, 2, 4, 6, 8, 10점)
 *
 * 최종 점수: 0~118점
 */

// ============================================
// 가중치 정의 (v2.0과 동일 유지)
// ============================================
const WEIGHTS = {
  // 필수 조건 (50%)
  location: 0.16,     // 16% - 위치 (18% → 16%)
  job: 0.16,          // 16% - 직무 (18% → 16%)
  salary: 0.11,       // 11% - 급여 조건 (12% → 11%)
  age: 0.07,          // 7% - 나이 적합도

  // 중요 조건 (18%)
  workType: 0.07,     // 7% - 근무 형태 (8% → 7%)
  career: 0.06,       // 6% - 경력 연차 (8% → 6%)
  period: 0.05,       // 5% - 근무 기간

  // 선호 조건 (7%)
  mbti: 0.02,         // 2% - MBTI (3% → 2%)
  appeal: 0.02,       // 2% - 어필 키워드
  jobExp: 0.02,       // 2% - 직무 경험 (3% → 2%)
  gender: 0.01,       // 1% - 성별 선호

  // v3.1 키워드 매칭 (15%)
  careerKeyword: 0.10,    // 10% - 경력 내용-직종 키워드 매칭
  selfIntroKeyword: 0.05, // 5% - 자기소개 키워드 매칭

  // v3.2 AI 임베딩 유사도 (10%)
  embeddingSimilarity: 0.10, // 10% - OpenAI 임베딩 기반 의미적 유사도

  // 보너스 (점수에 직접 가산)
  badge: 1.0,         // 배지 점수 그대로 추가
  lifestyle: 0.5,     // 생활습관 일치 보너스
};

// ============================================
// 유틸리티 함수
// ============================================

/**
 * 배열로 변환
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
 * "서울특별시 강남구" → {sido: "서울특별시", sgg: "강남구"}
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
 * 인접 시/도 체크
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
 * 위치 점수 (0~10점) - v2.0과 동일
 */
function calculateLocationScore(userLocations, corpLocations) {
  const userLocs = toStringArray(userLocations);
  const corpLocs = toStringArray(corpLocations);

  if (userLocs.length === 0 || corpLocs.length === 0) return 0;

  let maxScore = 0;
  let matchedLocation = null;

  for (const userLoc of userLocs) {
    for (const corpLoc of corpLocs) {
      const user = parseLocation(userLoc);
      const corp = parseLocation(corpLoc);

      let score = 0;

      // 같은 동
      if (user.dong && corp.dong && user.dong === corp.dong) {
        score = 10;
        matchedLocation = `${user.sido} ${user.sgg} ${user.dong}`;
      }
      // 같은 구/시
      else if (user.sgg && corp.sgg && user.sgg === corp.sgg) {
        score = 8;
        matchedLocation = `${user.sido} ${user.sgg}`;
      }
      // 같은 시/도
      else if (user.sido && corp.sido && user.sido === corp.sido) {
        score = 5;
        matchedLocation = user.sido;
      }
      // 인접 시/도
      else if (user.sido && corp.sido && isAdjacentSido(user.sido, corp.sido)) {
        score = 3;
        matchedLocation = `${user.sido} ↔ ${corp.sido} (인접)`;
      }

      if (score > maxScore) {
        maxScore = score;
      }
    }
  }

  console.log(`[LOCATION] 점수=${maxScore}, 매칭위치=${matchedLocation || '없음'}`);
  return maxScore;
}

/**
 * 급여 점수 (0~10점) - v3.0 개선: 문자열 매칭 지원
 */
function calculateSalaryScore(userPay, corpPay) {
  if (!userPay || !corpPay) return 5;

  // 문자열 정규화 (공백 제거, 소문자 변환)
  const userPayStr = String(userPay).replace(/\s+/g, '').toLowerCase();
  const corpPayStr = String(corpPay).replace(/\s+/g, '').toLowerCase();

  // 완전 일치
  if (userPayStr === corpPayStr) {
    console.log(`[SALARY] User="${userPay}", Corp="${corpPay}", 완전일치, 점수=10`);
    return 10;
  }

  // "상관없음" 또는 "무관" 체크
  const flexibleTerms = ['상관없음', '상관없다', '무관'];
  const userFlexible = flexibleTerms.some(term => userPayStr.includes(term));
  const corpFlexible = flexibleTerms.some(term => corpPayStr.includes(term));

  if (userFlexible || corpFlexible) {
    console.log(`[SALARY] User="${userPay}", Corp="${corpPay}", 무관조건, 점수=10`);
    return 10;
  }

  // "협의" 체크
  if (userPayStr.includes('협의') && corpPayStr.includes('협의')) {
    console.log(`[SALARY] User="${userPay}", Corp="${corpPay}", 협의일치, 점수=10`);
    return 10;
  }

  // 숫자로 변환 시도
  const userNum = parseFloat(userPay);
  const corpNum = parseFloat(corpPay);

  // 둘 다 숫자가 아니면 부분 일치 체크
  if (isNaN(userNum) || isNaN(corpNum)) {
    // "최저시급" 등 부분 일치
    if (userPayStr.includes('최저') && corpPayStr.includes('최저')) {
      console.log(`[SALARY] User="${userPay}", Corp="${corpPay}", 부분일치(최저), 점수=8`);
      return 8;
    }
    console.log(`[SALARY] User="${userPay}", Corp="${corpPay}", 매칭불가(문자열), 점수=5`);
    return 5;
  }

  // 숫자 비교
  const diff = Math.abs(userNum - corpNum);
  const diffPercent = (diff / Math.max(userNum, corpNum)) * 100;

  let score = 0;
  if (diffPercent === 0) score = 10;
  else if (diffPercent <= 5) score = 9;
  else if (diffPercent <= 10) score = 7;
  else if (diffPercent <= 15) score = 5;
  else if (diffPercent <= 20) score = 3;

  console.log(`[SALARY] User=${userNum}, Corp=${corpNum}, 차이=${diffPercent.toFixed(1)}%, 점수=${score}`);
  return score;
}

/**
 * 나이 점수 (0~10점) - v3.0 개선: "20대", "30대" 형식 지원
 */
function calculateAgeScore(userBirthdate, corpAgeRange) {
  if (!userBirthdate || !corpAgeRange) return 5;

  const today = new Date();
  const birthDate = new Date(userBirthdate);
  let userAge = today.getFullYear() - birthDate.getFullYear();
  const monthDiff = today.getMonth() - birthDate.getMonth();
  if (monthDiff < 0 || (monthDiff === 0 && today.getDate() < birthDate.getDate())) {
    userAge--;
  }

  let ageRanges = toStringArray(corpAgeRange);
  if (ageRanges.length === 0) return 5;

  let maxScore = 0;

  for (const range of ageRanges) {
    if (range === '무관' || range === '연령무관' || range.includes('상관없') || range.includes('상관 없')) {
      console.log(`[AGE] User=${userAge}세, Corp=무관, 점수=10`);
      return 10;
    }

    let min, max;

    // "20대", "30대" 형식 처리
    const decadeMatch = range.match(/(\d+)대/);
    if (decadeMatch) {
      const decade = parseInt(decadeMatch[1], 10);
      min = decade;
      max = decade + 9;
    } else {
      // "20~29" 형식 처리
      const rangeMatch = range.match(/(\d+)~(\d+)/);
      if (!rangeMatch) continue;
      min = parseInt(rangeMatch[1], 10);
      max = parseInt(rangeMatch[2], 10);
    }

    let score = 0;

    if (userAge >= min && userAge <= max) {
      score = 10;
    } else {
      const diff = userAge < min ? min - userAge : userAge - max;
      if (diff <= 2) score = 7;
      else if (diff <= 5) score = 4;
    }

    maxScore = Math.max(maxScore, score);
  }

  console.log(`[AGE] User=${userAge}세, Corp=${corpAgeRange}, 점수=${maxScore}`);
  return maxScore;
}

/**
 * 경력 점수 (0~10점) - v2.0과 동일
 */
function calculateCareerScore(userCareerCount, corpCareerPref) {
  if (!corpCareerPref) return 5;

  const careerPrefStr = String(corpCareerPref).toLowerCase();

  if (careerPrefStr.includes('무관')) {
    console.log(`[CAREER] User=${userCareerCount}년, Corp=무관, 점수=10`);
    return 10;
  }

  if (careerPrefStr.includes('신입')) {
    const score = userCareerCount === 0 ? 10 : 5;
    console.log(`[CAREER] User=${userCareerCount}년, Corp=신입, 점수=${score}`);
    return score;
  }

  const match = careerPrefStr.match(/(\d+)/);
  if (!match) return 5;

  const requiredYears = parseInt(match[1], 10);

  let score = 5;
  if (userCareerCount >= requiredYears) score = 10;
  else if (userCareerCount >= requiredYears - 1) score = 7;
  else {
    const gap = requiredYears - userCareerCount;
    score = Math.max(0, 10 - gap * 3);
  }

  console.log(`[CAREER] User=${userCareerCount}년, Corp=${requiredYears}년 이상, 점수=${score}`);
  return score;
}

/**
 * ✅ 개선된 배열 매칭 점수 (0~10점)
 * Jaccard similarity + User/Corp coverage 혼합 방식
 */
function calculateArrayMatchScore(userVal, corpVal, fieldName = '') {
  const userArr = toStringArray(userVal);
  const corpArr = toStringArray(corpVal);

  if (userArr.length === 0 || corpArr.length === 0) {
    console.log(`[${fieldName}] User 또는 Corp 데이터 없음, 점수=5`);
    return 5;
  }

  // 교집합 계산
  const intersection = userArr.filter(x => corpArr.includes(x));

  if (intersection.length === 0) {
    console.log(`[${fieldName}] 교집합 없음, User=[${userArr.join(', ')}], Corp=[${corpArr.join(', ')}], 점수=0`);
    return 0;
  }

  // Jaccard similarity (교집합 / 합집합)
  const union = new Set([...userArr, ...corpArr]);
  const jaccardSimilarity = intersection.length / union.size;

  // User coverage (교집합 / User 집합)
  const userCoverage = intersection.length / userArr.length;

  // Corp coverage (교집합 / Corp 집합)
  const corpCoverage = intersection.length / corpArr.length;

  // 가중 평균 (User coverage 40%, Corp coverage 30%, Jaccard 30%)
  const weightedSimilarity = (userCoverage * 0.4) + (corpCoverage * 0.3) + (jaccardSimilarity * 0.3);

  // 10점 만점으로 변환
  let score = weightedSimilarity * 10;

  // 세분화된 점수 체계
  if (weightedSimilarity >= 0.95) score = 10;      // 거의 완벽
  else if (weightedSimilarity >= 0.70) score = 8;  // 높은 유사도
  else if (weightedSimilarity >= 0.50) score = 6;  // 중간 유사도
  else if (weightedSimilarity >= 0.30) score = 4;  // 낮은 유사도
  else score = 2;                                  // 약간 겹침

  console.log(
    `[${fieldName}] 교집합=[${intersection.join(', ')}] (${intersection.length}개), ` +
    `Jaccard=${(jaccardSimilarity * 100).toFixed(1)}%, ` +
    `UserCov=${(userCoverage * 100).toFixed(1)}%, ` +
    `CorpCov=${(corpCoverage * 100).toFixed(1)}%, ` +
    `점수=${score}`
  );

  return score;
}

/**
 * ✅ 근무 형태 점수 (0~10점) - 교집합 기반
 */
function calculateWorkTypeScore(userTypes, corpTypes) {
  return calculateArrayMatchScore(userTypes, corpTypes, 'WORK_TYPE');
}

/**
 * ✅ 근무 기간 점수 (0~10점) - 교집합 기반
 */
function calculatePeriodScore(userPeriod, corpPeriod) {
  return calculateArrayMatchScore(userPeriod, corpPeriod, 'PERIOD');
}

/**
 * ✅ 직무 점수 (0~10점) - 부분 매칭 지원
 * 유저: "IT/개발 앱개발" vs 기업: "앱개발" → 매칭됨
 */
function calculateJobScore(userJobs, corpJobs) {
  const userArr = toStringArray(userJobs);
  const corpArr = toStringArray(corpJobs);

  if (userArr.length === 0 || corpArr.length === 0) {
    console.log(`[JOB] User 또는 Corp 데이터 없음, 점수=5`);
    return 5;
  }

  // 부분 매칭: 유저 직무에서 접두어 제거 후 비교
  // "IT/개발 앱개발" → "앱개발"
  const normalizedUserArr = userArr.map(job => {
    const parts = job.split(' ');
    return parts.length > 1 ? parts.slice(1).join(' ') : job;
  });

  // 교집합 계산 (원본 + 정규화된 버전 모두 체크)
  const intersection = [];
  for (const corpJob of corpArr) {
    const corpJobLower = corpJob.toLowerCase().trim();
    for (let i = 0; i < userArr.length; i++) {
      const userJob = userArr[i].toLowerCase().trim();
      const normalizedUserJob = normalizedUserArr[i].toLowerCase().trim();

      // 완전 일치 또는 부분 포함
      if (userJob === corpJobLower ||
          normalizedUserJob === corpJobLower ||
          userJob.includes(corpJobLower) ||
          corpJobLower.includes(normalizedUserJob)) {
        if (!intersection.includes(corpJob)) {
          intersection.push(corpJob);
        }
        break;
      }
    }
  }

  if (intersection.length === 0) {
    // ✅ 같은 카테고리인지 확인 (카테고리 = 첫 번째 공백 이전 문자열)
    const extractCategory = (job) => {
      const parts = job.trim().split(' ');
      return parts.length > 1 ? parts[0].toLowerCase() : job.toLowerCase();
    };

    const userCategories = userArr.map(extractCategory);
    const corpCategories = corpArr.map(extractCategory);

    const hasSameCategory = userCategories.some(uCat => corpCategories.includes(uCat));

    if (hasSameCategory) {
      console.log(`[JOB] 직무 불일치하지만 같은 카테고리, User=[${userArr.join(', ')}], Corp=[${corpArr.join(', ')}], 점수=4`);
      return 4;  // 같은 카테고리면 4점 부여
    }

    console.log(`[JOB] 교집합 없음, User=[${userArr.join(', ')}], Corp=[${corpArr.join(', ')}], 점수=0`);
    return 0;
  }

  // Jaccard similarity 계산
  const union = new Set([...normalizedUserArr, ...corpArr]);
  const jaccardSimilarity = intersection.length / union.size;
  const userCoverage = intersection.length / userArr.length;
  const corpCoverage = intersection.length / corpArr.length;

  const weightedSimilarity = (userCoverage * 0.4) + (corpCoverage * 0.3) + (jaccardSimilarity * 0.3);

  let score = 0;
  if (weightedSimilarity >= 0.95) score = 10;
  else if (weightedSimilarity >= 0.70) score = 8;
  else if (weightedSimilarity >= 0.50) score = 6;
  else if (weightedSimilarity >= 0.30) score = 4;
  else score = 2;

  console.log(
    `[JOB] 교집합=[${intersection.join(', ')}] (${intersection.length}개), ` +
    `UserCov=${(userCoverage * 100).toFixed(1)}%, ` +
    `CorpCov=${(corpCoverage * 100).toFixed(1)}%, ` +
    `점수=${score}`
  );

  return score;
}

/**
 * ✅ MBTI 점수 (0~10점) - 개선된 매칭 로직
 */
function calculateMbtiScore(userMbti, corpMbti) {
  const userMbtis = toStringArray(userMbti);
  const corpMbtis = toStringArray(corpMbti);

  if (userMbtis.length === 0 || corpMbtis.length === 0) {
    console.log(`[MBTI] User 또는 Corp 데이터 없음, 점수=5`);
    return 5;
  }

  let maxScore = 0;
  let matchedMbti = '';

  for (const uMbti of userMbtis) {
    for (const cMbti of corpMbtis) {
      let score = 0;

      // 4글자 완전 일치
      if (uMbti === cMbti) {
        score = 10;
        matchedMbti = uMbti;
      }
      // 앞 2글자 일치
      else if (uMbti.substring(0, 2) === cMbti.substring(0, 2)) {
        score = 7;
        matchedMbti = `${uMbti} ≈ ${cMbti} (앞 2글자 일치)`;
      }
      // 1글자 일치
      else {
        let commonCount = 0;
        for (let i = 0; i < 4; i++) {
          if (uMbti[i] === cMbti[i]) commonCount++;
        }
        if (commonCount >= 1) {
          score = Math.min(4, commonCount * 2);
          matchedMbti = `${uMbti} ≈ ${cMbti} (${commonCount}글자 일치)`;
        }
      }

      if (score > maxScore) {
        maxScore = score;
      }
    }
  }

  console.log(`[MBTI] User=[${userMbtis.join(', ')}], Corp=[${corpMbtis.join(', ')}], 매칭=${matchedMbti || '없음'}, 점수=${maxScore}`);
  return maxScore;
}

/**
 * ✅ 어필 키워드 점수 (0~10점) - 교집합 기반
 */
function calculateAppealScore(userAppeal, corpAppeal) {
  return calculateArrayMatchScore(userAppeal, corpAppeal, 'APPEAL');
}

/**
 * ✅ 직무 경험 점수 (0~10점) - 교집합 기반
 */
function calculateJobExpScore(userJobExp, corpJobExp) {
  return calculateArrayMatchScore(userJobExp, corpJobExp, 'JOB_EXP');
}

/**
 * 성별 점수 (0~10점) - v3.0 개선: 다양한 무관 표현 지원
 */
function calculateGenderScore(userGender, corpGenderPref) {
  // 무관 조건 체크 (다양한 표현 지원)
  if (!corpGenderPref) {
    console.log(`[GENDER] Corp=미지정, 점수=10`);
    return 10;
  }

  const corpPrefLower = String(corpGenderPref).toLowerCase();
  if (corpPrefLower.includes('무관') ||
      corpPrefLower.includes('상관없') ||
      corpPrefLower.includes('상관 없')) {
    console.log(`[GENDER] Corp=${corpGenderPref}(무관), 점수=10`);
    return 10;
  }

  if (userGender === null || userGender === undefined) return 5;

  // 유저 성별 변환 (숫자 → 문자열)
  let userGenderStr = String(userGender);
  if (userGender === 1 || userGenderStr === '1') userGenderStr = '남성';
  if (userGender === 2 || userGenderStr === '2') userGenderStr = '여성';

  // 기업 선호 성별과 비교
  const corpPrefNorm = corpGenderPref.includes('남') ? '남성' :
                       corpGenderPref.includes('여') ? '여성' : corpGenderPref;

  const score = userGenderStr === corpPrefNorm ? 10 : 0;
  console.log(`[GENDER] User=${userGenderStr}, Corp=${corpPrefNorm}, 점수=${score}`);
  return score;
}

/**
 * 국적 점수 (0~10점) - v2.0과 동일
 */
function calculateNationalityScore(userNationality, corpNationalityPref) {
  const userNats = toStringArray(userNationality);
  const corpNats = toStringArray(corpNationalityPref);

  if (corpNats.length === 0 || corpNats.includes('무관')) {
    console.log(`[NATIONALITY] Corp=무관, 점수=10`);
    return 10;
  }
  if (userNats.length === 0) return 5;

  const intersection = userNats.filter(x => corpNats.includes(x));
  const score = intersection.length > 0 ? 10 : 3;
  console.log(`[NATIONALITY] User=[${userNats.join(', ')}], Corp=[${corpNats.join(', ')}], 점수=${score}`);
  return score;
}

/**
 * 학력 점수 (0~10점) - v2.0과 동일
 */
function calculateEducationScore(userEducation, corpEducationReq) {
  if (!corpEducationReq || corpEducationReq === '무관') {
    console.log(`[EDUCATION] Corp=무관, 점수=10`);
    return 10;
  }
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

  let score = 5;
  if (userLevel >= corpLevel) score = 10;
  else if (userLevel === corpLevel - 1) score = 7;
  else score = Math.max(0, 10 - (corpLevel - userLevel) * 3);

  console.log(`[EDUCATION] User=${userEducation} (${userLevel}), Corp=${corpEducationReq} (${corpLevel}), 점수=${score}`);
  return score;
}

/**
 * ✅ v3.1 신규: 경력 내용-직종 키워드 매칭 점수 (0~10점)
 * 유저의 경력 텍스트(회사명, 업무)에서 키워드를 추출하여
 * 기업이 요구하는 직종과 매칭
 */
function calculateCareerKeywordScore(userCareers, corpJobs) {
  // userCareers: [{company, task, duration}, ...]
  // corpJobs: "앱개발,IT기획/PM" 또는 ["앱개발", "IT기획/PM"]

  if (!userCareers || !Array.isArray(userCareers) || userCareers.length === 0) {
    console.log(`[CAREER_KEYWORD] 유저 경력 없음, 점수=5`);
    return 5; // 중립 점수
  }

  const corpJobArr = toStringArray(corpJobs);
  if (corpJobArr.length === 0) {
    console.log(`[CAREER_KEYWORD] 기업 직종 없음, 점수=5`);
    return 5;
  }

  // 경력에서 키워드 추출
  const careerKeywords = [];
  userCareers.forEach(c => {
    if (c.company) {
      // 회사명에서 키워드 추출 (예: "다음커뮤니케이션" → ["다음", "커뮤니케이션"])
      const companyWords = c.company.toLowerCase().replace(/[()]/g, ' ').split(/\s+/).filter(w => w.length > 1);
      careerKeywords.push(...companyWords);
    }
    if (c.task) {
      // 업무에서 키워드 추출 (예: "QA/테스터" → ["qa", "테스터"])
      const taskWords = c.task.toLowerCase().replace(/[/,]/g, ' ').split(/\s+/).filter(w => w.length > 1);
      careerKeywords.push(...taskWords);
    }
  });

  const uniqueCareerKeywords = [...new Set(careerKeywords)];
  if (uniqueCareerKeywords.length === 0) {
    console.log(`[CAREER_KEYWORD] 경력 키워드 추출 실패, 점수=5`);
    return 5;
  }

  // 기업 직종과 매칭
  // 직종 정규화: "IT/개발 앱개발" → "앱개발"
  const normalizedCorpJobs = corpJobArr.map(job => {
    const parts = job.trim().split(' ');
    return parts.length > 1 ? parts.slice(1).join(' ').toLowerCase() : job.toLowerCase();
  });

  // 매칭 체크
  const matchedKeywords = [];
  for (const keyword of uniqueCareerKeywords) {
    for (const corpJob of normalizedCorpJobs) {
      // 부분 일치 또는 포함 관계
      if (corpJob.includes(keyword) || keyword.includes(corpJob) ||
          // 유사어 체크 (개발 ↔ 개발자, 기획 ↔ 기획자, pm ↔ 프로젝트매니저)
          (keyword.includes('개발') && corpJob.includes('개발')) ||
          (keyword.includes('기획') && corpJob.includes('기획')) ||
          (keyword.includes('pm') && (corpJob.includes('pm') || corpJob.includes('기획'))) ||
          (keyword.includes('qa') && (corpJob.includes('qa') || corpJob.includes('테스터'))) ||
          (keyword.includes('디자인') && corpJob.includes('디자인')) ||
          (keyword.includes('마케팅') && corpJob.includes('마케팅')) ||
          (keyword.includes('영업') && corpJob.includes('영업')) ||
          (keyword.includes('서비스') && corpJob.includes('서비스'))) {
        if (!matchedKeywords.includes(keyword)) {
          matchedKeywords.push(keyword);
        }
        break;
      }
    }
  }

  // 점수 계산 (매칭된 키워드 수 기반)
  let score = 0;
  if (matchedKeywords.length >= 3) score = 10;      // 3개 이상 매칭
  else if (matchedKeywords.length === 2) score = 8; // 2개 매칭
  else if (matchedKeywords.length === 1) score = 6; // 1개 매칭
  else score = 2;                                    // 매칭 없음

  console.log(
    `[CAREER_KEYWORD] 경력키워드=[${uniqueCareerKeywords.slice(0, 5).join(', ')}${uniqueCareerKeywords.length > 5 ? '...' : ''}], ` +
    `기업직종=[${normalizedCorpJobs.join(', ')}], ` +
    `매칭=[${matchedKeywords.join(', ') || '없음'}], 점수=${score}`
  );

  return score;
}

/**
 * ✅ v3.1 신규: 자기소개 키워드 매칭 점수 (0~10점)
 * 유저 자기소개와 기업 요구사항에서 키워드를 추출하여 매칭
 */
function calculateSelfIntroKeywordScore(userSelfIntro, corpSelfIntro) {
  // 텍스트에서 의미있는 키워드 추출
  const extractKeywords = (text) => {
    if (!text) return [];
    // 불용어 제거
    const stopWords = ['있는', '하는', '되는', '이', '가', '을', '를', '의', '에', '와', '과', '도', '는', '은', '로', '으로', '에서', '합니다', '입니다', '습니다', '니다'];
    return text.toLowerCase()
      .replace(/[.,;:!?()\[\]{}'"]/g, ' ')
      .split(/\s+/)
      .filter(w => w.length >= 2 && !stopWords.includes(w));
  };

  const userKeywords = extractKeywords(userSelfIntro);
  const corpKeywords = extractKeywords(corpSelfIntro);

  if (userKeywords.length === 0 || corpKeywords.length === 0) {
    console.log(`[SELF_INTRO_KEYWORD] 키워드 부족 (유저=${userKeywords.length}, 기업=${corpKeywords.length}), 점수=5`);
    return 5;
  }

  // 매칭 키워드 찾기
  const matchedKeywords = userKeywords.filter(uk =>
    corpKeywords.some(ck => ck.includes(uk) || uk.includes(ck))
  );

  const uniqueMatched = [...new Set(matchedKeywords)];

  // 점수 계산
  let score = 0;
  if (uniqueMatched.length >= 5) score = 10;      // 5개 이상 매칭
  else if (uniqueMatched.length >= 3) score = 8;  // 3~4개 매칭
  else if (uniqueMatched.length >= 1) score = 6;  // 1~2개 매칭
  else score = 2;                                  // 매칭 없음

  console.log(
    `[SELF_INTRO_KEYWORD] 유저키워드=${userKeywords.length}개, 기업키워드=${corpKeywords.length}개, ` +
    `매칭=[${uniqueMatched.slice(0, 5).join(', ') || '없음'}${uniqueMatched.length > 5 ? '...' : ''}], 점수=${score}`
  );

  return score;
}

/**
 * ✅ v3.2 신규: 임베딩 유사도 점수 계산 (0~10점)
 * 저장된 임베딩 벡터를 사용하여 코사인 유사도 계산
 * API 호출 없음 - 로컬 계산만
 */
function calculateEmbeddingSimilarityScore(userEmbedding, corpEmbedding) {
  if (!userEmbedding || !corpEmbedding) {
    console.log(`[EMBEDDING] 임베딩 없음, 점수=5`);
    return 5; // 중립 점수
  }

  // 코사인 유사도 계산
  let dotProduct = 0;
  let normA = 0;
  let normB = 0;

  for (let i = 0; i < userEmbedding.length; i++) {
    dotProduct += userEmbedding[i] * corpEmbedding[i];
    normA += userEmbedding[i] * userEmbedding[i];
    normB += corpEmbedding[i] * corpEmbedding[i];
  }

  if (normA === 0 || normB === 0) {
    console.log(`[EMBEDDING] 영벡터, 점수=5`);
    return 5;
  }

  const similarity = dotProduct / (Math.sqrt(normA) * Math.sqrt(normB));

  // 유사도를 0~10 점수로 변환
  // 코사인 유사도는 보통 0.5~0.9 범위에 분포
  let score = 0;
  if (similarity >= 0.85) score = 10;      // 매우 유사
  else if (similarity >= 0.75) score = 8;  // 높은 유사도
  else if (similarity >= 0.65) score = 6;  // 중간 유사도
  else if (similarity >= 0.55) score = 4;  // 낮은 유사도
  else if (similarity >= 0.45) score = 2;  // 약간 유사
  else score = 0;                           // 거의 무관

  console.log(`[EMBEDDING] 코사인유사도=${(similarity * 100).toFixed(1)}%, 점수=${score}`);
  return score;
}

/**
 * 생활습관 보너스 (0~5점) - v2.0과 동일
 */
function calculateLifestyleBonus(user, corp) {
  let bonus = 0;
  const matches = [];

  if (user.smoke && corp.smoke && user.smoke === corp.smoke) {
    bonus += 1;
    matches.push(`흡연:${user.smoke}`);
  }

  if (user.drunk && corp.drunk && user.drunk === corp.drunk) {
    bonus += 1;
    matches.push(`음주:${user.drunk}`);
  }

  if (user.religion && corp.religion && user.religion === corp.religion) {
    bonus += 1;
    matches.push(`종교:${user.religion}`);
  }

  if (corp.height && user.height && user.height >= corp.height) {
    bonus += 0.5;
    matches.push(`키:${user.height}≥${corp.height}`);
  }

  if (corp.body && user.body && user.body === corp.body) {
    bonus += 0.5;
    matches.push(`체형:${user.body}`);
  }

  if (corp.face && user.face && user.face === corp.face) {
    bonus += 1;
    matches.push(`얼굴:${user.face}`);
  }

  console.log(`[LIFESTYLE] 일치=[${matches.join(', ')}], 보너스=${bonus}`);
  return bonus;
}

// ============================================
// 최종 매칭 점수 계산
// ============================================

/**
 * ✅ v3.2 가중치 기반 최종 점수 계산
 * v3.1: 경력 키워드 매칭, 자기소개 키워드 매칭
 * v3.2: AI 임베딩 유사도 추가
 */
function computeWeightedMatchScore(user, corp, badgePoints = 0) {
  console.log('\n========== 매칭 점수 계산 시작 (v3.2) ==========');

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
    // v3.1 키워드 매칭
    careerKeyword: calculateCareerKeywordScore(user.careers, corp.selectedJobs),
    selfIntroKeyword: calculateSelfIntroKeywordScore(user.self_intro, corp.self_intro),
    // v3.2 AI 임베딩 유사도
    embeddingSimilarity: calculateEmbeddingSimilarityScore(user.embedding, corp.embedding),
  };

  // 가중치 적용 점수 계산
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
  // v3.1 키워드 매칭
  weightedScore += detailScores.careerKeyword * WEIGHTS.careerKeyword;
  weightedScore += detailScores.selfIntroKeyword * WEIGHTS.selfIntroKeyword;
  // v3.2 AI 임베딩
  weightedScore += detailScores.embeddingSimilarity * WEIGHTS.embeddingSimilarity;

  // 100점 만점으로 스케일링
  weightedScore = weightedScore * 10;

  // 배지 점수 추가
  const totalWithBadge = weightedScore + badgePoints;

  // 생활습관 보너스 추가
  const lifestyleBonus = calculateLifestyleBonus(user, corp);
  const finalScore = totalWithBadge + lifestyleBonus;

  console.log(`[FINAL] 기본점수=${weightedScore.toFixed(1)}, 배지=${badgePoints}, 생활습관=${lifestyleBonus}, 최종=${finalScore.toFixed(1)}`);
  console.log('========== 매칭 점수 계산 종료 (v3.2) ==========\n');

  return {
    total: Math.round(finalScore * 10) / 10,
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
  WEIGHTS,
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
  // v3.1 키워드 매칭
  calculateCareerKeywordScore,
  calculateSelfIntroKeywordScore,
  // v3.2 AI 임베딩
  calculateEmbeddingSimilarityScore,
  computeWeightedMatchScore,
  toStringArray,
  parseLocation,
};
