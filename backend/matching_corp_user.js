// matching_corp_user.js
const express = require("express");
const router = express.Router();
const db = require("./db");
const AWS = require("aws-sdk");
const matchingV3 = require("./matching_utils_v3"); // ✅ 개선된 매칭 알고리즘 v3.0 (교집합 기반)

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
        Expires: 86400, // 24시간 동안 유효 (캐시 고려)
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
+   1. 메인 매칭 함수 (개선 v2.0 - 가중치 기반)
+────────────────────────────────────────── */
function computeMatchScore(user, corp, userCareerCount, badgePoints = 0) {
  // ✅ v2.0 가중치 기반 매칭 점수 계산
  const userDataForV2 = {
    userLocations: user.userLocations,
    selectedJobs: user.userJobs,
    pay: user.userPay,
    birthdate: user.birthdate,
    work_types: user.userWorkTypes,
    careerCount: userCareerCount,
    period: user.userPeriod,
    mbti: user.userMbti,
    appeal: user.userAppeal,
    job_experience: user.userExp,
    gender: user.gender,
    nationality: user.nationality,
    education_level: user.userSchoolLevel,
    smoke: user.smoke,
    drunk: user.drunk,
    religion: user.religion,
    height: user.height,
    body: user.body,
    face: user.face,
  };

  const corpDataForV2 = {
    corpLocations: corp.corpLocations,
    selectedJobs: corp.corpJobs,
    pay: corp.workPay,
    target_age: corp.workerAge,
    work_types: corp.corpWorkTypes,
    career_pref: corp.careerNoPref,
    period: corp.workPeriod,
    mbti: corp.corpMbti,
    appeal: corp.corpAppeal,
    job_experience: corp.corpExp,
    target_gender: corp.genderNoPref,
    target_nationality: corp.nationalityNoPref,
    education_requirement: corp.education_requirement,
    smoke: corp.corpSmoke,
    drunk: corp.corpDrunk,
    religion: corp.corpReligion,
    height: corp.corpHeight,
    body: corp.corpBody,
    face: corp.corpFace,
  };

  // ✅ v3.0 알고리즘으로 점수 계산 (교집합 기반)
  const matchResult = matchingV3.computeWeightedMatchScore(
    userDataForV2,
    corpDataForV2,
    badgePoints
  );

  console.log(
    `[MATCH V3] corpId ${corp.corp_id} | userId ${user.id} | total ${matchResult.total}`,
    matchResult.detail
  );

  return matchResult;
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
 * 유저의 첫 번째 숏폼 URL 반환 함수
 */
async function getFirstUserShortform(userId) {
  try {
    const [rows] = await db.query(
      `SELECT compressed_s3_url, s3_url, compressed_s3_key, s3_key
       FROM uploaded_shortforms
       WHERE user_id = ?
       ORDER BY upload_date ASC
       LIMIT 1`,
      [userId]
    );
    if (rows.length === 0) return null;

    // ✅ URL이 있으면 URL 사용 (빠름), 없으면 KEY로 presigned URL 생성
    const url = rows[0].compressed_s3_url || rows[0].s3_url;
    if (url) return url;

    const key = rows[0].compressed_s3_key || rows[0].s3_key;
    return key ? getPresignedUrl(key) : null;
  } catch (err) {
    console.error("[ERROR] 숏폼 가져오기 실패:", err);
    return null;
  }
}

/**
 * [기업 → 유저 매칭]
 * 기업(corpId)의 정보를 기준으로 모든 유저와의 매칭 점수를 계산하여 반환
 */
router.get("/company", async (req, res) => {
  const { corpId, reset } = req.query;
  if (!corpId) {
    return res.status(400).json({ message: "corpId가 필요합니다." });
  }

  const shouldReset = reset === 'true';
  console.log(`[RESET] corpId ${corpId} - reset mode: ${shouldReset}`);

  try {
    // 1) 특정 기업 정보 가져오기 - v2.0 추가 필드 포함
    const [corpRows] = await db.query(`
      SELECT
        ct.id AS target_id,
        ci.corp_id AS corp_id,
        cm.business_name AS corpName,
        ci.category AS category,
        ct.age AS workerAge,
        ct.career            AS careerNoPref,
        ct.gender            AS genderNoPref,
        ct.nationality       AS nationalityNoPref,
        NULL                 AS education_requirement,
        ct.jobs              AS corpJobs,
        ct.locations         AS corpLocations,
        ct.work_types        AS corpWorkTypes,
        ct.date              AS workDate,
        ct.pay               AS workPay,
        ct.period            AS workPeriod,
        ck.appeal_status AS corpAppeal,
        ck.job_experience AS corpExp,
        ck.mbti AS corpMbti,
        ck.height AS corpHeight,
        ck.body AS corpBody,
        ck.face AS corpFace,
        ck.smoke AS corpSmoke,
        ck.drunk AS corpDrunk,
        ck.religion AS corpReligion,
        cr.corp_introduce AS corpIntro,
        cr.corp_different AS corpDifferent
      FROM corp_target ct
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id
      LEFT JOIN corp_intro cr ON cr.corp_id = ct.corp_id
      LEFT JOIN company cm ON cm.id = ct.corp_id
      WHERE ct.corp_id = ?
      LIMIT 1
    `, [corpId]);

    // ✅ corp_target이 없는 경우 (프로필 미완료) - 기본값으로 설정하여 유저 목록 표시
    let corpData;
    if (corpRows.length === 0) {
      console.log(`[INFO] corpId ${corpId}: corp_target 없음 (프로필 미완료) - 기본값으로 유저 목록 조회`);
      // 기본 기업 정보만 가져오기
      const [basicCorpRows] = await db.query(`
        SELECT cm.id AS corp_id, cm.business_name AS corpName
        FROM company cm WHERE cm.id = ?
      `, [corpId]);

      if (basicCorpRows.length === 0) {
        return res.status(404).json({ message: "해당 기업이 존재하지 않습니다." });
      }

      // 기본값으로 corpData 설정 (매칭 점수 계산 시 사용)
      corpData = {
        corp_id: basicCorpRows[0].corp_id,
        corpName: basicCorpRows[0].corpName,
        corpJobs: null,
        corpLocations: null,
        corpWorkTypes: null,
        workPay: null,
        workerAge: null,
        careerNoPref: null,
        workPeriod: null,
        corpMbti: null,
        corpAppeal: null,
        corpExp: null,
        genderNoPref: null,
        nationalityNoPref: null,
        education_requirement: null,
        corpSmoke: null,
        corpDrunk: null,
        corpReligion: null,
        corpHeight: null,
        corpBody: null,
        corpFace: null,
      };
    } else {
      corpData = corpRows[0];
    }

    // 2) 모든 유저 정보 가져오기 (비공개 유저 및 신고된 유저 제외)
    // ✅ reset=true일 경우 모든 유저를 applied=false로 표시 (다시 추천)
    // ✅ 수정: 찜한 유저도 목록에 포함 (찜 목록에서 볼 수 있도록)
    // ✅ 프로필 미입력 유저 필터링: job_preferences.jobs + user_keywords.self_intro 필수
    //    (7_select_additional_data_etc 직전 단계인 6_input_self_introduce까지 완료해야 노출)
    // ✅ applied: 유저가 기업에 지원했는지 여부 (favorites 테이블 - user → corp)
    // ✅ favorites_corp는 기업이 유저를 찜한 것 (corp → user) - isLiked에서 사용
    const userQuery = shouldReset
      ? `SELECT u.id, u.birthdate, u.username, u.name, u.address, u.gender, u.nationality,
               0 AS applied
          FROM users u
          INNER JOIN job_preferences jp ON jp.user_id = u.id
          INNER JOIN user_keywords uk ON uk.user_id = u.id
          LEFT JOIN report_counts rc ON rc.target_type = 'user' AND rc.target_id = u.id
         WHERE COALESCE(u.profile_hidden, 0) = 0
           AND COALESCE(rc.is_hidden, 0) = 0
           /* ✅ user_keywords 필수 필드 */
           AND uk.job_experience IS NOT NULL AND uk.job_experience != '' AND uk.job_experience != '[]'
           AND uk.mbti IS NOT NULL AND uk.mbti != ''
           AND uk.appeal_status IS NOT NULL AND uk.appeal_status != '' AND uk.appeal_status != '[]'
           /* ✅ job_preferences 필수 필드 */
           AND jp.locations IS NOT NULL AND jp.locations != '' AND jp.locations != '[]'
           AND jp.jobs IS NOT NULL AND jp.jobs != '' AND jp.jobs != '[]'`
      : `SELECT u.id, u.birthdate, u.username, u.name, u.address, u.gender, u.nationality,
               CASE WHEN f.id IS NOT NULL THEN 1 ELSE 0 END AS applied
          FROM users u
          INNER JOIN job_preferences jp ON jp.user_id = u.id
          INNER JOIN user_keywords uk ON uk.user_id = u.id
          LEFT JOIN favorites f ON f.user_id = u.id AND f.corp_id = ?
          LEFT JOIN report_counts rc ON rc.target_type = 'user' AND rc.target_id = u.id
         WHERE COALESCE(u.profile_hidden, 0) = 0
           AND COALESCE(rc.is_hidden, 0) = 0
           /* ✅ user_keywords 필수 필드 */
           AND uk.job_experience IS NOT NULL AND uk.job_experience != '' AND uk.job_experience != '[]'
           AND uk.mbti IS NOT NULL AND uk.mbti != ''
           AND uk.appeal_status IS NOT NULL AND uk.appeal_status != '' AND uk.appeal_status != '[]'
           /* ✅ job_preferences 필수 필드 */
           AND jp.locations IS NOT NULL AND jp.locations != '' AND jp.locations != '[]'
           AND jp.jobs IS NOT NULL AND jp.jobs != '' AND jp.jobs != '[]'`;

    const [userBaseRows] = await db.query(userQuery, shouldReset ? [] : [corpId]);
    // 3) 각 유저별 매칭 점수 계산
    const results = await Promise.all(
      userBaseRows.map(async (user) => {
        const corpShortformUrl = await getFirstUserShortform(user.id);

        // (A) 유저가 corpId에 지원했는지 조회
        // user_id, corp_id가 문자열로 저장되어 있어 CAST 처리
        const [favoriteRows] = await db.query(
          "SELECT 1 FROM favorites WHERE CAST(user_id AS UNSIGNED) = ? AND CAST(corp_id AS UNSIGNED) = ? LIMIT 1",
          [user.id, corpData.corp_id]
        );
        const hasApplied = favoriteRows.length > 0; // 있으면 true

        const [likedRows] = await db.query(
          "SELECT 1 FROM favorites_corp WHERE CAST(user_id AS UNSIGNED) = ? AND CAST(corp_id AS UNSIGNED) = ? LIMIT 1"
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

        // user_career count & details
        const [[careerCountResult]] = await db.query(
          "SELECT COUNT(*) AS cnt FROM user_career WHERE user_id = ?",
          [user.id]
        );
        const userCareerCount = careerCountResult.cnt || 0;

        // ✅ 경력 상세 정보 가져오기
        const [careerRows] = await db.query(
          "SELECT company, task, duration FROM user_career WHERE user_id = ? ORDER BY id ASC",
          [user.id]
        );
        const userCareers = careerRows || [];

            // (추가) 3‑2) 파일 타입별 존재 여부 및 포트폴리오 URL
        const [fileRows] = await db.query(
          `SELECT file_type, original_s3_url, compressed_s3_url
           FROM user_files WHERE user_id = ?`,
          [user.id]
        );
        const fileTypes = fileRows.map((r) => r.file_type);
        const hasGrad   = fileTypes.includes("tax");
        const hasCert   = fileTypes.includes("employment");
        const hasPort   = fileTypes.includes("portfolio");

        // ✅ 포트폴리오 파일의 URL 가져오기
        const portfolioFile = fileRows.find((r) => r.file_type === "portfolio");
        let portfolioUrl = null;
        if (portfolioFile) {
          const s3Url = portfolioFile.compressed_s3_url || portfolioFile.original_s3_url;
          console.log(`[DEBUG] Portfolio raw URL: ${s3Url}`);

          if (s3Url) {
            // URL에서 S3 키 추출
            let s3Key = null;

            if (s3Url.startsWith('http')) {
              // 전체 URL에서 키 추출
              // 예: https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/78-xxx.docx
              //     → 78-xxx.docx
              try {
                const url = new URL(s3Url);
                s3Key = url.pathname.substring(1); // 앞의 '/' 제거
                console.log(`[DEBUG] Extracted S3 key from URL: ${s3Key}`);
              } catch (e) {
                console.error(`[ERROR] URL 파싱 실패: ${e.message}`);
                s3Key = s3Url; // 파싱 실패 시 원본 사용
              }
            } else {
              // 이미 S3 키 형식
              s3Key = s3Url;
            }

            // Presigned URL 생성
            if (s3Key) {
              portfolioUrl = getPresignedUrl(s3Key);
              console.log(`[DEBUG] Portfolio presigned URL generated: ${portfolioUrl ? 'success' : 'failed'}`);
            }
          }
        }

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
          `basic=${basicBadgeCount} | ` +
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
          userImage: userImages[0] || null,
          matchScore,  // { total, detail }
          // ✅ 기업 정보 추가 (AI 분석용)
          corpIntro: corpData.corpIntro || "",
          corpDifferent: corpData.corpDifferent || "",
          corpJobs: corpData.corpJobs || "",
          corpWorkTypes: corpData.corpWorkTypes || "",
          corpLocations: corpData.corpLocations || "",
          corpSalary: corpData.workPay || "",
          corpName: corpData.corpName || "",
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
          applied: user.applied || 0,  // ✅ SQL에서 가져온 applied 필드 추가
          hasApplied,  // 지원 여부
          isLiked, // 찜 여부
          address: user.address || "지역 정보 없음",
          userExp: userKeywords.job_experience,
          userMbti: userKeywords.mbti,
          userAppeal: userKeywords.appeal_status,
          gender: user.gender,
          nationality: user.nationality,
          careerCount: userCareerCount,
          user_career: userCareers,  // ✅ 경력 상세 정보 추가
          hasGrad: hasGrad,
          hasCert: hasCert,
          hasPort: hasPort,
          portfolioUrl: portfolioUrl,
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
