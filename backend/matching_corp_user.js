// matching_corp_user.js
const express = require("express");
const router = express.Router();
const db = require("./db");
const AWS = require("aws-sdk");

// 환경 변수 검증
const {
    AWS_ACCESS_KEY_ID,
    AWS_SECRET_ACCESS_KEY,
    AWS_REGION,
    S3_BUCKET_NAME,
} = process.env;

if (!AWS_ACCESS_KEY_ID || !AWS_SECRET_ACCESS_KEY || !AWS_REGION || !S3_BUCKET_NAME) {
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
        return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg"; 
    }

    const params = {
        Bucket: S3_BUCKET_NAME,
        Key: s3Key,
        Expires: 3600, // 1시간 동안 유효
    };

    try {
        const signedUrl = s3.getSignedUrl("getObject", params);
        console.log(`[DEBUG] Presigned URL 생성 완료: ${signedUrl}`);
        return signedUrl;
    } catch (error) {
        console.error("[ERROR] Presigned URL 생성 실패:", error);
        return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg";
    }
}

/**
 * 헬퍼 함수:
 *  - 문자열이면 콤마(,)로 split 후 trim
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
  const sido = parts[0] || null;
  const sgg = parts[1] || null;
  return { sido, sgg };
}

/**
 * MBTI 매칭 함수 (예시)
 */
function getMbtiScore(userMbti, corpMbti) {
  // MBTI 정보가 JSON 문자열로 저장되어 있을 수 있으므로 파싱 함수 작성
  function parseMbti(value) {
    if (typeof value === "string") {
      // 값이 대괄호로 시작하면 JSON 파싱을 시도합니다.
      if (value.trim().startsWith("[") && value.trim().endsWith("]")) {
        try {
          const parsed = JSON.parse(value);
          return Array.isArray(parsed) ? parsed : [];
        } catch (e) {
          console.error("MBTI JSON 파싱 실패:", e);
          return [];
        }
      } else {
        // 그렇지 않으면 콤마 기준으로 분리
        return value.split(",").map(s => s.trim());
      }
    } else if (Array.isArray(value)) {
      return value;
    }
    return [];
  }

  // 유저와 기업의 MBTI 배열을 파싱 후, 대소문자 및 공백 정제 처리
  const userMbtiArr = parseMbti(userMbti).map(s => s.trim().toUpperCase());
  const corpMbtiArr = parseMbti(corpMbti).map(s => s.trim().toUpperCase());

  // (1) 정확히 일치하는 MBTI가 있는지 검사: 5점
  for (const u of userMbtiArr) {
    if (corpMbtiArr.includes(u)) {
      return 5;
    }
  }

  // (2) 정확한 일치는 없으나, 앞 2글자(예: "IN")가 일치하는 항목이 하나라도 있다면: 3점
  for (const u of userMbtiArr) {
    for (const c of corpMbtiArr) {
      if (u.substring(0, 2) === c.substring(0, 2)) {
        return 3;
      }
    }
  }

  // (3) 동일한 항목이 하나도 없으면: 2점
  return 2;
}


/**
 * 매칭 점수 산정 함수 (상세 점수 포함)
 * 
 * user : 유저 데이터
 * corp : 기업 데이터
 * userCareerCount : 유저 경력 항목 수
 * 
 * 결과 예시: 
 * {
 *   total: number,
 *   detail: {
 *     career: number,
 *     location: number,
 *     job: number,
 *     workType: number,
 *     mbti: number,
 *     appeal: number,
 *     jobExp: number,
 *     startDate: number,
 *     pay: number,
 *     period: number
 *   }
 * }
 */
