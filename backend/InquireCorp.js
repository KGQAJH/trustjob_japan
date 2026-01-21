// InquireCorp.js
const express = require("express");
const pool = require("./db");
const router = express.Router();

// (A) Presigned 관련 모듈 import
const { getPresignedUrl_corp } = require("./getPresignedUrl_corp");
  // ↑ 위에서 작성한 유틸 (또는 같은 파일에 직접 선언해도 됩니다)


  // ✅ 조회수 카운트 조회: /InquireUser/count?user_id=123
router.get("/count", async (req, res) => {
  try {
    const corpId = Number(req.query.corp_id);
    if (!corpId) {
      return res.status(400).json({ success: false, message: "corp_id required" });
    }
    const [[row]] = await pool.query(
      "SELECT profile_view_count AS view_count FROM company WHERE id = ?",
      [corpId]
    );
    return res.json({ success: true, view_count: row?.view_count ?? 0 });
  } catch (e) {
    console.error("❌ [/InquireCorp/count] err:", e);
    return res.status(500).json({ success: false, message: "server error" });
  }
});

// ✅ 조회수 증가: /InquireUser/view
router.post("/view", async (req, res) => {
  try {
    const { corp_id } = req.body || {};
    if (!corp_id) {
      return res.status(400).json({ success: false, message: "corp_id required" });
    }
    // ⚠️ last_profile_view_at 컬럼이 DB에 없으므로 제거
    await pool.query(
      "UPDATE company SET profile_view_count = profile_view_count + 1 WHERE id = ?",
      [corp_id]
    );
    return res.json({ success: true });
  } catch (e) {
    console.error("❌ [/InquireCorp/view] err:", e);
    return res.status(500).json({ success: false, message: "server error" });
  }
});

