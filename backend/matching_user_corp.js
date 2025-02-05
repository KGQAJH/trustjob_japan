// matching.js
const express = require("express");
const router = express.Router();
const db = require("./db");

/**
 * 헬퍼 함수:
 *  - 문자열이면 콤마로 split 후 trim
 *  - 배열이면 그대로 반환
 *  - 그 외(null, number 등)은 빈 배열
 */
function toStringArray(value) {
  if (typeof value === "string") {
    return value.split(",").map((s) => s.trim());
  } else if (Array.isArray(value)) {
    return value;
  } else {
    return [];
  }
}

/**
 * 위치 파싱 함수 (예: "서울특별시 강남구" → { sido: "서울특별시", sgg: "강남구" })
 * 실제 로직은 프로젝트 상황에 맞게 구현
 */
function parseLocation(locationStr) {
  if (!locationStr) return { sido: null, sgg: null };
  const parts = locationStr.trim().split(/\s+/);
  const sido = parts[0] || null;
  const sgg = parts[1] || null;
  return { sido, sgg };
}

/**
 * MBTI 매칭 함수 (예시)
 */
function getMbtiScore(userMbti, corpMbti) {
  if (!corpMbti) {
    // 회사가 MBTI를 지정 안 했으면 만점 or 0점 (정책 결정)
    return 5;
  }
  if (userMbti === corpMbti) return 5;
  let matchCount = 0;
  for (let i = 0; i < Math.min(userMbti?.length || 0, corpMbti.length); i++) {
    if (userMbti[i] === corpMbti[i]) matchCount++;
  }
  if (matchCount >= 2) return 3;
  return 0;
}

/**
 * 메인 매칭 함수: user & corp 정보 + userCareerCount → 최종 score
 */
function computeMatchScore(user, corp, userCareerCount) {
  let score = 0;

  // (1) 경력 점수
  const careerScore = Math.min(userCareerCount, 5);
  score += careerScore;

  // (2) 위치 매칭
  if (user.userLocations && corp.corpLocations) {
    const userLocArr = toStringArray(user.userLocations); 
    const corpLocArr = toStringArray(corp.corpLocations);

    let maxLocationScore = 0;
    userLocArr.forEach((uLocStr) => {
      const { sido: uSido, sgg: uSgg } = parseLocation(uLocStr);
      corpLocArr.forEach((cLocStr) => {
        const { sido: cSido, sgg: cSgg } = parseLocation(cLocStr);

        let locScore = 0;
        if (uSgg && cSgg && uSgg === cSgg && uSido === cSido) {
          locScore = 10; // 시/군/구 완전 동일
        } else if (uSido && cSido && uSido === cSido) {
          locScore = 5;  // 시/도만 동일
        }
        if (locScore > maxLocationScore) {
          maxLocationScore = locScore;
        }
      });
    });
    score += maxLocationScore;
  }

  // (3) 직무 매칭
  if (user.userJobs && corp.corpJobs) {
    const userJobsArr = toStringArray(user.userJobs);
    const corpJobsArr = toStringArray(corp.corpJobs);
    let common = 0;
    userJobsArr.forEach((uj) => {
      if (corpJobsArr.includes(uj)) common++;
    });
    // 예: 공통 1개당 3점, 최대 9점
    score += Math.min(common * 3, 9);
  } else if (corp.careerNoPref) {
    // 회사가 직무 무관
    score += 5;
  }

  // (4) 근무 형태
  if (user.userWorkTypes && corp.corpWorkTypes) {
    const userWorkArr = toStringArray(user.userWorkTypes);
    const corpWorkArr = toStringArray(corp.corpWorkTypes);
    const intersection = userWorkArr.filter((x) => corpWorkArr.includes(x));
    if (intersection.length > 0) {
      score += 5;
    }
  } else if (corp.careerNoPref) {
    score += 5;
  }

  // (5) MBTI
  const mbtiScore = getMbtiScore(user.userMbti, corp.corpMbti);
  score += mbtiScore;

  // (6) 어필 키워드
  if (user.userAppeal && corp.corpAppeal) {
    const userAppeals = toStringArray(user.userAppeal);
    const corpAppeals = toStringArray(corp.corpAppeal);
    let commonAppeal = 0;
    userAppeals.forEach((ua) => {
      if (corpAppeals.includes(ua)) {
        commonAppeal++;
      }
    });
    score += commonAppeal;
  }

  // (7) 직무경험 키워드
  if (user.userExp && corp.corpExp) {
    const userExpArr = toStringArray(user.userExp);
    const corpExpArr = toStringArray(corp.corpExp);
    let matchCount = 0;
    userExpArr.forEach((ue) => {
      if (corpExpArr.includes(ue)) matchCount++;
    });
    score += matchCount;
  }

  // (8) 근무 시작 날짜
  if (!corp.workDate || corp.workDate === "내규") {
    score += 5;
  } else if (user.userDate) {
    const userStart = new Date(user.userDate);
    const corpStart = new Date(corp.workDate);
    const diffMs = Math.abs(userStart - corpStart);
    const diffDays = diffMs / (1000 * 60 * 60 * 24);
    if (diffDays <= 7) score += 5;
    else if (diffDays <= 14) score += 3;
  }

  // (9) 급여
  if (!corp.workPay || corp.workPay === "내규") {
    score += 5;
  } else if (user.userPay) {
    const corpPayNum = parseInt(corp.workPay, 10);
    const userPayNum = parseInt(user.userPay, 10);
    if (!isNaN(corpPayNum) && !isNaN(userPayNum)) {
      const diffRatio = Math.abs(userPayNum - corpPayNum) / corpPayNum;
      if (diffRatio <= 0.1) score += 5;
      else if (diffRatio <= 0.2) score += 3;
    }
  }

  // (10) 근무 기간
  if (!corp.workPeriod || corp.workPeriod === "내규") {
    score += 5;
  } else if (user.userPeriod) {
    const corpPeriod = parseInt(corp.workPeriod, 10);
    const userPeriod = parseInt(user.userPeriod, 10);
    if (!isNaN(corpPeriod) && !isNaN(userPeriod)) {
      const diff = Math.abs(corpPeriod - userPeriod);
      if (diff === 0) score += 5;
      else if (diff === 1) score += 3;
      else if (diff <= 3) score += 1;
    }
  }

  return score;
}