function computeMatchScore(user, corp, userCareerCount) {
  let score = 0;

  // 각 항목별 세부점수를 담을 객체
  const detailScores = {
    career: 0,
    location: 0,
    job: 0,
    workType: 0,
    mbti: 0,
    appeal: 0,
    jobExp: 0,
  };

  // (1) 경력 점수
  let careerScore = 2;
  if (userCareerCount === 0) {
    careerScore = 2;
  } else if (userCareerCount === 1) {
    careerScore = 3;
  } else if (userCareerCount === 2) {
    careerScore = 4;
  } else if (userCareerCount >= 3) {
    careerScore = 5;
  }
  score += careerScore;
  detailScores.career = careerScore;


  // (2) 위치 매칭
  if (user.userLocations && corp.corpLocations) {
    // toStringArray 함수로 문자열(JSON 또는 콤마로 구분된 문자열)을 배열로 변환
    const userLocArr = toStringArray(user.userLocations);
    const corpLocArr = toStringArray(corp.corpLocations);
    
    // 두 배열의 공통 요소를 찾습니다.
    const common = userLocArr.filter((loc) => corpLocArr.includes(loc));
    const commonCount = common.length;
    
    // 공통 내용 개수에 따른 점수 산출
    let locScore = 2; // 기본: 공통 내용이 없으면 2점
    if (commonCount === 1) {
      locScore = 4;
    } else if (commonCount >= 2) {
      locScore = 5;
    }
    
    score += locScore;
    detailScores.location = locScore;
    
    // 디버깅 로그 출력 (필요 시)
    console.log("User Locations Array:", userLocArr);
    console.log("Corp Locations Array:", corpLocArr);
    console.log("Common locations:", common, "=> Location Score:", locScore);
  } else {
    // 만약 유저의 또는 기업의 위치 정보가 없는 경우 기본 2점 할당
    const locScore = 2;
    score += locScore;
    detailScores.location = locScore;
    console.log("Locations data missing; default Location Score:", locScore);
  }

  // (3) 직무 매칭
  if (user.userJobs && corp.corpJobs) {
    // job 정보를 배열로 변환 (필요시 toStringArray 함수에서 JSON 문자열을 파싱)
    const userJobsArr = toStringArray(user.userJobs);
    const corpJobsArr = toStringArray(corp.corpJobs);
    
    // 두 배열의 공통 요소(동일한 내용) 구하기
    const common = userJobsArr.filter((job) => corpJobsArr.includes(job));
    const commonCount = common.length;
    
    // 공통 내용 개수에 따른 job 점수 산출
    let jobScore = 2;  // 기본 0개 → 2점
    if (commonCount === 1) {
      jobScore = 3;
    } else if (commonCount === 2) {
      jobScore = 4;
    } else if (commonCount >= 3) {
      jobScore = 5;
    }
    
    score += jobScore;
    detailScores.job = jobScore;

      // 디버깅 로그
    console.log("User Jobs Array:", userJobsArr);
    console.log("Corp Jobs Array:", corpJobsArr);
    console.log("Common job entries:", common, "=> Job Score:", jobScore);
  } else if (corp.careerNoPref) {
    // 회사가 직무 무관인 경우 별도 처리 (필요 시)
    const jobScore = 3;
    score += jobScore;
    detailScores.job = jobScore;
    console.log("No user job provided but corp indicates careerNoPref; Job Score:", jobScore);
  } 

  // (4) 근무 형태
  if (user.userWorkTypes && corp.corpWorkTypes) {
    const userWorkArr = toStringArray(user.userWorkTypes);
    const corpWorkArr = toStringArray(corp.corpWorkTypes);
    const intersection = userWorkArr.filter((x) => corpWorkArr.includes(x));
    const commonCount = intersection.length;
    let workTypeScore = 2; // 기본값: 0개 일치 → 2점
  
    if (commonCount === 1) {
      workTypeScore = 3;
    } else if (commonCount === 2) {
      workTypeScore = 4;
    } else if (commonCount >= 3) {
      workTypeScore = 5;
    }
    score += workTypeScore;
    detailScores.workType = workTypeScore;
  
    // 로그를 추가하면 디버깅에 도움이 됩니다.
    console.log("User Work Types Array:", userWorkArr);
    console.log("Corp Work Types Array:", corpWorkArr);
    console.log("Common work types:", intersection, "=> Score:", workTypeScore);
  } else {
    // 만약 유저 정보가 없더라도 기업이 직무 무관일 경우 등은 별도로 처리할 수 있습니다.
    if (corp.careerNoPref) {
      const workTypeScore = 3;
      score += workTypeScore;
      detailScores.workType = workTypeScore;
      console.log("No user work types provided but corp has careerNoPref; Work Type Score:", workTypeScore);
    } else {
      // 그 외는 기본 2점 할당
      const workTypeScore = 2;
      score += workTypeScore;
      detailScores.workType = workTypeScore;
      console.log("No work types available; Work Type Score:", workTypeScore);
    }
  }


  // (5) MBTI
  const mbtiScore = getMbtiScore(user.userMbti, corp.corpMbti);
  score += mbtiScore;
  detailScores.mbti = mbtiScore;

  // (6) 어필 키워드
  let appealScore = 2; // 기본점: 0개 일치 시 2점
  if (user.userAppeal && corp.corpAppeal) {
    const userAppeals = toStringArray(user.userAppeal);
    const corpAppeals = toStringArray(corp.corpAppeal);
    const common = userAppeals.filter((ua) => corpAppeals.includes(ua));
    const commonCount = common.length;
    
    if (commonCount === 1) {
      appealScore = 3;
    } else if (commonCount === 2) {
      appealScore = 4;
    } else if (commonCount >= 3) {
      appealScore = 5;
    }
    score += appealScore;
    detailScores.appeal = appealScore;
    console.log("User Appeal Array:", userAppeals);
    console.log("Corp Appeal Array:", corpAppeals);
    console.log("Common appeal statuses:", common, "=> Score:", appealScore);
  } else {
    score += appealScore;
    detailScores.appeal = appealScore;
    console.log("Appeal status missing; default Appeal Score:", appealScore);
  }

  // (7) 직무경험 키워드
  let jobExpScore = 2; // 기본값: 공통 내용이 없으면 2점
  if (user.userExp && corp.corpExp) {
    const userExpArr = toStringArray(user.userExp);
    const corpExpArr = toStringArray(corp.corpExp);
    // 두 배열 간의 공통 요소를 계산합니다.
    const common = userExpArr.filter((exp) => corpExpArr.includes(exp));
    const commonCount = common.length;
    
    if (commonCount === 1) {
      jobExpScore = 3;
    } else if (commonCount === 2) {
      jobExpScore = 4;
    } else if (commonCount >= 3) {
      jobExpScore = 5;
    }
    score += jobExpScore;
    detailScores.jobExp = jobExpScore;
    
    console.log("User Experience Array:", userExpArr);
    console.log("Corp Experience Array:", corpExpArr);
    console.log("Common job experiences:", common, "=> Score:", jobExpScore);
  } else {
    // 두 값 중 하나라도 없을 경우 기본 2점 할당
    score += jobExpScore;
    detailScores.jobExp = jobExpScore;
    console.log("Job experience data missing; default Job Experience Score:", jobExpScore);
  }

  // 최종 total과 detailScores를 함께 반환
  return { total: score, detail: detailScores };
}