router.get("/:id", async (req, res) => {
  const corpId = Number(req.params.id);
  console.log(`🔍 [REQUEST] corpId = ${corpId}`);

  if (!corpId) {
    console.log("[ERROR] corpId가 유효하지 않음:", req.params.id);
    return res.status(400).json({
      success: false,
      message: "유효한 ID가 필요합니다.",
    });
  }

  try {
    console.log(`[SQL] SELECT username, password, business_name, business_type, business_number, companyphonenumber, address, detailed_address, representative_name FROM company WHERE id = ${corpId}`);
const companyQuery = `
  SELECT username, password, business_name, business_type, business_number, companyphonenumber, address, detailed_address, representative_name, proof_ok
  FROM company
  WHERE id = ?
`;
const [companyRows] = await pool.query(companyQuery, [corpId]);
console.log("[SQL RESULT] company =>", companyRows);

// ✅ company 테이블에 데이터가 없으면 404 반환
if (companyRows.length === 0) {
  console.log(`[ERROR] company 테이블에 해당 corp_id=${corpId} 레코드가 없음`);
  return res.status(404).json({
    success: false,
    message: "해당 ID에 대한 기업 정보가 없습니다.",
  });
}

const companyInfo = companyRows[0];

    // 1) 기업 기본 정보 (corp_information이 없어도 진행)
    console.log(`[SQL] SELECT sales, employee, category FROM corp_information WHERE corp_id = ${corpId}`);
    const corpQuery = "SELECT sales, employee, category FROM corp_information WHERE corp_id = ?";
    const [corpRows] = await pool.query(corpQuery, [corpId]);
    console.log("[SQL RESULT] corp_information =>", corpRows);

    // ✅ corp_information이 없어도 company 테이블 정보로 진행 (SNS 회원가입 시)
    const basicInfo = corpRows.length > 0 ? corpRows[0] : {};
    if (corpRows.length === 0) {
      console.log(`[INFO] corp_information에 해당 corp_id=${corpId} 레코드가 없음 - company 테이블 정보로 진행`);
    }

    // 2) 업체 소개
    console.log(`[SQL] SELECT corp_introduce, corp_different FROM corp_intro WHERE corp_id = ${corpId}`);
    const introQuery = "SELECT corp_introduce, corp_different FROM corp_intro WHERE corp_id = ?";
    const [introRows] = await pool.query(introQuery, [corpId]);
    console.log("[SQL RESULT] corp_intro =>", introRows);
    const intro = introRows.length > 0 ? introRows[0] : null;

    // 3) 채용 조건
    console.log(`[SQL] SELECT gender, nationality, ... FROM corp_target WHERE corp_id = ${corpId}`);
    const recruitmentQuery = `
      SELECT gender, career, nationality, work_types, work_types, locations, jobs, period, age, date, pay, work_positions,
         work_location, work_days, work_times, work_holidays, work_benefits
      FROM corp_target
      WHERE corp_id = ?
    `;
    const [recruitRows] = await pool.query(recruitmentQuery, [corpId]);
    console.log("[SQL RESULT] corp_target =>", recruitRows);
    const recruitment = recruitRows.length > 0 ? recruitRows[0] : null;

    // 4) 키워드
    console.log(`[SQL] SELECT job_experience, mbti, ... FROM corp_keywords WHERE corp_id = ${corpId}`);
    const keywordsQuery = `
      SELECT job_experience, mbti, appeal_status, self_intro, self_intro2, self_intro3, height, body, face, smoke, drunk, religion, specialty
      FROM corp_keywords
      WHERE corp_id = ?`;
    const [keywordRows] = await pool.query(keywordsQuery, [corpId]);
    console.log("[SQL RESULT] corp_keywords =>", keywordRows);
    const keywords = keywordRows.length > 0 ? keywordRows[0] : null;

    // 5) 이미지 테이블 - 모든 이미지 가져오기 (main 우선 정렬)
    console.log(`[SQL] SELECT s3_key, compressed_s3_key, type FROM uploaded_images_corp WHERE corp_id=${corpId}`);
    const imageQuery = `
      SELECT s3_key, compressed_s3_key, type
      FROM uploaded_images_corp
      WHERE corp_id = ?
      ORDER BY
        CASE WHEN type = 'main' THEN 0 ELSE 1 END,
        upload_date DESC
    `;
    const [imageRows] = await pool.query(imageQuery, [corpId]);
    console.log("[SQL RESULT] uploaded_images_corp =>", imageRows.length, "개");

    let corpImageUrl = null;
    const corpFiles = []; // 모든 이미지 배열

    for (const row of imageRows) {
      const { compressed_s3_key, s3_key, type } = row;
      let imageUrl = null;

      // 압축본 우선
      if (compressed_s3_key && compressed_s3_key.trim() !== "") {
        imageUrl = getPresignedUrl_corp(compressed_s3_key);
      } else if (s3_key && s3_key.trim() !== "") {
        imageUrl = getPresignedUrl_corp(s3_key);
      }

      if (imageUrl) {
        // 메인 이미지는 corp_image로 설정
        if (type === 'main' && !corpImageUrl) {
          corpImageUrl = imageUrl;
        }
        // 모든 이미지를 corp_files 배열에 추가
        corpFiles.push({
          file_type: 'image',
          file_url: imageUrl,
          type: type
        });
      }
    }

    // 메인 이미지가 없으면 첫 번째 이미지를 사용
    if (!corpImageUrl && corpFiles.length > 0) {
      corpImageUrl = corpFiles[0].file_url;
    }

    console.log(`[DEBUG] 총 이미지 개수: ${corpFiles.length}, 메인 이미지: ${corpImageUrl ? '있음' : '없음'}`);

    // 종합 데이터
    const corpData = {
      users: {
        ...companyInfo,  // ✅ company 테이블 정보 포함

        ...basicInfo,
        corp_image: corpImageUrl,  // presigned URL (메인 이미지)
      },
      corp_intro: intro,
      job_preferences: recruitment,
      user_keywords: keywords,
      corp_files: corpFiles,  // ✅ 모든 이미지 배열 추가
    };

    console.log(`[SUCCESS] corpId=${corpId} 데이터 반환 =>`, corpData);

    return res.json({ success: true, data: corpData });
  } catch (err) {
    console.error("❌ [ERROR] SQL:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류 (기업 조회 실패)",
    });
  }
});

module.exports = router;
