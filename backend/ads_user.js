const express = require("express");
const router = express.Router();
const pool = require("./db");
const { getPresignedUrl } = require("./getPresignedUrl"); // presigned-URL 함수

// // ad_type = 'A' | 'B' | 'C' | 'D' | 'E' | 'F' | 'SEARCH_A' ~ 'SEARCH_F'
router.post('/activate', async (req, res) => {
  const { user_id, ad_type } = req.body;

    /* ── ① 입력 값 검증 ───────────────────────── */
    if (!user_id) {
      return res.status(400).json({ success:false, message:'user_id_required' });
    }
    const validTypes = ['A','B','C','D','E','F','SEARCH_A','SEARCH_B','SEARCH_C','SEARCH_D','SEARCH_E','SEARCH_F'];
    if (!validTypes.includes(ad_type)) {
      return res.status(400).json({ success:false, message:'invalid_ad_type' });
    }

    /* ✅ 묶음별 광고 그룹 정의 */
    const adGroups = {
      'MAIN': ['A', 'B', 'C', 'D', 'E', 'F'],   // 메인 광고 묶음 (탑 쇼케이스 + 쇼케이스 + 라이트 쇼케이스)
      'SEARCH': ['SEARCH_A', 'SEARCH_B', 'SEARCH_C', 'SEARCH_D', 'SEARCH_E', 'SEARCH_F'],  // 검색 광고 묶음
    };

    /* 현재 ad_type이 속한 그룹 찾기 */
    let currentGroup = null;
    let groupTypes = [];
    for (const [groupName, types] of Object.entries(adGroups)) {
      if (types.includes(ad_type)) {
        currentGroup = groupName;
        groupTypes = types;
        break;
      }
    }

  const conn = await pool.getConnection();
  await conn.beginTransaction();

    /* ① 모든 만료 광고 삭제 */
  await conn.query('DELETE FROM user_active_ads WHERE expires_at <= NOW()');

  try {
    /* ② 유저가 같은 직군의 광고를 이미 보유? */
    const [[existing]] = await conn.query(
      `SELECT ad_type FROM user_active_ads
        WHERE user_id = ?
          AND ad_type IN (?)
          AND expires_at > NOW() LIMIT 1`,
      [user_id, groupTypes]
    );

    if (existing) {
      if (existing.ad_type !== ad_type) {
        /* 같은 직군의 다른 광고를 보유 중 → 차단 */
        await conn.rollback();
        return res.status(409).json({
          success: false,
          message: 'same_group_ad_exists'
        });
      }
      /* 같은 광고 → 기간 연장 (24시간) */
      await conn.query(
        `UPDATE user_active_ads
            SET activated_at = NOW(3),
                expires_at   = DATE_ADD(NOW(), INTERVAL 24 HOUR)
          WHERE user_id = ? AND ad_type = ?`,
        [user_id, ad_type]
      );
    } else {
      /* 새 광고 삽입 (다른 유저 선점 시 1062, 24시간 유지) */
      await conn.query(
        `INSERT INTO user_active_ads (user_id, ad_type, activated_at, expires_at)
         VALUES (?, ?, NOW(3), DATE_ADD(NOW(), INTERVAL 24 HOUR))`,
        [user_id, ad_type]
      );
    }

    /*    다른 기업이 선점 → 여기까지 오지 못하고 1062 Duplicate Error */
    await conn.commit();                // ❷ 커밋
    return res.json({ success: true });
   } catch (err) {

    await conn.rollback();              // ❸ 실패 시 롤백

    /* ad_type 중복(다른 유저 선점) → 409 Conflict */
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
      // ✅ expires_at > NOW() 조건만 사용 (NULL은 만료로 처리)
      const where =
        'ua.expires_at > NOW()' +
        (ad_type ? ' AND ua.ad_type = ?' : '');
      const params = ad_type ? [ad_type] : [];
      
            /* ─────────────────────────── 1) 메인 SELECT (alluser.js 와 유사) */
            const [rows] = await pool.query(`
              SELECT
                ua.user_id                       AS userId,
                u.name                           AS userName,
                u.address,
                u.birthdate,
                u.gender,
                u.nationality,
      
                k.appeal_status,
                k.job_experience,
                k.mbti,
      
                p.jobs,
                p.work_types,
                p.locations,
                p.period,
                p.date,
                p.pay,
                ua.activated_at                  AS activated_at
              FROM  user_active_ads  ua
              JOIN  users            u ON u.id = ua.user_id
              LEFT JOIN user_keywords  k ON k.user_id = u.id
              LEFT JOIN job_preferences p ON p.user_id = u.id
              WHERE ${where}
              ORDER BY CASE ua.ad_type
                WHEN 'A' THEN 0
                WHEN 'B' THEN 1
                WHEN 'C' THEN 2
                WHEN 'D' THEN 3
                WHEN 'E' THEN 4
                WHEN 'F' THEN 5
                WHEN 'SEARCH_A' THEN 6
                WHEN 'SEARCH_B' THEN 7
                WHEN 'SEARCH_C' THEN 8
                WHEN 'SEARCH_D' THEN 9
                WHEN 'SEARCH_E' THEN 10
                WHEN 'SEARCH_F' THEN 11
                ELSE 12
               END,
               ua.activated_at DESC
            `, params);
      
            /* ─────────────────────────── 2) 후처리 (alluser.js 복사) */
            function parse(raw) {
              if (!raw) return [];
              if (Array.isArray(raw)) return raw;
              try {
                if (Buffer.isBuffer(raw)) return JSON.parse(raw.toString());
                if (typeof raw === "string")  return JSON.parse(raw);
              } catch (_) {}
              return [raw.toString()];
            }
      
            for (const user of rows) {
              const id = user.userId;
      
              user.jobs       = parse(user.jobs);
              user.work_types = parse(user.work_types);
              user.locations  = parse(user.locations);
      
              /* 학력 · 경력 */
              const [edu] = await pool.query(
                `SELECT level, state, school_name, duration
                   FROM user_education WHERE user_id = ?`, [id]);
              user.user_education = edu; // 클라이언트에서 user_education 키를 사용하므로 변경
      
              const [career] = await pool.query(
                `SELECT company, task, duration
                   FROM user_career WHERE user_id = ?`, [id]);
              user.user_career = career; // 클라이언트에서 user_career 키를 사용하므로 변경
              user.career    = career; // 하위 호환성 유지
              user.hasCareer = career.length ? "있음" : "없음";
      
              /* 이미지 3장 presigned (main 우선, 나머지는 업로드 순서대로) */
              const [imgs] = await pool.query(
                `SELECT s3_key, compressed_s3_key
                   FROM uploaded_images
                  WHERE user_id = ?
               ORDER BY 
                 CASE WHEN type = 'main' THEN 0 ELSE 1 END,
                 upload_date ASC
               LIMIT 3`, [id]);
              user.images = imgs.map(img =>
                getPresignedUrl(img.compressed_s3_key || img.s3_key));
              user.userImage1 = user.images[0] ?? null;
      
              /* 나이대 계산 */
              if (user.birthdate) {
                const year = new Date(user.birthdate).getFullYear();
                const age  = new Date().getFullYear() - year;
                user.ageRange =
                  age < 20 ? "10대 이하" :
                  age < 30 ? "20대"     :
                  age < 40 ? "30대"     :
                  age < 50 ? "40대"     : "50대 이상";
              } else user.ageRange = "-";
      
              /* 지역코드 */
              const addr = user.address || "";
              const m = addr.match(/(서울|경기|인천|부산|대구|대전|광주|울산|세종|강원|충북|충남|전북|전남|경북|경남|제주)/);
              user.region = m ? m[0] : "기타";
            }
  
      res.json({ success: true, data: rows });
    } catch (err) {
      console.error("[ERROR] 활성 광고 조회 실패:", err);
      res.status(500).json({ success: false, message: "서버 오류" });
    }
  });