async function getFirstCorpShortform(userId) {          // ★ 추가
  try {
    const [rows] = await db.query(
      `SELECT compressed_s3_key, s3_key 
       FROM uploaded_shortforms
       WHERE user_id = ? 
       ORDER BY upload_date ASC
       LIMIT 1`,
      [userId]
    );
    if (rows.length === 0) return null;
    const key = rows[0].compressed_s3_key || rows[0].s3_key;
    return getPresignedUrl(key);                       // presigned 변환
  } catch (err) {
    console.error("[ERROR] 숏폼 가져오기 실패:", err);
    return null;
  }
}

async function getFirstCorpImage(corpId) {
  try {
    const [imageRows] = await db.query(
      `SELECT compressed_s3_key, s3_key 
       FROM uploaded_images 
       WHERE user_id = ? 
       ORDER BY upload_date ASC LIMIT 3`,
      [user.id]
    );
    
    const userImages = imageRows.map((row) => {
      if (row.compressed_s3_key && row.compressed_s3_key.trim() !== "") {
        return getPresignedUrl(row.compressed_s3_key);
      } else if (row.s3_key && row.s3_key.trim() !== "") {
        return getPresignedUrl(row.s3_key);
      }
      return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg";
    });

    console.warn(`[WARN] corpId ${corpId} - 이미지가 존재하지 않음.`);
    return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg"; // ✅ 실제 존재하는 기본 이미지 URL
  } catch (error) {
    console.error(`[ERROR] 기업 이미지 가져오기 실패: ${error}`);
    return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg"; // 기본 이미지 반환
  }
}

