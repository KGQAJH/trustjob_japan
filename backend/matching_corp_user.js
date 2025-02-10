// matching.js
const express = require("express");
const router = express.Router();
const db = require("./db");
const AWS = require("aws-sdk");

// 환경 변수 검증
const {
    AWS_ACCESS_KEY_ID,
    AWS_SECRET_ACCESS_KEY,
    AWS_REGION,
    S3_BUCKET_NAME3,
} = process.env;

if (!AWS_ACCESS_KEY_ID || !AWS_SECRET_ACCESS_KEY || !AWS_REGION || !S3_BUCKET_NAME3) {
    console.error("❌ [ERROR] 필수 환경 변수가 설정되지 않았습니다.");
    process.exit(1);
}

// ✅ S3 객체 선언 (기존 누락됨)
const s3 = new AWS.S3({
    accessKeyId: AWS_ACCESS_KEY_ID,
    secretAccessKey: AWS_SECRET_ACCESS_KEY,
    region: AWS_REGION,
});

/**
 * Presigned URL 생성 함수 (유효기간 1시간)
 */
function getPresignedUrl(s3Key) {
    if (!s3Key) {
        console.error("[ERROR] Presigned URL 생성 실패: s3Key가 없습니다.");
        return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg"; 
    }

    const params = {
        Bucket: S3_BUCKET_NAME3,
        Key: s3Key,
        Expires: 3600, // 1시간 동안 유효
    };

    try {
        const signedUrl = s3.getSignedUrl("getObject", params);
        console.log(`[DEBUG] Presigned URL 생성 완료: ${signedUrl}`);
        return signedUrl;
    } catch (error) {
        console.error("[ERROR] Presigned URL 생성 실패:", error);
        return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg";
    }
}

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
 */
function parseLocation(locationStr) {
  if (!locationStr) return { sido: null, sgg: null };
  const parts = locationStr.trim().split(/\s+/);
  return { sido: parts[0] || null, sgg: parts[1] || null };
}

/**
 * MBTI 매칭 함수 (예시)
 */
function getMbtiScore(userMbti, corpMbti) {
  if (!corpMbti) {
    // 기업이 MBTI를 지정하지 않았다면 (정책에 따라) 만점 혹은 0점 처리
    return 5;
  }
  if (userMbti === corpMbti) return 5;
  let matchCount = 0;
  for (let i = 0; i < Math.min(userMbti?.length || 0, corpMbti.length); i++) {
    if (userMbti[i] === corpMbti[i]) matchCount++;
  }
  return matchCount >= 2 ? 3 : 0;
}

/**
 * 매칭 점수 산정 함수  
 * (userData와 corpData의 각 항목을 비교하여 총 점수를 산출)
 *
 * - user: 유저의 정보 객체 (userMbti, userJobs, userLocations, 등)
 * - corp: 기업의 정보 객체 (corpMbti, corpJobs, corpLocations, 등)
 * - userCareerCount: 유저의 경력 항목 수 (경력 점수 계산용)
 *
 * 이 함수는 두 관점 모두에 사용할 수 있습니다.
 * (유저 입장 → 기업 매칭, 기업 입장 → 유저 매칭)
 */