/** 메인 라우터 */
router.get("/", async (req, res) => {
  const { userId } = req.query;
  if (!userId) {
    return res.status(400).json({ message: "userId가 필요합니다." });
  }

  try {
    // 1) 유저 정보 가져오기
    const [userRows] = await db.query(
      "SELECT id, birthdate FROM users WHERE id = ?",
      [userId]
    );
    if (userRows.length === 0) {
      return res.status(404).json({ message: "해당 유저 없음" });
    }
    const userBase = userRows[0];

    // 2) user_keywords
    const [keywordRows] = await db.query(
      "SELECT appeal_status, job_experience, mbti FROM user_keywords WHERE user_id = ?",
      [userId]
    );
    const userKeywords = keywordRows[0] || {};

    // 3) job_preferences
    const [prefRows] = await db.query(
      `SELECT jobs, locations, work_types, pay, period, date
       FROM job_preferences
       WHERE user_id = ?`,
      [userId]
    );
    const userPref = prefRows[0] || {};

    // 4) user_career count
    const [[careerCountResult]] = await db.query(
      "SELECT COUNT(*) AS cnt FROM user_career WHERE user_id = ?",
      [userId]
    );
    const userCareerCount = careerCountResult.cnt || 0;

    // userData 합치기
    const userData = {
      id: userBase.id,
      birthdate: userBase.birthdate,
      userMbti: userKeywords.mbti || null,
      userExp: userKeywords.job_experience || null,
      userAppeal: userKeywords.appeal_status || null,
      userJobs: userPref.jobs || null,
      userLocations: userPref.locations || null,
      userWorkTypes: userPref.work_types || null,
      userPay: userPref.pay || null,
      userPeriod: userPref.period || null,
      userDate: userPref.date || null,
      lat: null,
      lng: null,
    };

    // 5) 기업 목록 조회 (모든 기업)
    const [corpRows] = await db.query(`
      SELECT
        ct.id AS corp_id,
        ct.career_no_pref AS careerNoPref,
        ct.gender_no_pref AS genderNoPref,
        ct.nationality_no_pref AS nationalityNoPref,
        ct.selected_jobs AS corpJobs,
        ct.selected_locations AS corpLocations,
        ct.selected_work_types AS corpWorkTypes,
        ct.work_date AS workDate,
        ct.work_pay AS workPay,
        ct.work_period AS workPeriod,
        ck.appeal_status AS corpAppeal,
        ck.job_experience AS corpExp,
        ck.mbti AS corpMbti
      FROM corp_target ct
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.id
      ORDER BY ct.created_at DESC
    `);

    // 6) 각 기업과 매칭 점수 계산
    const results = corpRows.map((corp) => {
      const matchScore = computeMatchScore(userData, corp, userCareerCount);
      return {
        corpId: corp.corp_id,
        matchScore,
      };
    });

    // 7) 점수 내림차순 정렬
    results.sort((a, b) => b.matchScore - a.matchScore);

    // 8) 모든 기업의 (corpId, matchScore) 리스트를 응답
    res.status(200).json(results);
  } catch (err) {
    console.error("[ERROR] 매칭 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err });
  }
});

module.exports = router;
