// inquireUser.js
const express = require("express");
const pool = require("./db");
const router = express.Router();

// (A) Presigned 관련 모듈 import
const { getPresignedUrl } = require("./getPresignedUrl"); 
  // ↑ 위에서 작성한 유틸 (또는 같은 파일에 직접 선언해도 됩니다)

// ✅ 조회수 카운트 조회: /InquireUser/count?user_id=123
router.get("/count", async (req, res) => {
  try {
    const userId = Number(req.query.user_id);
    if (!userId) {
      return res.status(400).json({ success: false, message: "user_id required" });
    }
    const [[row]] = await pool.query(
      "SELECT profile_view_count AS view_count FROM users WHERE id = ?",
      [userId]
    );
    return res.json({ success: true, view_count: row?.view_count ?? 0 });
  } catch (e) {
    console.error("❌ [/InquireUser/count] err:", e);
    return res.status(500).json({ success: false, message: "server error" });
  }
});

// ✅ 조회수 증가: /InquireUser/view
router.post("/view", async (req, res) => {
  try {
    const { user_id } = req.body || {};
    if (!user_id) {
      return res.status(400).json({ success: false, message: "user_id required" });
    }
    // ⚠️ last_profile_view_at 컬럼이 DB에 없으므로 제거
    await pool.query(
      "UPDATE users SET profile_view_count = profile_view_count + 1 WHERE id = ?",
      [user_id]
    );
    return res.json({ success: true });
  } catch (e) {
    console.error("❌ [/InquireUser/view] err:", e);
    return res.status(500).json({ success: false, message: "server error" });
  }
});