// ✅ 특정 광고의 잠금 정보 조회 (다른 유저가 점유 중인지 + 만료 시간)
router.get('/lock_info', async (req, res) => {
  const { ad_type, user_id: myUserId } = req.query;

  if (!ad_type) {
    return res.status(400).json({ success: false, message: 'ad_type 필요' });
  }

  try {
    // 해당 광고 타입의 활성 광고 조회
    const [rows] = await pool.query(
      `SELECT user_id, expires_at
         FROM user_active_ads
        WHERE ad_type = ?
          AND expires_at > NOW()
        LIMIT 1`,
      [ad_type]
    );

    if (rows.length > 0) {
      // 본인 광고인 경우 locked: false (타입 변환하여 비교)
      const isMyAd = myUserId && String(rows[0].user_id) === String(myUserId);
      return res.json({
        success: true,
        locked: !isMyAd,
        user_id: rows[0].user_id,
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
  const { user_id, group } = req.query;

  if (!user_id) {
    return res.status(400).json({ success: false, message: 'user_id 필요' });
  }

  try {
    // 그룹별 ad_type 목록
    let adTypes = [];
    if (group === 'MAIN') {
      adTypes = ['A', 'B', 'C', 'D', 'E', 'F'];
    } else if (group === 'SEARCH') {
      adTypes = ['SEARCH_A', 'SEARCH_B', 'SEARCH_C', 'SEARCH_D', 'SEARCH_E', 'SEARCH_F'];
    } else {
      return res.json({ success: true, expires_at: null, ad_type: null });
    }

    // 해당 그룹의 활성 광고 조회
    const [rows] = await pool.query(
      `SELECT ad_type, expires_at
         FROM user_active_ads
        WHERE user_id = ?
          AND ad_type IN (?)
          AND expires_at > NOW()
        ORDER BY expires_at DESC
        LIMIT 1`,
      [user_id, adTypes]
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

  // ✅ 유저 전체 이미지 (상세 화면 전용)
router.get('/ads/user_images', async (req, res) => {
    try {
      const userId = Number.parseInt(req.query.user_id, 10);
      if (!Number.isFinite(userId)) {
        return res.status(400).json({ success:false, message:'user_id 필요' });
      }
  
      // 업로드 순서 기준(최초→최신). 최신부터 보려면 DESC로 바꾸세요.
      const [rows] = await pool.query(
        `SELECT s3_key, compressed_s3_key
           FROM uploaded_images
          WHERE user_id = ?
          ORDER BY upload_date ASC, id ASC`,
        [userId]
      );
  
      const images = rows.map(r => getPresignedUrl(r.compressed_s3_key || r.s3_key));
      return res.json({ success: true, images });
    } catch (e) {
      console.error('[ads_user] /ads/user_images 실패', e);
      return res.status(500).json({ success:false });
    }
  });

module.exports = router;
