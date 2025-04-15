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

// ✅ S3 객체 선언 추가 (기존 누락됨)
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

  const detailScores = {
    location: 0,
    mbti: 0,
    career: 0,
    job: 0,
    workType: 0,
    appeal: 0,
    jobExp: 0,
    startDate: 0,
    pay: 0,
    period: 0
  };
  

  // (1) 경력 점수
  const careerScore = Math.min(userCareerCount, 3);
  score += careerScore;
  detailScores.career = careerScore;


  // (2) 위치 매칭
  if (user.userLocations && corp.corpLocations) {
    const userLocArr = toStringArray(user.userLocations); 
    const corpLocArr = toStringArray(corp.corpLocations);

    let maxLocationScore = 1;
    userLocArr.forEach((uLocStr) => {
      const { sido: uSido, sgg: uSgg } = parseLocation(uLocStr);
      corpLocArr.forEach((cLocStr) => {
        const { sido: cSido, sgg: cSgg } = parseLocation(cLocStr);

        let locScore = 0;
        if (uSgg && cSgg && uSgg === cSgg && uSido === cSido) {
          locScore = 3; // 시/군/구 완전 동일
        } else if (uSido && cSido && uSido === cSido) {
          locScore = 2;  // 시/도만 동일
        }
        if (locScore > maxLocationScore) {
          maxLocationScore = locScore;
        }
      });
    });
    score += maxLocationScore;
    detailScores.location = maxLocationScore;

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
    let jobScore = 3;
    score += jobScore;
    detailScores.job = jobScore
  }



  // (4) 근무 형태
let workTypeScore = 2;
if (user.userWorkTypes && corp.corpWorkTypes) {
  const userWorkArr = toStringArray(user.userWorkTypes);
  const corpWorkArr = toStringArray(corp.corpWorkTypes);
  const intersection = userWorkArr.filter((x) => corpWorkArr.includes(x));
  if (intersection.length > 0) {
    workTypeScore = 3;
    score += 3;
  }
} else if (corp.careerNoPref) {
  workTypeScore = 3;
  score += 3;
}
detailScores.workType = workTypeScore;

// (5) MBTI
// 이미 존재하는 getMbtiScore 함수 사용
const mbtiScore = getMbtiScore(user.userMbti, corp.corpMbti);
score += mbtiScore;
detailScores.mbti = mbtiScore;

// (6) 어필 키워드
let appealScore = 2;
if (user.userAppeal && corp.corpAppeal) {
  const userAppeals = toStringArray(user.userAppeal);
  const corpAppeals = toStringArray(corp.corpAppeal);
  let commonAppeal = 0;
  userAppeals.forEach((ua) => {
    if (corpAppeals.includes(ua)) {
      commonAppeal++;
    }
  });
  appealScore = commonAppeal;
  score += appealScore;
}
detailScores.appeal = appealScore;

// (7) 직무경험 키워드
let jobExpScore = 2;
if (user.userExp && corp.corpExp) {
  const userExpArr = toStringArray(user.userExp);
  const corpExpArr = toStringArray(corp.corpExp);
  let matchCount = 0;
  userExpArr.forEach((ue) => {
    if (corpExpArr.includes(ue)) matchCount++;
  });
  jobExpScore = matchCount;
  score += jobExpScore;
}
detailScores.jobExp = jobExpScore;

// (8) 근무 시작 날짜
let startDateScore = 2;
if (!corp.workDate || corp.workDate === "내규") {
  startDateScore = 3;
  score += 3;
} else if (user.userDate) {
  const userStart = new Date(user.userDate);
  const corpStart = new Date(corp.workDate);
  const diffMs = Math.abs(userStart - corpStart);
  const diffDays = diffMs / (1000 * 60 * 60 * 24);
  if (diffDays <= 7) {
    startDateScore = 3;
    score += 3;
  }
  else if (diffDays <= 14) {
    startDateScore = 3;
    score += 3;
  }
}
detailScores.startDate = startDateScore;

// (9) 급여
let payScore = 2;
if (!corp.workPay || corp.workPay === "내규") {
  payScore = 3;
  score += 3;
} else if (user.userPay) {
  const corpPayNum = parseInt(corp.workPay, 10);
  const userPayNum = parseInt(user.userPay, 10);
  if (!isNaN(corpPayNum) && !isNaN(userPayNum)) {
    const diffRatio = Math.abs(userPayNum - corpPayNum) / corpPayNum;
    if (diffRatio <= 0.1) {
      payScore = 3;
      score += 3;
    } else if (diffRatio <= 0.2) {
      payScore = 2;
      score += 2;
    }
  }
}
detailScores.pay = payScore;

