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

// 배열/객체/문자열을 보기 좋은 "A, B" 문자열로 통일
function toPlainString(val) {
  if (val == null) return null;
  if (Array.isArray(val)) {
    return val.filter(Boolean).map(String).join(", ");
  }
  if (typeof val === "string") {
    const s = val.trim();
    if (!s) return null;
    // JSON 문자열이면 파싱 시도 후 다시 조인
    if (s.startsWith("[") || s.startsWith("{")) {
      try {
        const parsed = JSON.parse(s);
        if (Array.isArray(parsed)) return parsed.filter(Boolean).map(String).join(", ");
        if (parsed && typeof parsed === "object") return Object.values(parsed).filter(Boolean).map(String).join(", ");
      } catch (_) {}
    }
    // 일반 문자열
    return s;
  }
  if (typeof val === "object") {
    return Object.values(val).filter(Boolean).map(String).join(", ");
  }
  return String(val);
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

    /* ✅ 여기서 한눈에 보기 위한 LOG 추가 */
  console.log(
    `[MATCH] computeMatchScore → userId ${user.id} | corpId ${corp.corp_id} | total ${score}`,
    detailScores
  );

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
        cm.business_name AS corpName,
        ci.category AS category,
        ct.career            AS careerNoPref,
        ct.gender            AS genderNoPref,
        ct.nationality       AS nationalityNoPref,
        ct.jobs              AS corpJobs,
        ct.locations         AS corpLocations,
        ct.work_types        AS corpWorkTypes,
        ct.date              AS workDate,
        ct.pay               AS workPay,
        ct.period            AS workPeriod,
        ck.appeal_status AS corpAppeal,
        ck.job_experience AS corpExp,
        ck.mbti AS corpMbti,
        cr.corp_introduce AS corpIntro,
        cr.corp_different AS corpDifferent
      FROM corp_target ct
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id 
      LEFT JOIN corp_intro cr ON cr.corp_id = ct.corp_id
      LEFT JOIN company         cm ON cm.id       = ct.corp_id   -- ★ 추가


      WHERE ct.corp_id = ?
      LIMIT 1
    `, [corpId]);

    if (corpRows.length === 0) {
      return res.status(404).json({ message: "해당 기업이 존재하지 않습니다." });
    }
    const corpData = corpRows[0];

    // 2) 모든 유저 정보 가져오기 (비공개 유저 제외)
    const [userBaseRows] = await db.query(`
      SELECT id, birthdate, username, name, address, gender, nationality
        FROM users
       WHERE COALESCE(profile_hidden, 0) = 0
    `);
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
          "SELECT appeal_status, job_experience, mbti, self_intro, self_intro2, self_intro3, height, body, face, smoke, drunk, religion, specialty FROM user_keywords WHERE user_id = ?",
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

        // job_preferences
         const [eduRows] = await db.query(
           `SELECT school_name, level, state
            FROM user_education
            WHERE user_id = ?`,
            [user.id]
           );
        const userEdu = eduRows[0] || {};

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
        const fileTypes = fileRows.map((r) => r.file_type);
        const hasGrad   = fileTypes.includes("tax");
        const hasCert   = fileTypes.includes("employment");
        const hasPort   = fileTypes.includes("portfolio");

        /* 🏅 뱃지 계산 */
        const hasShortform = !!corpShortformUrl;
        const imageCount   = userImages.length;
        const imageExtra   = imageCount >= 5 ? 2 : imageCount === 4 ? 1 : 0;
        const hasImageBadge = imageCount >= 4;
        const hasAddinfo2  = fileTypes.includes("addinfo2");
        const careerExtra    = Math.min(userCareerCount, 3);   // 0‥3
        const hasCareerBadge = userCareerCount > 0;

        const badgeFlags = {
          career:   hasCareerBadge,  // ← 추가 (1 점)
          shortform: hasShortform,
          grad: hasGrad,
          cert: hasCert,
          port: hasPort,
          image: hasImageBadge,
          addinfo2: hasAddinfo2,
        };

        /* career·addinfo2는 기본 개수에서 제외 → 중복 방지 */
        const basicBadgeCount = Object.entries(badgeFlags)
          .filter(([k, v]) => v && !["career", "addinfo2"].includes(k)).length;
         const badgePoints =
             basicBadgeCount          // 일반 뱃지 1점씩
           + imageExtra               // 사진 4장(+1) / 5장(+2)
           + careerExtra              // 경력 1~3점
           + (hasAddinfo2 ? 5 : 0);   // 추가서류 5점

        // ✅ 뱃지 점수 상세 로그 
        console.log(
          `[BADGE] user ${user.id} | ` +
          `flags=${JSON.stringify(badgeFlags)} | ` +
          `careerExtra=${careerExtra} | imgExtra=${imageExtra} | ` +

          `basic=${basicBadgeCount} | imgExtra=${imageExtra} | ` +
          `addinfo2=${hasAddinfo2 ? 5 : 0} | badgePoints=${badgePoints}`
        );

        // 유저 데이터 합치기
        const userData = {
          id: user.id,
          birthdate: user.birthdate,
          userName: user.name,  
          userName1: user.username,  
          gender: user.gender,
          nationality: user.nationality,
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
          smoke: userKeywords.smoke || null,
          drunk: userKeywords.drunk || null,
          religion: userKeywords.religion || null,
          specialty: userKeywords.specialty || null,

          userJobs: userPref.jobs || null,
          userLocations: userPref.locations || null,
          userWorkTypes: userPref.work_types || null,
          userPay: userPref.pay || null,
          userPeriod: userPref.period || null,
          userDate: userPref.date || null,
          userSchool: userEdu.school_name || null,
          userSchoolLevel: userEdu.level || null,
          userSchoolState: userEdu.state || null,
          lat: null,
          lng: null,
          badge_points: badgePoints,
          badge_flags: badgeFlags,
          badge_basic_count: basicBadgeCount,
          image_extra_points: imageExtra,
          userCareerCount,    // 숫자
          hasGrad,        // true / false
          hasCert,
          hasPort
        };

        // 매칭 점수 산출
        const matchScore = computeMatchScore(
          userData,
          corpData,
          userCareerCount,
          badgePoints          // ← 유저 전용 뱃지 가산점
        );

                /* ✅ 리스트에 노출될 유저별 점수 LOG */
        console.log(
          `[LIST] corpId ${corpData.corp_id} ↔ userId ${user.id} ` +
          `| total ${matchScore.total} | ` +
          `location ${matchScore.detail.location} · mbti ${matchScore.detail.mbti} ` +
          `· career ${matchScore.detail.career} · job ${matchScore.detail.job} ` +
          `· workType ${matchScore.detail.workType} · appeal ${matchScore.detail.appeal} ` +
          `· jobExp ${matchScore.detail.jobExp} · badge ${badgePoints}`
        );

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

        console.log(`[DEBUG] user ${user.id} - username: '${user.username}', name: '${user.name}'`);

        return {
          userId: user.id,
          userImage1: userImages[0] || null,
          userImage2: userImages[1] || null,
          userImage3: userImages[2] || null,
          userImage4: userImages[3] || null,
          userImage5: userImages[4] || null,
          corpShortformUrl,
          birthdate: user.birthdate,
          userName: user.name,
          userName1: user.username,  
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
          smoke: userKeywords.smoke,
          drunk: userKeywords.drunk,
          religion: userKeywords.religion,
          specialty: userKeywords.specialty,
          userSchool: userEdu.school_name,
          userSchoolLevel: userEdu.level,
          userSchoolState: userEdu.state,
          userJobs: userPref.jobs || null,   
          userWorkTypes: userPref.work_types || null,  
          userPay:    toPlainString(userPref.pay)    || null,
          userPeriod: toPlainString(userPref.period) || null,
          userDate:   toPlainString(userPref.date)   || null,     
          hasApplied,  // <--- 추가: 지원 여부
          isLiked, // ✅ 찜 여부 추가
          address: user.address || "지역 정보 없음",  // <-- 여기서 추가
          userExp: userKeywords.job_experience,
          userMbti: userKeywords.mbti,
          userAppeal: userKeywords.appeal_status,
          gender: user.gender,
          nationality: user.nationality,
          careerCount: userCareerCount,   // 👈 경력 수
          hasGrad: hasGrad,           // 👈 졸업증빙 여부
          hasCert: hasCert,           // 👈 자격증 여부
          hasPort: hasPort,           // 👈 포트폴리오 여부
          badge_points: badgePoints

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
