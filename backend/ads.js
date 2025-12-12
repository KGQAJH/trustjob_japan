const express = require("express");
const router = express.Router();
const pool = require("./db");
const { getPresignedUrl_corp } = require("./getPresignedUrl_corp"); // presigned-URL 함수

// ✅ 광고 그룹 정의 (메인과 서치는 별도 그룹으로 각각 1개씩 가능)
const MAIN_AD_TYPES = ['A', 'B', 'C', 'D', 'E', 'F'];
const SEARCH_AD_TYPES = ['SEARCH_A', 'SEARCH_B', 'SEARCH_C'];

// 광고 타입이 속한 그룹 반환
function getAdGroup(adType) {
  if (MAIN_AD_TYPES.includes(adType)) return 'MAIN';
  if (SEARCH_AD_TYPES.includes(adType)) return 'SEARCH';
  return null;
}

// 그룹에 해당하는 광고 타입 목록 반환
function getAdTypesInGroup(adType) {
  if (MAIN_AD_TYPES.includes(adType)) return MAIN_AD_TYPES;
  if (SEARCH_AD_TYPES.includes(adType)) return SEARCH_AD_TYPES;
  return [];
}

// ad_type = 'A' | 'B' | 'C' | 'SEARCH_A' | 'SEARCH_B' | 'SEARCH_C'
router.post('/activate', async (req, res) => {
  const { corp_id, ad_type } = req.body;

  /* corp_id 누락 → 400 바로 반환 */
  if (!corp_id) {
    return res.status(400).json({
      success: false,
      message: 'corp_id_required'
    });
  }
  const validTypes = ['A','B','C','D','E','F','SEARCH_A','SEARCH_B','SEARCH_C'];
  if (!validTypes.includes(ad_type)) {
    return res.status(400).json({ success:false, message:'invalid_ad_type' });
  }

  const conn = await pool.getConnection();
  await conn.beginTransaction();

  /* ── ① 모든 만료 광고 정리(모든 ad_type) ─────────────────── */
  await conn.query(
    'DELETE FROM corp_active_ads WHERE expires_at <= NOW()'
  );

  try {
    // ✅ 같은 그룹 내에서만 중복 체크 (메인/서치 별도)
    const groupTypes = getAdTypesInGroup(ad_type);

    /* ② 현재 기업이 같은 그룹 내에서 보유한 광고 확인 */
    const [[existing]] = await conn.query(
      `SELECT ad_type FROM corp_active_ads
        WHERE corp_id = ? AND ad_type IN (?) AND expires_at > NOW() LIMIT 1`,
      [corp_id, groupTypes]
    );

    if (existing) {
      /* 같은 타입이면 기간 연장, 같은 그룹 내 다른 타입이면 거부 */
      if (existing.ad_type !== ad_type) {
        await conn.rollback();
        return res.status(409).json({
          success: false,
          message: 'active_ad_exists',      // 같은 그룹 내 다른 광고 보유
          existing_type: existing.ad_type
        });
      }
      /* === 같은 ad_type → 기간 연장 (7일) === */
      await conn.query(`
        UPDATE corp_active_ads
           SET activated_at = NOW(3),
               expires_at   = DATE_ADD(NOW(), INTERVAL 7 DAY)
         WHERE corp_id = ? AND ad_type = ?`,
        [corp_id, ad_type]
      );
    } else {
      /* ③ 새 광고 등록 (ad_type UNIQUE → 다른 기업 선점 시 1062, 7일 유지) */
      await conn.query(`
        INSERT INTO corp_active_ads (corp_id, ad_type, activated_at, expires_at)
        VALUES (?, ?, NOW(3), DATE_ADD(NOW(), INTERVAL 7 DAY))`,
        [corp_id, ad_type]
      );
    }
    /* 같은 기업이 이미 갖고 있던 광고면? → 성공으로 간주 */
    /* 다른 기업이 선점 → 여기까지 오지 못하고 1062 Duplicate Error */

    await conn.commit();
    return res.json({ success: true });
  } catch (err) {

    await conn.rollback();

    /* ad_type 중복(다른 기업 선점) → 409 Conflict */
    if (err.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({
        success: false,
        message: 'ad_type_taken',
      });
    }
    console.error('[activate] DB error:', err);
    return res.status(500).json({ success: false });
  } finally {
    conn.release();
  }
});