// (10) 근무 기간
let periodScore = 2;
if (!corp.workPeriod || corp.workPeriod === "내규") {
  periodScore = 3;
  score += 3;
} else if (user.userPeriod) {
  const corpPeriod = parseInt(corp.workPeriod, 10);
  const userPeriod = parseInt(user.userPeriod, 10);
  if (!isNaN(corpPeriod) && !isNaN(userPeriod)) {
    const diff = Math.abs(corpPeriod - userPeriod);
    if (diff === 0) {
      periodScore = 5;
      score += 3;
    }
    else if (diff === 1) {
      periodScore = 3;
      score += 2;
    }
    else if (diff <= 3) {
      periodScore = 1;
      score += 2;
    }
  }
}
detailScores.period = periodScore;


  return { total: score, detail: detailScores };
}

async function getCorpImages(corpId) {
    try {
      const [imageRows] = await db.query(
        `SELECT compressed_s3_key, s3_key 
         FROM uploaded_images_corp 
         WHERE corp_id = ? 
         ORDER BY upload_date ASC 
         LIMIT 3`,
        [corpId]
      );
  
      // 필요한 만큼 Presigned URL을 생성
      const imageUrls = imageRows.map((row) => {
        if (row.compressed_s3_key && row.compressed_s3_key.trim() !== "") {
          return getPresignedUrl(row.compressed_s3_key);
        } else if (row.s3_key && row.s3_key.trim() !== "") {
          return getPresignedUrl(row.s3_key);
        }
        return "https://your-bucket/.../default_corp_image.jpg";
      });

      // 배열을 리턴
      return imageUrls;

    } catch (error) {
      console.error(`[ERROR] 기업 이미지 가져오기 실패: ${error}`);
      // 실패 시 기본 이미지 3개 또는 빈 배열
      return [
        "https://your-bucket/.../default_corp_image.jpg",
        "",
        "",
      ];
    }
  }
  
