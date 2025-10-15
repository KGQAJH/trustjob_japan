// matching.js
const express = require("express");
const router = express.Router();
const db = require("./db");
const AWS = require("aws-sdk");

router.use(express.json());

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
    // 만약 문자열이 JSON 배열 형식이라면 파싱을 시도
    if (value.trim().startsWith("[") && value.trim().endsWith("]")) {
      try {
        const parsed = JSON.parse(value);
        // 파싱 후에도 문자열 요소인 경우 정제 진행
        if (Array.isArray(parsed)) {
          return parsed.map((s) => (typeof s === "string" ? s.trim().toLowerCase() : s));
        }
      } catch (e) {
        console.error("JSON 파싱 실패:", e);
      }
    }
    // 일반적인 콤마 기준 split 처리
    return value.split(",").map((s) => s.trim().toLowerCase());
  } else if (Array.isArray(value)) {
    return value.map((item) => (typeof item === "string" ? item.trim().toLowerCase() : item));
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



/* ──────────────────────────────────────────
+   0. (선택) MBTI 파싱 헬퍼가 필요하면 여기에
+────────────────────────────────────────── */

function parseMbti(val) {
  if (!val) return [];
  if (Array.isArray(val)) return val;
  if (typeof val === "string") {
    try {
      if (val.trim().startsWith("[")) return JSON.parse(val);
    } catch (_) {}
    return val.split(",").map((s) => s.trim());
  }
  return [];
}


/* ──────────────────────────────────────────
+   1. 메인 매칭 함수 (완성본)
+────────────────────────────────────────── */
function computeMatchScore(user, corp, userCareerCount, badgePoints = 0) {
  let score = 0;
 

  const detailScores = {
    location: 0,
    mbti: 0,
    career: 0,
    job: 0,
    workType: 0,
    appeal: 0,
    jobExp: 0,
  };
 
  /* (1) 경력 */
  let careerScore = 2;
  if (userCareerCount >= 3) careerScore = 5;
  else if (userCareerCount === 2) careerScore = 4;
  else if (userCareerCount === 1) careerScore = 3;
  score += careerScore;
  detailScores.career = careerScore;

  /* (2) 위치 */
  const locScore = arrayMatchScore(user.userLocations, corp.corpLocations);
  score += locScore;
  detailScores.location = locScore;

  /* (3) 직무 */
  const jobScore = arrayMatchScore(user.userJobs, corp.corpJobs);
  score += jobScore;
  detailScores.job = jobScore;

  /* (4) 근무 형태 */
  const workTypeScore = arrayMatchScore(
    user.userWorkTypes,
    corp.corpWorkTypes
  );
  score += workTypeScore;
  detailScores.workType = workTypeScore;

  /* (5) MBTI */
  const mbtiScore = mbtiMatchScore(user.userMbti, corp.corpMbti);
  score += mbtiScore;
  detailScores.mbti = mbtiScore;

  /* (6) 어필 키워드 */
  const appealScore = arrayMatchScore(user.userAppeal, corp.corpAppeal);
  score += appealScore;
  detailScores.appeal = appealScore;

  /* (7) 직무-경험 키워드 */
  const jobExpScore = arrayMatchScore(user.userExp, corp.corpExp);
  score += jobExpScore;
  detailScores.jobExp = jobExpScore;

  /* (8) 배지 가산점 */
  score += badgePoints; // 0 ~ 13

  return { total: score, detail: detailScores };
}

/**
 * 배열(또는 JSON/콤마 문자열)을 받아 공통점수(5·4·3)를 계산
 *  - 완전 동일(set 동등) ➜ 5
 *  - 교집합은 있으나 완전 동일은 아님 ➜ 4
 *  - 교집합 없음 ➜ 3
 */
function arrayMatchScore(userVal, corpVal) {
    const uArr = toStringArray(userVal);
    const cArr = toStringArray(corpVal);
    if (uArr.length === 0 || cArr.length === 0) return 3;
    const common = uArr.filter((x) => cArr.includes(x));
    if (common.length === 0) return 3;
    const setsEqual = common.length === uArr.length && common.length === cArr.length;
    return setsEqual ? 5 : 4;
  }
  
  /**
   * MBTI 전용: 4글자 모두 일치 = 5, 앞 2글자만 일치 = 4, 그 외 = 3
   */
  function mbtiMatchScore(userMbti, corpMbti) {
    if (!userMbti || !corpMbti) return 3;
    const u = String(userMbti).trim().toUpperCase();
    const c = String(corpMbti).trim().toUpperCase();
    if (u === c) return 5;
    if (u.slice(0, 2) === c.slice(0, 2)) return 4;
    return 3;
  }


/**
 * 기업의 첫 번째 숏폼 URL 반환 함수
 * ⚠️ 기업용 숏폼 기능은 현재 사용하지 않음 - 항상 null 반환
 */
async function getFirstCorpShortform(corpId) {
  // 기업용 숏폼 기능 비활성화 (테이블 없음)
  return null;

  /* 기존 코드 (비활성화)
  try {
    const [rows] = await db.query(
      `SELECT compressed_s3_key, s3_key
       FROM uploaded_shortforms_corp
       WHERE corp_id = ?
       ORDER BY upload_date ASC
       LIMIT 1`,
      [corpId]
    );
    if (rows.length === 0) return null;
    const key = rows[0].compressed_s3_key || rows[0].s3_key;
    return getPresignedUrl(key);
  } catch (err) {
    console.error("❌ [ERROR] 기업 숏폼 가져오기 실패:", err.message);
    return null;
  }
  */
}

async function getCorpImages(corpId) {
    try {
      const [imageRows] = await db.query(
        `SELECT COALESCE(compressed_s3_key, s3_key) AS img_key
         FROM   uploaded_images_corp
         WHERE  corp_id = ?
         ORDER  BY upload_date ASC
         LIMIT  5`,
        [corpId]
      );


      const imageUrls = imageRows.map((r) =>
        r.img_key ? getPresignedUrl(r.img_key) :
        "https://your-bucket/.../default_corp_image.jpg"
      );

      /* ✅ 배포 중인 앱이 corpImage1~5 를 읽으므로 그대로 내려줌 */
      return {
        corpImage1: imageUrls[0] || "",
        corpImage2: imageUrls[1] || "",
        corpImage3: imageUrls[2] || "",
        corpImage4: imageUrls[3] || "",
        corpImage5: imageUrls[4] || "",
        corpImages: imageUrls           // 배열도 함께 제공 (신규 UI용)
      };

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
    console.log("User Career Count:", userCareerCount);

    // userData 합치기
        // --- badge_points를 InquireUser 호출로부터 전달받았다고 가정 ---
    /* badge_points 쿼리값이 문자열이면 숫자로 변환 */
    const badge_points = Number(req.query.badge_points || 0);
      
    const userData = {
      id: userBase.id,
      birthdate: userBase.birthdate,
      gender: userBase.gender,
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
      badge_points,        // ★ 추가

      lat: null,
      lng: null,
    };

    // 5) 기업 목록 조회 (모든 기업)
    const [corpRows] = await db.query(`
      SELECT 
        ct.id AS target_id,        -- 필요 시 사용
        ci.corp_id AS corp_id,
        cm.business_name AS corpName,
        cm.representative_name AS representativeName,
        cm.companyphonenumber AS companyPhonenumber,
        cm.address AS corpAdrees,
        COALESCE(cm.profile_hidden,0) AS corpHidden,
        ci.category AS category,   -- 업체 직종
        ci.employee AS employee,
        ci.sales AS sales,
        ct.age AS workerAge,
        ct.career            AS careerNoPref,
        ct.gender            AS genderNoPref,
        ct.nationality       AS nationalityNoPref,
        ct.jobs              AS corpJobs,
        ct.locations         AS corpLocations,
        ct.work_types        AS corpWorkTypes,
        ct.date              AS workDate,
        ct.pay               AS workPay,
        ct.period            AS workPeriod,
        ct.work_positions AS workposition,
        ct.work_location AS worklocation,
        ct.work_days AS workday,
        ct.work_times AS worktime,
        ct.work_holidays AS workholiday,
        ct.work_benefits AS workbenefits,
        ck.appeal_status AS corpAppeal,
        ck.job_experience AS corpExp,
        ck.mbti AS corpMbti,
        ck.self_intro AS corpSelfIntro,
        ck.self_intro2 AS corpSelfIntro2,
        ck.self_intro3 AS corpSelfIntro3,
        ck.height AS corpHeight,
        ck.body AS corpBody,
        ck.face AS corpFace,
        ck.smoke AS corpSmoke,
        ck.drunk AS corpDrunk,
        ck.religion AS corpReligion,
        ck.specialty AS corpSepcialty,
        cr.corp_introduce AS corpIntro,
        cr.corp_different AS corpDifferent,
        CASE WHEN f.id IS NOT NULL THEN 1 ELSE 0 END AS applied
      FROM corp_target ct
      LEFT JOIN favorites f ON CAST(f.corp_id AS UNSIGNED) = CAST(ct.corp_id AS UNSIGNED) AND f.user_id = ?
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id
      LEFT JOIN corp_intro cr ON cr.corp_id = ct.corp_id
      LEFT JOIN company cm ON cm.id = ct.corp_id
      LEFT JOIN report_counts rc ON rc.target_type = 'corp' AND rc.target_id = ct.corp_id
      WHERE COALESCE(cm.profile_hidden,0) = 0
        AND COALESCE(rc.is_hidden, 0) = 0
      ORDER BY ct.created_at DESC
    `, [userId]);
    

    

    // 6) 각 기업과 매칭 점수 계산 및 이미지 가져오기
    const results = await Promise.all(
        corpRows.map(async (corp) => {
           const matchScore = computeMatchScore(
               userData,
               corp,
               userCareerCount,
               userData.badge_points || 0      // InquireUser 결과를 userData에 실어올 경우
             );
          const corpImgObj = await getCorpImages(corp.corp_id);
          const corpShortformUrl = await getFirstCorpShortform(corp.corp_id);
          const appliedFlag = (corp.applied === 1);
          console.log("[DEBUG] corpName:", corp.corpName, " matchScore:", matchScore);

          // (추가) 3‑2) 파일 타입별 존재 여부
          //const [fileRows] = await db.query(
            //`SELECT DISTINCT file_type FROM user_files WHERE user_id = ?`,
            //[user.id]
          // );
          //const fileTypes = fileRows.map(r => r.file_type);  // ['tax', 'employment', …]
          //const hasGrad   = fileTypes.includes('tax');        // D
          //const hasCert   = fileTypes.includes('employment'); // E
          //const hasPort   = fileTypes.includes('portfolio');  // F

          return {
            corpId: corp.corp_id,
            corpName: corp.corpName,  // 여기엔 디버그 문자열 추가 X
            representativeName: corp.representativeName,
            companyPhonenumber: corp.companyPhonenumber,
            careerNoPref: corp.careerNoPref,
            genderNoPref: corp.genderNoPref,
            nationalityNoPref: corp.nationalityNoPref,
            corpAdrees: corp.corpAdrees,
            category: corp.category,
            employee: corp.employee,
            sales: corp.sales,
            workposition: corp.workposition,
            worklocation: corp.worklocation,
            workday: corp.workday,
            worktime: corp.worktime,
            workholiday: corp.workholiday,
            workbenefits: corp.workbenefits,
            corpSelfIntro: corp.corpSelfIntro,
            corpSelfIntro2: corp.corpSelfIntro2,
            corpSelfIntro3: corp.corpSelfIntro3,
            corpHeight: corp.corpHeight,
            corpFace: corp.corpFace,
            corpSmoke: corp.corpSmoke,
            corpDrunk: corp.corpDrunk,
            corpReligion: corp.corpReligion,
            corpSepcialty: corp.corpSepcialty,
            workerAge: corp.workerAge,
            corpWorkTypes: corp.corpWorkTypes,
            corpLocations: corp.corpLocations,
            corpJobs: corp.corpJobs,
            workPay: corp.workPay,
            corpmbti: corp.mbti,
            ...corpImgObj,
            corpShortformUrl,

            matchScore,
            corpIntro: corp.corpIntro || "",
            corpDifferent: corp.corpDifferent || "",
            userIntro: userData.userIntro || "",  // userData는 "userData 합치기"에서 구성된 객체        // matchScore: { total, detail: { ... } }
            applied: appliedFlag, // 클라이언트에 내려줄 필드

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




module.exports = router;