// GET /ads/active    (유저-앱에서 호출)
router.get("/active", async (req, res) => {
    const { ad_type } = req.query;           // ?ad_type=A | B
    try {
      const where =
        '(ca.expires_at IS NULL OR ca.expires_at > NOW())' +
        (ad_type ? ' AND ca.ad_type = ?' : '');
      const params = ad_type ? [ad_type] : [];
      
            const [rows] = await pool.query(`
        SELECT
          ca.activated_at                 AS activated_at,
          ct.corp_id                        AS corpId,
          cm.business_name                  AS corpName,
          cm.address                        AS corpAdrees,
          ci.category                       AS category,
          ci.employee                       AS employee,
          ci.employee                       AS corpemployee,
          ct.career                         AS careerNoPref,
          ct.gender                         AS genderNoPref,
          ct.nationality                    AS nationalityNoPref,
          ct.jobs                           AS corpJobs,
          ct.locations                      AS corpLocations,
          ct.work_types                     AS corpWorkTypes,
          ct.work_holidays                  AS workHolidays,
          ct.work_benefits                  AS workBenefits,
          ct.date                           AS workDate,
          ct.pay                            AS workPay,
          ct.pay                            AS salary,
          ct.pay                            AS corpSalary,
          ct.period                         AS workPeriod,
          ct.age                            AS workAge,
          ck.appeal_status                  AS corpAppeal,
          ck.job_experience                 AS corpExp,
          ck.mbti                           AS corpMbti,
          cr.corp_introduce                 AS corpIntro,
          cr.corp_different                 AS corpDifferent
        FROM  corp_active_ads   ca
        JOIN  corp_target       ct ON ct.corp_id = ca.corp_id
        LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
        LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id
        LEFT JOIN corp_intro    cr ON cr.corp_id = ct.corp_id
        LEFT JOIN company       cm ON cm.id       = ct.corp_id
        WHERE ${where}
        ORDER BY CASE ca.ad_type
           WHEN 'A' THEN 0
           WHEN 'B' THEN 1
           WHEN 'C' THEN 2
           WHEN 'SEARCH_A' THEN 3
           WHEN 'SEARCH_B' THEN 4
           WHEN 'SEARCH_C' THEN 5
           ELSE 6
         END,
         ca.activated_at DESC            -- 같은 타입 내 최근순
      `, params);

      // ★ 디버그: 급여 데이터 확인
      if (rows.length > 0) {
        console.log('📊 광고 데이터 샘플:', {
          corpName: rows[0].corpName,
          category: rows[0].category,
          workPay: rows[0].workPay,
          salary: rows[0].salary,
          corpSalary: rows[0].corpSalary
        });
      }

      // presigned-URL 3장 생성 (main 우선, 나머지는 업로드 순서대로)
      const imgSQL = `
        SELECT compressed_s3_key
        FROM uploaded_images_corp
        WHERE corp_id = ?
        ORDER BY 
          CASE WHEN type = 'main' THEN 0 ELSE 1 END,
          upload_date ASC
        LIMIT 3
      `;
      for (const row of rows) {
        const [imgRows] = await pool.query(imgSQL, [row.corpId]);
        row.corp_images = imgRows.map(img =>
          getPresignedUrl_corp(img.compressed_s3_key)
        );
      }
  
      res.json({ success: true, data: rows });
    } catch (err) {
      console.error("[ERROR] 활성 광고 조회 실패:", err);
      res.status(500).json({ success: false, message: "서버 오류" });
    }
  });

  // GET /ads/company_images?corp_id=123