/** 기존 메인 라우터: 유저 입장에서 기업 매칭 */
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
      "SELECT appeal_status, job_experience, mbti, self_intro FROM user_keywords WHERE user_id = ?",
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
      userIntro: userKeywords.self_intro || null,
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
        ct.corp_id AS corp_id,
        ci.corp_name AS corpName,
        cm.representative_name AS representativeName,
        cm.companyphonenumber AS companyPhonenumber,
        ci.corp_location AS corpAdrees,
        ci.category AS category,
        ct.career_no_pref AS careerNoPref,
        ct.gender_no_pref AS genderNoPref,
        ct.nationality_no_pref AS nationalityNoPref,
        ct.selected_jobs AS corpJobs,
        ct.selected_locations AS corpLocations,
        ct.selected_work_types AS corpWorkTypes,
        ct.work_date AS workDate,
        ct.work_pay AS workPay,
        ct.work_period AS workPeriod,
        ct.worker_age AS workerAge,
        ck.appeal_status AS corpAppeal,
        ck.job_experience AS corpExp,
        ck.mbti AS corpMbti,
        cr.corp_introduce AS corpIntro,
        cr.corp_different AS corpDifferent,
        CASE WHEN f.id IS NOT NULL THEN 1 ELSE 0 END AS applied
      FROM corp_target ct
      LEFT JOIN favorites f ON CAST(f.corp_id AS UNSIGNED) = CAST(ct.corp_id AS UNSIGNED) AND f.user_id = ?
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id
      LEFT JOIN corp_intro cr ON cr.corp_id = ct.corp_id
      LEFT JOIN company cm ON cm.id = ct.corp_id
      ORDER BY ct.created_at DESC
    `, [userId]);
    

    

    // 6) 각 기업과 매칭 점수 계산 및 이미지 가져오기
    const results = await Promise.all(
        corpRows.map(async (corp) => {
          const matchScore = computeMatchScore(userData, corp, userCareerCount);
          const corpImages = await getCorpImages(corp.corp_id);
          const appliedFlag = (corp.applied === 1);
          console.log("[DEBUG] corpName:", corp.corpName, " matchScore:", matchScore);
          return {
            corpId: corp.corp_id,
            corpName: corp.corpName,  // 여기엔 디버그 문자열 추가 X
            representativeName: corp.representativeName,
            companyPhonenumber: corp.companyPhonenumber,
            corpAdrees: corp.corpAdrees,
            category: corp.category,
            workerAge: corp.workerAge,
            careerNoPref: corp.careerNoPref,
            corpWorkTypes: corp.corpWorkTypes,
            corpLocations: corp.corpLocations,
            corpJobs: corp.corpJobs,
            workPay: corp.workPay,
            corpImage1: corpImages[0] || "",
            corpImage2: corpImages[1] || "",
            corpImage3: corpImages[2] || "",
            matchScore,       
            corpIntro: corp.corpIntro || "",
            corpDifferent: corp.corpDifferent || "",
            userIntro: userData.userIntro || "",  // userData는 "userData 합치기"에서 구성된 객체        // matchScore: { total, detail: { ... } }
            applied: appliedFlag, // 클라이언트에 내려줄 필드
            corpJobs: corp.corpJobs, 

          };
        })
      );

    // 7) 점수 내림차순 정렬
    results.sort((a, b) => b.matchScore.total - a.matchScore.total);

    // 8) 모든 기업의 (corpId, matchScore) 리스트를 응답
    res.status(200).json(results);
  } catch (err) {
    console.error("[ERROR] 매칭 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err });
  }
});

/** 
 * 신규 라우터: 기업 입장에서 유저 매칭 
 * 기업이 자신의 조건(corpId)을 기준으로 모든 유저의 매칭 점수를 계산하여 내림차순으로 정렬합니다.
 */
router.get("/company", async (req, res) => {
  const { corpId } = req.query;
  if (!corpId) {
    return res.status(400).json({ message: "corpId가 필요합니다." });
  }

  try {
    // 1) 기업 정보 가져오기
    const [corpRows] = await db.query(`
      SELECT
        ct.id AS target_id,        -- 필요 시 사용
        ci.corp_id AS corp_id,
        ci.corp_name AS corpName,
        ci.corp_location AS corpAdrees,
        ci.category AS category,
        ct.career_no_pref AS careerNoPref,
        ct.gender_no_pref AS genderNoPref,
        ct.nationality_no_pref AS nationalityNoPref,
        ct.selected_jobs AS corpJobs,
        ct.selected_locations AS corpLocations,
        ct.selected_work_types AS corpWorkTypes,
        ct.work_date AS workDate,
        ct.work_pay AS workPay,
        ct.work_period AS workPeriod,
        ct.work_age AS workAge,
        ck.appeal_status AS corpAppeal,
        ck.job_experience AS corpExp,
        ck.mbti AS corpMbti,
        cr.corp_introduce AS corpIntro,
        cr.corp_different AS corpDifferent
      FROM corp_target ct
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id 
      LEFT JOIN corp_intro cr ON cr.corp_id = ct.corp_id

      WHERE ct.id = ?
      LIMIT 1
    `, [corpId]);

    if (corpRows.length === 0) {
      return res.status(404).json({ message: "해당 기업이 존재하지 않습니다." });
    }
    const corpData = corpRows[0];

    // 2) 모든 유저 정보 가져오기 (모든 유저 대상으로 매칭)
    const [userBaseRows] = await db.query("SELECT id, birthdate FROM users");

        // (A) 유저가 corpId에 지원했는지 조회
        const [favoriteRows] = await db.query(
          "SELECT 1 FROM favorites WHERE user_id = ? AND corp_id = ? LIMIT 1",
          [user.id, corpData.corp_id]
        );
        const hasApplied = favoriteRows.length > 0; // 있으면 true

    // 3) 각 유저별 매칭 점수 계산
    const results = await Promise.all(
      userBaseRows.map(async (user) => {
        // user_keywords 조회
        const [keywordRows] = await db.query(
          "SELECT appeal_status, job_experience, mbti, self_intro FROM user_keywords WHERE user_id = ?",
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

        // user_career count
        const [[careerCountResult]] = await db.query(
          "SELECT COUNT(*) AS cnt FROM user_career WHERE user_id = ?",
          [user.id]
        );
        const userCareerCount = careerCountResult.cnt || 0;

        // userData 합치기
        const userData = {
          id: user.id,
          birthdate: user.birthdate,
          userMbti: userKeywords.mbti || null,
          userExp: userKeywords.job_experience || null,
          userAppeal: userKeywords.appeal_status || null,
          userIntro: userKeywords.self_intro || null,
          userJobs: userPref.jobs || null,
          userLocations: userPref.locations || null,
          userWorkTypes: userPref.work_types || null,
          userPay: userPref.pay || null,
          userPeriod: userPref.period || null,
          userDate: userPref.date || null,
          lat: null,
          lng: null,
        };

        const matchScore = computeMatchScore(userData, corpData, userCareerCount);

        return {
          userId: user.id,
          birthdate: user.birthdate,
          matchScore,
          applied: hasApplied,
          corpIntro: corpData.corpIntro || "",
          corpDifferent: corp.corpDifferent || "", // ✅ UI에는 사용 X, AI 요청 시 사용
          userIntro: userData.userIntro || ""  // userData는 "userData 합치기"에서 구성된 객체  
        };
      })
    );

    // 4) 점수 내림차순 정렬
    results.sort((a, b) => b.matchScore.total - a.matchScore.total);

    res.status(200).json(results);
  } catch (err) {
    console.error("[ERROR] 기업 입장에서 유저 매칭 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err });
  }
});

module.exports = router;