router.get("/:id", async (req, res) => {
  const userId = Number(req.params.id);
  console.log(`🔍 [REQUEST] userId = ${userId}`);

  if (!userId) {
    return res.status(400).json({
      success: false,
      message: "유효한 ID가 필요합니다.",
    });
  }

  try {
    // (1) 기본정보
    const userQuery = `
    SELECT username, password, name, gender, nationality, birthdate, phone, address, detailed_address, delete_requested_at, deleted_at, google_uid, google_email, apple_uid, apple_email, affiliation_code, kakao_uid, kakao_nickname, naver_uid, service_terms, information_terms, gps_terms, marketing_terms, terms_agree_time, certified_date, news_agency, profile_hidden, profile_view_count 
    FROM users
    WHERE id = ?
  `;
    const [userRows] = await pool.query(userQuery, [userId]);
    if (userRows.length === 0) {
      return res.status(404).json({
        success: false,
        message: "해당 ID에 대한 회원 정보가 없습니다.",
      });
    }
    const basicInfo = userRows[0];

    // (2) 학력
    const eduQuery = "SELECT level, state, school_name, duration FROM user_education WHERE user_id = ?";
    const [eduRows] = await pool.query(eduQuery, [userId]);
    // const education = eduRows.length > 0 ? eduRows[0] : null;  ❌ 단일
    const education = eduRows;  // ✅ 배열로

    // (3) 경력
    const careerQuery = "SELECT company, task, duration FROM user_career WHERE user_id = ?";
    const [careerRows] = await pool.query(careerQuery, [userId]);
    // const career = careerRows.length > 0 ? careerRows[0] : null;  ❌ 단일
    const career = careerRows;  // ✅ 배열로

    const [careerCntRows] = await pool.query(
            "SELECT COUNT(*) AS cnt FROM user_career WHERE user_id = ?",
            [userId]
          );
    const careerCount = careerCntRows[0].cnt;

    // (추가) 3‑2) 파일 타입별 존재 여부
    const [fileRows] = await pool.query(
      `SELECT DISTINCT file_type FROM user_files WHERE user_id = ?`,
      [userId]
    );
    const fileTypes = fileRows.map(r => r.file_type);  // ['tax', 'employment', …]
    const hasGrad   = fileTypes.includes('tax');        // D
    const hasCert   = fileTypes.includes('employment'); // E
    const hasPort   = fileTypes.includes('portfolio');  // F

    // (4) 채용조건 (CSV 문자열 그대로)
    const recruitmentQuery = `
      SELECT work_types, locations, jobs, period, date, pay
      FROM job_preferences
      WHERE user_id = ?`;
    const [recruitRows] = await pool.query(recruitmentQuery, [userId]);
    const recruitment = recruitRows.length > 0 ? recruitRows[0] : null;

    // (5) 키워드 (CSV 문자열 그대로)
    const keywordsQuery = `
      SELECT job_experience, mbti, appeal_status, self_intro, self_intro2, self_intro3, height, body, face, smoke, drunk, religion, specialty 
      FROM user_keywords
      WHERE user_id = ?`;
    const [keywordRows] = await pool.query(keywordsQuery, [userId]);
    const keywords = keywordRows.length > 0 ? keywordRows[0] : null;

    

        // ─── 모든 사진 가져오기 (main 우선, 나머지는 업로드 순서대로) ───
        const [imageRows] = await pool.query(
          `
            SELECT s3_key, compressed_s3_key
            FROM uploaded_images
            WHERE user_id = ?
            ORDER BY 
              CASE WHEN type = 'main' THEN 0 ELSE 1 END,
              upload_date ASC
          `,
          [userId]
        );

    // (6) 업로드 파일 전체
    const [userFiles] = await pool.query(
      `
      SELECT id, file_type, original_name, stored_name, original_s3_url, compressed_s3_url, created_at
      FROM user_files
      WHERE user_id = ?
      ORDER BY id ASC
      `,
      [userId]
    );

      /* 6-B) 숏폼 (uploaded_shortforms) ------------------------------ */
      const [shortRows] = await pool.query(
        `
        SELECT compressed_s3_key, s3_key
        FROM uploaded_shortforms
        WHERE user_id = ?
        ORDER BY id DESC
        LIMIT 1
        `,
        [userId]
      );
    
      const hasShortform = shortRows.length > 0;
      const shortformUrl = hasShortform
        ? getPresignedUrl(
            shortRows[0].compressed_s3_key || shortRows[0].s3_key
          )
        : null;

            // ① 프로필 이미지 = 리스트의 첫 번째(= 최초 업로드) 항목
            let userImageUrl = null;
            if (imageRows.length) {
              const first = imageRows[0]; // ASC 정렬이므로 earliest
              userImageUrl = getPresignedUrl(
                first.compressed_s3_key || first.s3_key
              );
            }
        
            // ② user_files 리스트에 ‘image’ 타입 항목으로 합치기 (뱃지 카운트용)
            const imageFiles = imageRows.map((r) => ({
              file_type: "image",
              original_s3_url: r.s3_key ? getPresignedUrl(r.s3_key) : null,
              compressed_s3_url: r.compressed_s3_key
                ? getPresignedUrl(r.compressed_s3_key)
                : null,
            }));
            const mergedFiles = [...userFiles, ...imageFiles];

    /* ────────────────────────────────────────────────
       📌  배지(Badge) 계산
       ------------------------------------------------*/
    const badgeFlags = {
      shortform: hasShortform,
      grad: hasGrad,
      cert: hasCert,
      port: hasPort,
    };

    // 이미지 뱃지: 4장 = +1, 5장↑ = +2
    const imageCount  = imageRows.length;
    const imageExtra  = imageCount >= 5 ? 2 : imageCount === 4 ? 1 : 0;
    badgeFlags.image  = imageCount >= 4;

    // addinfo2 파일 여부 (+5점)
    const hasAddinfo2 = fileTypes.includes("addinfo2");
    badgeFlags.addinfo2 = hasAddinfo2;

    const basicBadgeCount = Object.values(badgeFlags).filter(Boolean).length;
    const badgePoints =
      basicBadgeCount + imageExtra + (hasAddinfo2 ? 5 : 0);  // 0‒13


    // 묶어서 반환
    const userData = {
      users: {
        ...basicInfo,
        user_image: userImageUrl,  // presigned URL
      },
      user_education: education,
      user_career: career,
      job_preferences: recruitment,
      user_keywords: keywords,
      user_files: mergedFiles,

      /* --- 배지 관련 --- */
      badge_flags: badgeFlags,
      badge_basic_count: basicBadgeCount,
      image_extra_points: imageExtra,
      badge_points: badgePoints,

      has_shortform: hasShortform,
      shortform_url: shortformUrl,
      careerCount,
      hasGrad,
      hasCert,
      hasPort
    };

    console.log(
      `[SUCCESS] userId=${userId} 데이터 반환 (badge_points=${badgePoints})`
    );


    return res.json({ success: true, data: userData });
  } catch (err) {
    console.error("❌ [ERROR] SQL:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류 (개인 회원 조회 실패)",
    });
  }
});

module.exports = router;