function computeMatchScore(user, corp, userCareerCount) {
  let score = 0;

  // (1) 경력 점수
  score += Math.min(userCareerCount, 5);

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
    score += Math.min(common * 3, 9);
  } else if (corp.careerNoPref) {
    score += 5;
  }

  // (4) 근무 형태
  if (user.userWorkTypes && corp.corpWorkTypes) {
    const userWorkArr = toStringArray(user.userWorkTypes);
    const corpWorkArr = toStringArray(corp.corpWorkTypes);
    if (userWorkArr.filter((x) => corpWorkArr.includes(x)).length > 0) {
      score += 5;
    }
  } else if (corp.careerNoPref) {
    score += 5;
  }

  // (5) MBTI
  score += getMbtiScore(user.userMbti, corp.corpMbti);

  // (6) 어필 키워드
  if (user.userAppeal && corp.corpAppeal) {
    const userAppeals = toStringArray(user.userAppeal);
    const corpAppeals = toStringArray(corp.corpAppeal);
    let commonAppeal = 0;
    userAppeals.forEach((ua) => {
      if (corpAppeals.includes(ua)) commonAppeal++;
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
    const diffDays = Math.abs(userStart - corpStart) / (1000 * 60 * 60 * 24);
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

/**
 * 기업의 첫 번째 이미지 URL 반환 함수
 */
async function getFirstCorpImage(corpId) {
    try {
      const [imageRows] = await db.query(
        `SELECT compressed_s3_key, s3_key 
         FROM uploaded_images_corp 
         WHERE corp_id = ? 
         ORDER BY upload_date ASC LIMIT 1`,
        [corpId]
      );
  
      if (imageRows.length > 0) {
        const compressedKey = imageRows[0].compressed_s3_key;
        const originalKey = imageRows[0].s3_key;
  
        console.log(`[DEBUG] corpId ${corpId} - 압축 이미지 키: ${compressedKey}, 원본 이미지 키: ${originalKey}`);
  
        if (compressedKey && compressedKey.trim() !== "") {
          return getPresignedUrl(compressedKey);
        } else if (originalKey && originalKey.trim() !== "") {
          return getPresignedUrl(originalKey);
        }
      }
  
      console.warn(`[WARN] corpId ${corpId} - 이미지가 존재하지 않음.`);
      return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg";
    } catch (error) {
      console.error(`[ERROR] 기업 이미지 가져오기 실패: ${error}`);
      return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg";
    }
}

/** 
 * [유저 → 기업 매칭] 기존 라우터  
 * (유저의 정보를 기준으로 여러 기업과의 매칭 점수를 계산합니다.)
 */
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

    // 2) user_keywords 조회
    const [keywordRows] = await db.query(
      "SELECT appeal_status, job_experience, mbti FROM user_keywords WHERE user_id = ?",
      [userId]
    );
    const userKeywords = keywordRows[0] || {};

    // 3) job_preferences 조회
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
        ci.corp_name AS corpName,
        ci.corp_location AS corpAdrees,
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
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id 
      ORDER BY ct.created_at DESC
    `);

    // 6) 각 기업과 매칭 점수 계산 및 이미지 가져오기
    const results = await Promise.all(
      corpRows.map(async (corp) => {
        const matchScore = computeMatchScore(userData, corp, userCareerCount);
        const corpImage = await getFirstCorpImage(corp.corp_id);
        return {
          corpId: corp.corp_id,
          corpName: corp.corpName,
          corpAdrees: corp.corpAdrees,
          corpImage: corpImage,
          matchScore,
        };
      })
    );

    // 7) 점수 내림차순 정렬
    results.sort((a, b) => b.matchScore - a.matchScore);

    // 8) 모든 기업의 (corpId, matchScore) 리스트를 응답
    res.status(200).json(results);
  } catch (err) {
    console.error("[ERROR] 매칭 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err });
  }
});

/** 
 * [기업 → 유저 매칭] 신규 라우터  
 * 기업이 자신의 조건(기업 정보)을 기준으로 모든 유저의 매칭 점수를 계산하여 내림차순으로 정렬합니다.
 */
router.get("/company", async (req, res) => {
  const { corpId } = req.query;
  if (!corpId) {
    return res.status(400).json({ message: "corpId가 필요합니다." });
  }

  try {
    // 1) 기업 정보 가져오기 (해당 corpId에 해당하는 기업)
    const [corpRows] = await db.query(`
      SELECT
        ct.corp_id AS corp_id,
        ci.corp_name AS corpName,
        ci.corp_location AS corpAdrees,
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
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id 
      WHERE ct.corp_id = ?
      LIMIT 1
    `, [corpId]);

    if (corpRows.length === 0) {
      return res.status(404).json({ message: "해당 기업이 존재하지 않습니다." });
    }
    const corpData = corpRows[0];

    // 2) 모든 유저 정보 가져오기 (대상: 모든 유저)
    const [userBaseRows] = await db.query("SELECT id, birthdate, name FROM users");

    // 3) 각 유저별 매칭 점수 계산
    const results = await Promise.all(
      userBaseRows.map(async (user) => {
        // user_keywords 조회
        const [keywordRows] = await db.query(
          "SELECT appeal_status, job_experience, mbti FROM user_keywords WHERE user_id = ?",
          [user.id]
        );
        const userKeywords = keywordRows[0] || {};

        // job_preferences 조회
        const [prefRows] = await db.query(
          `SELECT jobs, locations, work_types, pay, period, date
           FROM job_preferences
           WHERE user_id = ?`,
          [user.id]
        );
        const userPref = prefRows[0] || {};

        // user_career count 조회
        const [[careerCountResult]] = await db.query(
          "SELECT COUNT(*) AS cnt FROM user_career WHERE user_id = ?",
          [user.id]
        );
        const userCareerCount = careerCountResult.cnt || 0;

        // userData 합치기 (users 테이블의 name 필드 포함)
        const userData = {
          id: user.id,
          birthdate: user.birthdate,
          userName: user.name,  // 새로 추가된 필드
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

        // 매칭 점수 계산: 기업 조건(corpData)을 기준으로 userData 평가
        const matchScore = computeMatchScore(userData, corpData, userCareerCount);

        return {
          userId: user.id,
          birthdate: user.birthdate,
          userName: user.name,  // 유저 이름 반환
          matchScore,
        };
      })
    );

    // 4) 점수 내림차순 정렬
    results.sort((a, b) => b.matchScore - a.matchScore);

    res.status(200).json(results);
  } catch (err) {
    console.error("[ERROR] 기업 입장에서 유저 매칭 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err });
  }
});
module.exports = router;