router.get('/company_images', async (req, res) => {
  try {
    const corpId = parseInt(req.query.corp_id, 10);
    if (!corpId) {
      return res.status(400).json({ success: false, message: 'corp_id_required' });
    }

    // main 이미지 조회
    const [mainRows] = await pool.query(
      `SELECT compressed_s3_key
         FROM uploaded_images_corp
        WHERE corp_id = ? AND type = 'main'
        ORDER BY upload_date ASC
        LIMIT 1`,
      [corpId]
    );

    // sub 이미지 조회
    const [subRows] = await pool.query(
      `SELECT compressed_s3_key
         FROM uploaded_images_corp
        WHERE corp_id = ? AND type = 'sub'
        ORDER BY upload_date ASC`,
      [corpId]
    );

    // 배열 구성: [main, sub1, sub2, ...]
    const images = [];
    if (mainRows.length > 0 && mainRows[0].compressed_s3_key) {
      images.push(getPresignedUrl_corp(mainRows[0].compressed_s3_key));
    }
    subRows.forEach(row => {
      if (row.compressed_s3_key) {
        images.push(getPresignedUrl_corp(row.compressed_s3_key));
      }
    });

    console.log(`📸 [광고 이미지 API] corp_id=${corpId}, main=${mainRows.length}개, sub=${subRows.length}개, 총=${images.length}개`);

    return res.json({ success: true, images });
  } catch (err) {
    console.error('[company_images] error:', err);
    return res.status(500).json({ success: false, message: 'server_error' });
  }
});

// ✅ 특정 광고의 잠금 정보 조회 (다른 기업이 점유 중인지 + 만료 시간)
router.get('/lock_info', async (req, res) => {
  const { ad_type, corp_id: myCorpId } = req.query;

  if (!ad_type) {
    return res.status(400).json({ success: false, message: 'ad_type 필요' });
  }

  try {
    // 해당 광고 타입의 활성 광고 조회
    const [rows] = await pool.query(
      `SELECT corp_id, expires_at
         FROM corp_active_ads
        WHERE ad_type = ?
          AND expires_at > NOW()
        LIMIT 1`,
      [ad_type]
    );

    if (rows.length > 0) {
      // 본인 광고인 경우 locked: false (타입 변환하여 비교)
      const isMyAd = myCorpId && String(rows[0].corp_id) === String(myCorpId);
      return res.json({
        success: true,
        locked: !isMyAd,
        corp_id: rows[0].corp_id,
        expires_at: rows[0].expires_at
      });
    }

    return res.json({ success: true, locked: false, expires_at: null });
  } catch (e) {
    console.error('[lock_info] 조회 실패:', e);
    return res.status(500).json({ success: false });
  }
});

// ✅ 내 활성 광고 만료 시간 조회 (카운트다운용)
router.get('/my_active', async (req, res) => {
  const { corp_id, group } = req.query;

  if (!corp_id) {
    return res.status(400).json({ success: false, message: 'corp_id 필요' });
  }

  try {
    // 그룹별 ad_type 목록
    let adTypes = [];
    if (group === 'MAIN') {
      adTypes = ['A', 'B', 'C', 'D', 'E', 'F'];
    } else if (group === 'SEARCH') {
      adTypes = ['SEARCH_A', 'SEARCH_B', 'SEARCH_C'];
    } else {
      return res.json({ success: true, expires_at: null, ad_type: null });
    }

    // 해당 그룹의 활성 광고 조회
    const [rows] = await pool.query(
      `SELECT ad_type, expires_at
         FROM corp_active_ads
        WHERE corp_id = ?
          AND ad_type IN (?)
          AND expires_at > NOW()
        ORDER BY expires_at DESC
        LIMIT 1`,
      [corp_id, adTypes]
    );

    if (rows.length > 0) {
      return res.json({
        success: true,
        ad_type: rows[0].ad_type,
        expires_at: rows[0].expires_at
      });
    }

    return res.json({ success: true, expires_at: null, ad_type: null });
  } catch (e) {
    console.error('[my_active] 조회 실패:', e);
    return res.status(500).json({ success: false });
  }
});

module.exports = router;