/**
 * 기업의 첫 번째 이미지 URL 반환 함수
 */
async function getFirstCorpImage(userId) {
  try {
    const [imageRows] = await db.query(
      `SELECT compressed_s3_key, s3_key 
       FROM uploaded_images 
       WHERE user_id = ? 
       ORDER BY upload_date ASC LIMIT 3`,
      [user.id]
    );
    
    // ✅ Presigned URL로 변환
    const userImages = imageRows.map((row) => {
      if (row.compressed_s3_key) {
        return getPresignedUrl(row.compressed_s3_key);
      } else if (row.s3_key) {
        return getPresignedUrl(row.s3_key);
      }
      return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg";
    });

    console.warn(`[WARN] corpId ${corpId} - 이미지가 존재하지 않음.`);
    return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg"; // ✅ 실제 존재하는 기본 이미지 URL
  } catch (error) {
    console.error(`[ERROR] 기업 이미지 가져오기 실패: ${error}`);
    return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg"; // 기본 이미지 반환
  }
}

/** 
 * [유저 → 기업 매칭] 기존 라우터  
 * 유저(userId)의 정보를 기준으로 모든 기업과의 매칭 점수를 계산하여 반환
 */
router.get("/", async (req, res) => {
  const { userId } = req.query;
  if (!userId) {
    return res.status(400).json({ message: "userId가 필요합니다." });
  }

  try {
    // 1) 유저 정보 가져오기
    const [userRows] = await db.query(
      "SELECT id, birthdate, name, gender, nationality FROM users WHERE id = ?",
      [userId]
    );
    if (userRows.length === 0) {
      return res.status(404).json({ message: "해당 유저 없음" });
    }
    const userBase = userRows[0];

    // 2) user_keywords 조회
    const [keywordRows] = await db.query(
      "SELECT appeal_status, job_experience, mbti, self_intro, self_intro2, self_intro3, height, body, face FROM user_keywords WHERE user_id = ?",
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
      gender: userBase.gender,
      nationality: userBase.nationality,
      userMbti: userKeywords.mbti || null,
      userExp: userKeywords.job_experience || null,
      userAppeal: userKeywords.appeal_status || null,
      userIntro: userKeywords.self_intro || null,
      userIntro2: userKeywords.self_intro2 || null,
      userIntro3: userKeywords.self_intro3 || null,
      height: userKeywords.height || null,
      body: userKeywords.body || null,
      face: userKeywords.face || null,
      userJobs: userPref.jobs || null,
      userLocations: userPref.locations || null,
      userWorkTypes: userPref.work_types || null,
      userPay: userPref.pay || null,
      userPeriod: userPref.period || null,
      userDate: userPref.date || null,
      lat: null,
      lng: null,
    };
z
    // 5) 모든 기업 목록 가져오기
    const [corpRows] = await db.query(`
      SELECT
        ct.id AS corp_id,
        ci.corp_name AS corpName,        -- 추가: corp_information에서 corp_name을 가져옴
        cm.representative_name AS representativeName,
        cm.companyphonenumber AS companyPhonenumber,
        ci.corp_location AS corpAdrees,   -- 진짜 회사 주소
        ci.category AS category,
        ct.career_no_pref AS careerNoPref,
        ct.gender_no_pref AS genderNoPref,
        ct.nationality_no_pref AS nationalityNoPref,
        ct.selected_jobs AS corpJobs,
        ct.selected_locations AS corpLocations,   -- 회사에서 원하는 인재의 사는 곳
        ct.selected_work_types AS corpWorkTypes,
        ct.work_date AS workDate,
        ct.work_pay AS workPay,
        ct.work_period AS workPeriod,
        ct.worker_age AS workerAge,
        ck.appeal_status AS corpAppeal,
        ck.job_experience AS corpExp,
        ck.mbti AS corpMbti,
        cr.corp_introduce AS corpIntro,
        cr.corp_different AS corpDifferent
      FROM corp_target ct
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id 
      LEFT JOIN corp_intro cr ON cr.corp_id = ct.corp_id
      LEFT JOIN company cm ON cm.id = ct.corp_id
      ORDER BY ct.created_at DESC
    `);

    // 6) 각 기업과 매칭 점수 계산 + 첫 번째 기업 이미지 조회
    const results = await Promise.all(
      corpRows.map(async (corp) => {
        const matchScore = computeMatchScore(userData, corp, userCareerCount);
        const corpImage = await getFirstCorpImage(corp.corp_id);
        const corpShortformUrl = await getFirstCorpShortform(corp.user_id);
        
        return {
          corpId: corp.corp_id,
          corpName: corp.corpName,
          corpAdrees: corp.corpAdrees,
          corpImage: corpImage,
          corpShortformUrl,        // ★ 프런트에 전달
          category: corp.category,
          matchScore,  // { total, detail: {...} }
        };
      })
    );

    // 7) 점수(총점) 내림차순 정렬
    results.sort((a, b) => b.matchScore.total - a.matchScore.total);

    // 8) 응답
    res.status(200).json(results);
  } catch (err) {
    console.error("[ERROR] 매칭 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err });
  }
});

/** 
 * [기업 → 유저 매칭] 
 * 기업(corpId)의 정보를 기준으로 모든 유저와의 매칭 점수를 계산하여 반환
 */
router.get("/company", async (req, res) => {
  const { corpId } = req.query;
  if (!corpId) {
    return res.status(400).json({ message: "corpId가 필요합니다." });
  }

  try {
    // 1) 특정 기업 정보 가져오기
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
        ck.appeal_status AS corpAppeal,
        ck.job_experience AS corpExp,
        ck.mbti AS corpMbti,
        cr.corp_introduce AS corpIntro,
        cr.corp_different AS corpDifferent
      FROM corp_target ct
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id 
      LEFT JOIN corp_intro cr ON cr.corp_id = ct.corp_id

      WHERE ct.corp_id = ?
      LIMIT 1
    `, [corpId]);

    if (corpRows.length === 0) {
      return res.status(404).json({ message: "해당 기업이 존재하지 않습니다." });
    }
    const corpData = corpRows[0];

    // 2) 모든 유저 정보 가져오기
    const [userBaseRows] = await db.query("SELECT id, birthdate, name, address, gender, nationality FROM users");

    // 3) 각 유저별 매칭 점수 계산
    const results = await Promise.all(
      userBaseRows.map(async (user) => {

        const corpShortformUrl = await getFirstUserShortform(user.id);

        // (A) 유저가 corpId에 지원했는지 조회
        const [favoriteRows] = await db.query(
          "SELECT 1 FROM favorites WHERE user_id = ? AND corp_id = ? LIMIT 1",
          [user.id, corpData.corp_id]
        );
        const hasApplied = favoriteRows.length > 0; // 있으면 true

        const [likedRows] = await db.query(
          "SELECT 1 FROM favorites_corp WHERE user_id = ? AND corp_id = ? LIMIT 1"
        , [user.id, corpData.corp_id]);
        const isLiked = likedRows.length > 0;

        // (B) 유저 이미지 가져오기
        const [imageRows] = await db.query(
          `SELECT s3_url, compressed_s3_key, s3_key 
           FROM uploaded_images 
           WHERE user_id = ? 
           ORDER BY upload_date ASC LIMIT 3`,
          [user.id]
        );
        
        const userImages = imageRows.map(row => {
          const key = row.compressed_s3_key || row.s3_key;
          return getPresignedUrl(key); // ✅ presigned URL로 변환
        });

        // user_keywords
        const [keywordRows] = await db.query(
          "SELECT appeal_status, job_experience, mbti, self_intro, self_intro2, self_intro3, height, body, face FROM user_keywords WHERE user_id = ?",
          [user.id]
        );
        const userKeywords = keywordRows[0] || {};

        // job_preferences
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

            // (추가) 3‑2) 파일 타입별 존재 여부
        const [fileRows] = await db.query(
          `SELECT DISTINCT file_type FROM user_files WHERE user_id = ?`,
          [user.id]
        );
        const fileTypes = fileRows.map(r => r.file_type);  // ['tax', 'employment', …]
        const hasGrad   = fileTypes.includes('tax');        // D
        const hasCert   = fileTypes.includes('employment'); // E
        const hasPort   = fileTypes.includes('portfolio');  // F

        // 유저 데이터 합치기
        const userData = {
          id: user.id,
          birthdate: user.birthdate,
          userName: user.name,  
          gender: user.gender,
          address: user.address,
          userMbti: userKeywords.mbti || null,
          userExp: userKeywords.job_experience || null,
          userAppeal: userKeywords.appeal_status || null,
          userIntro: userKeywords.self_intro || null,
          userIntro2: userKeywords.self_intro2 || null,
          userIntro3: userKeywords.self_intro3 || null,
          height: userKeywords.height || null,
          body: userKeywords.body || null,
          face: userKeywords.face || null,
          userJobs: userPref.jobs || null,
          userLocations: userPref.locations || null,
          userWorkTypes: userPref.work_types || null,
          userPay: userPref.pay || null,
          userPeriod: userPref.period || null,
          userDate: userPref.date || null,
          lat: null,
          lng: null,
          userCareerCount,    // 숫자
          hasGrad,        // true / false
          hasCert,
          hasPort
        };

        // 매칭 점수 산출
        const matchScore = computeMatchScore(userData, corpData, userCareerCount);

        async function getFirstUserShortform(userId) {
          const [rows] = await db.query(
            `SELECT compressed_s3_key, s3_key
               FROM uploaded_shortforms
              WHERE user_id = ?
              ORDER BY upload_date ASC
              LIMIT 1`,
            [userId]
          );
          if (rows.length === 0) return null;
          const key = rows[0].compressed_s3_key || rows[0].s3_key;
          return getPresignedUrl(key);
        }

        return {
          userId: user.id,
          userImage1: userImages[0] || null,
          userImage2: userImages[1] || null,
          userImage3: userImages[2] || null,
          corpShortformUrl,    
          birthdate: user.birthdate,
          userName: user.name,  
          userImage: userImages[0] || null, // ✅ 여기 수정
          matchScore,  // { total, detail }
          corpIntro: corpData.corpIntro || "",
          corpDifferent: corpData.corpDifferent || "",
          userIntro: userKeywords.self_intro,
          userIntro2: userKeywords.self_intro2,
          userIntro3: userKeywords.self_intro3,
          height: userKeywords.height,
          body: userKeywords.body,
          face: userKeywords.face,
          hasApplied,  // <--- 추가: 지원 여부
          isLiked, // ✅ 찜 여부 추가
          address: user.address || "지역 정보 없음",  // <-- 여기서 추가
          userExp: userKeywords.job_experience,
          userMbti: userKeywords.mbti,
          userAppeal: userKeywords.appeal_status,
          gender: user.gender,
          careerCount: userCareerCount,   // 👈 경력 수
          hasGrad: hasGrad,           // 👈 졸업증빙 여부
          hasCert: hasCert,           // 👈 자격증 여부
          hasPort: hasPort,           // 👈 포트폴리오 여부

        };
      })
    );

    // 4) 점수(총점) 내림차순 정렬
    results.sort((a, b) => b.matchScore.total - a.matchScore.total);

    // 5) 응답
    res.status(200).json(results);
  } catch (err) {
    console.error("[ERROR] 기업 입장에서 유저 매칭 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err });
  }
});

module.exports = router;
