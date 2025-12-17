/**
 * ============================================
 * 니어 탭 최적화 API
 * ============================================
 *
 * 기존 문제:
 * - 전체 데이터 조회 후 클라이언트에서 주소→좌표 변환
 * - 수백 번의 Geocoding API 호출로 인한 극심한 지연
 *
 * 해결 방안:
 * 1. 서버에서 좌표 기반 검색 수행
 * 2. Geocoding 결과 캐싱 (메모리/Redis)
 * 3. 이미 변환된 좌표만 반환
 * 4. 거리 계산을 서버에서 수행
 */

const express = require('express');
const router = express.Router();
const axios = require('axios');

// 기존 데이터베이스 풀 재사용
const db = require('./db');

// Geocoding 캐시 (메모리)
const geocodeCache = new Map();
const CACHE_EXPIRY = 7 * 24 * 60 * 60 * 1000; // 7일

/**
 * 주소 → 좌표 변환 (캐싱 적용)
 * 기존 /map/geocode 엔드포인트 사용
 */
async function addressToLatLng(address) {
  if (!address) return null;

  // 캐시 확인
  const cached = geocodeCache.get(address);
  if (cached && Date.now() - cached.timestamp < CACHE_EXPIRY) {
    return { lat: cached.lat, lng: cached.lng };
  }

  try {
    const response = await axios.get(`http://localhost:3000/map/geocode`, {
      params: { q: address },
      timeout: 5000 // 5초 타임아웃
    });

    const addresses = response.data?.addresses;
    if (!addresses || addresses.length === 0) return null;

    const lat = parseFloat(addresses[0].y);
    const lng = parseFloat(addresses[0].x);

    // 캐시 저장
    geocodeCache.set(address, { lat, lng, timestamp: Date.now() });

    return { lat, lng };
  } catch (error) {
    console.error(`[Geocoding 실패] ${address}:`, error.message);
    return null;
  }
}

/**
 * 두 좌표 간 거리 계산 (Haversine formula, 미터 단위)
 */
function calculateDistance(lat1, lon1, lat2, lon2) {
  const R = 6371e3; // 지구 반지름 (미터)
  const φ1 = lat1 * Math.PI / 180;
  const φ2 = lat2 * Math.PI / 180;
  const Δφ = (lat2 - lat1) * Math.PI / 180;
  const Δλ = (lon2 - lon1) * Math.PI / 180;

  const a = Math.sin(Δφ / 2) * Math.sin(Δφ / 2) +
    Math.cos(φ1) * Math.cos(φ2) *
    Math.sin(Δλ / 2) * Math.sin(Δλ / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

  return R * c; // 미터
}

/**
 * 개인정보 보호를 위한 좌표 랜덤화
 * 실제 위치에서 ±1km 이내의 랜덤한 위치 반환
 */
function randomizeCoordinates(lat, lng) {
  // 1도 ≈ 111km이므로 1km ≈ 0.009도
  const maxOffset = 0.009;

  // -maxOffset ~ +maxOffset 사이의 랜덤 값
  const latOffset = (Math.random() * 2 - 1) * maxOffset;
  const lngOffset = (Math.random() * 2 - 1) * maxOffset;

  return {
    lat: lat + latOffset,
    lng: lng + lngOffset
  };
}

/**
 * GET /nearby-corps
 *
 * 기업 주변 검색 (유저용)
 * Query params:
 *   - lat: 사용자 위도
 *   - lng: 사용자 경도
 *   - radius: 검색 반경 (km, 기본값 10)
 *   - limit: 최대 결과 수 (기본값 5)
 */
router.get('/nearby-corps', async (req, res) => {
  const startTime = Date.now();
  const { lat, lng, radius = 10, limit = 5 } = req.query;

  if (!lat || !lng) {
    return res.status(400).json({
      success: false,
      error: '위도(lat)와 경도(lng)는 필수입니다.'
    });
  }

  const userLat = parseFloat(lat);
  const userLng = parseFloat(lng);
  const searchRadiusKm = parseFloat(radius);
  const maxResults = parseInt(limit);

  try {
    console.log(`[니어 탭 - 기업] 검색 시작: lat=${userLat}, lng=${userLng}, radius=${searchRadiusKm}km`);

    // 1. 전체 기업 조회 (프로필 숨김 제외)
    // ✅ 프로필 완료 조건: corp_target.jobs + corp_keywords.appeal_status 필수
    //    (8_select_target_additional_data_etc 직전 단계인 7_select_target_personality까지 완료)
    const [corps] = await db.query(`
      SELECT
        ct.corp_id AS corpId,
        cm.business_name AS corpName,
        cm.address AS address,
        ci.category AS category,
        ct.jobs AS corpJobs,
        ct.locations AS corpLocations,
        ct.work_types AS corpWorkTypes,
        ct.pay AS workPay,
        ct.career AS careerNoPref,
        ct.age AS workerAge,
        ct.gender AS genderNoPref,
        ct.nationality AS nationalityNoPref
      FROM corp_target ct
      INNER JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      LEFT JOIN company cm ON cm.id = ct.corp_id
      LEFT JOIN corp_information ci ON ci.corp_id = ct.corp_id
      WHERE COALESCE(cm.profile_hidden, 0) = 0
        AND (ct.jobs IS NOT NULL AND ct.jobs != '' AND ct.jobs != '[]')
        AND (ck.appeal_status IS NOT NULL AND ck.appeal_status != '' AND ck.appeal_status != '[]')
    `);

    console.log(`[니어 탭 - 기업] 전체 기업 수: ${corps.length}`);

    // 2. 병렬 Geocoding + 거리 계산
    const corpsWithDistance = await Promise.all(
      corps.map(async (corp) => {
        const coords = await addressToLatLng(corp.address);
        if (!coords) return null;

        const distance = calculateDistance(userLat, userLng, coords.lat, coords.lng);

        // 반경 내에 있는지 확인
        if (distance > searchRadiusKm * 1000) return null;

        // 이미지 presigned URL 가져오기
        const [imgRows] = await db.query(`
          SELECT compressed_s3_key, s3_key
          FROM uploaded_images_corp
          WHERE corp_id = ?
          ORDER BY upload_date ASC
          LIMIT 3
        `, [corp.corpId]);

        const { getPresignedUrl_corp } = require('./getPresignedUrl_corp');
        const corp_images = imgRows.map(img => getPresignedUrl_corp(img.compressed_s3_key || img.s3_key));

        // ✅ 첫 번째 이미지 (corpImage1)
        const corpImage1 = corp_images.length > 0 ? corp_images[0] : null;

        return {
          corpId: corp.corpId,
          corpName: corp.corpName,
          address: corp.address,
          category: corp.category,
          corp_images,
          corpImage1,
          corpLocations: corp.corpLocations,
          corpJobs: corp.corpJobs,
          corpWorkTypes: corp.corpWorkTypes,
          workPay: corp.workPay,
          careerNoPref: corp.careerNoPref,
          workerAge: corp.workerAge,
          genderNoPref: corp.genderNoPref,
          nationalityNoPref: corp.nationalityNoPref,
          lat: coords.lat,
          lng: coords.lng,
          distance: Math.round(distance) // 미터
        };
      })
    );

    // 3. null 제거 + 거리순 정렬
    const validCorps = corpsWithDistance.filter(c => c !== null);
    validCorps.sort((a, b) => a.distance - b.distance);

    console.log(`[니어 탭 - 기업] 반경 ${searchRadiusKm}km 내 기업: ${validCorps.length}개`);

    // 4. 랜덤 선택 (거리가 가까운 상위 20개 중 랜덤)
    const candidates = validCorps.slice(0, Math.min(20, validCorps.length));
    const shuffled = candidates.sort(() => Math.random() - 0.5);
    const result = shuffled.slice(0, maxResults);

    const elapsed = Date.now() - startTime;
    console.log(`[니어 탭 - 기업] 완료: ${result.length}개 반환, 소요시간 ${elapsed}ms`);

    res.json({
      success: true,
      data: result,
      meta: {
        total: validCorps.length,
        returned: result.length,
        radius_km: searchRadiusKm,
        elapsed_ms: elapsed
      }
    });

  } catch (error) {
    console.error('[니어 탭 - 기업] 오류:', error);
    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

/**
 * GET /nearby-users
 *
 * 유저 주변 검색 (기업용)
 * Query params:
 *   - lat: 기업 위도
 *   - lng: 기업 경도
 *   - radius: 검색 반경 (km, 기본값 10)
 *   - limit: 최대 결과 수 (기본값 5)
 */
router.get('/nearby-users', async (req, res) => {
  const startTime = Date.now();
  const { lat, lng, radius = 10, limit = 5, corpId } = req.query;

  if (!lat || !lng) {
    return res.status(400).json({
      success: false,
      error: '위도(lat)와 경도(lng)는 필수입니다.'
    });
  }

  const corpLat = parseFloat(lat);
  const corpLng = parseFloat(lng);
  const searchRadiusKm = parseFloat(radius);
  const maxResults = parseInt(limit);

  try {
    console.log(`[니어 탭 - 유저] 검색 시작: lat=${corpLat}, lng=${corpLng}, radius=${searchRadiusKm}km`);

    // 1. 전체 유저 조회 (프로필 숨김 제외)
    // ✅ 프로필 완료 조건: job_preferences.jobs + user_keywords.self_intro 필수
    //    (7_select_additional_data_etc 직전 단계인 6_input_self_introduce까지 완료)
    const [users] = await db.query(`
      SELECT
        u.id AS userId,
        u.name,
        u.address,
        u.birthdate,
        u.gender,
        p.jobs AS userJobs,
        p.locations AS userLocations,
        p.work_types AS userWorkTypes,
        p.pay AS userPay,
        p.period AS userPeriod,
        p.date AS userDate,
        k.job_experience
      FROM users u
      INNER JOIN job_preferences p ON u.id = p.user_id
      INNER JOIN user_keywords k ON u.id = k.user_id
      WHERE COALESCE(u.profile_hidden, 0) = 0
        AND (p.jobs IS NOT NULL AND p.jobs != '' AND p.jobs != '[]')
        AND (k.self_intro IS NOT NULL AND k.self_intro != '')
    `);

    console.log(`[니어 탭 - 유저] 전체 유저 수: ${users.length}`);

    // 2. 병렬 Geocoding + 거리 계산
    const usersWithDistance = await Promise.all(
      users.map(async (user) => {
        const coords = await addressToLatLng(user.address);
        if (!coords) return null;

        const distance = calculateDistance(corpLat, corpLng, coords.lat, coords.lng);

        // 반경 내에 있는지 확인
        if (distance > searchRadiusKm * 1000) return null;

        // 이미지 presigned URL 가져오기
        const [imgRows] = await db.query(`
          SELECT compressed_s3_key, s3_key
          FROM uploaded_images
          WHERE user_id = ?
          ORDER BY upload_date ASC
          LIMIT 3
        `, [user.userId]);

        const { getPresignedUrl } = require('./getPresignedUrl');
        const images = imgRows.map(img => getPresignedUrl(img.compressed_s3_key || img.s3_key));

        // ✅ 첫 번째 이미지 (userImage1)
        const userImage1 = images.length > 0 ? images[0] : null;

        // ✅ 유저가 해당 기업에 지원했는지 확인 (favorites 테이블)
        // user_id, corp_id가 문자열로 저장되어 있어 CAST 처리
        let hasApplied = false;
        if (corpId) {
          const [appliedRows] = await db.query(
            'SELECT 1 FROM favorites WHERE CAST(user_id AS UNSIGNED) = ? AND CAST(corp_id AS UNSIGNED) = ? LIMIT 1',
            [user.userId, corpId]
          );
          hasApplied = appliedRows.length > 0;
        }

        // 개인정보 보호를 위해 좌표 랜덤화 (실제 위치에서 ±1km 이내)
        const randomizedCoords = randomizeCoordinates(coords.lat, coords.lng);

        return {
          userId: user.userId,
          name: user.name,
          address: user.address,
          birthdate: user.birthdate,
          gender: user.gender,
          images,
          userImage1,
          userLocations: user.userLocations,
          userJobs: user.userJobs,
          userWorkTypes: user.userWorkTypes,
          userPay: user.userPay,
          userPeriod: user.userPeriod,
          userDate: user.userDate,
          job_experience: user.job_experience,
          lat: randomizedCoords.lat,  // 랜덤화된 좌표
          lng: randomizedCoords.lng,  // 랜덤화된 좌표
          distance: Math.round(distance), // 미터
          hasApplied  // ✅ 유저가 기업에 지원했는지 여부
        };
      })
    );

    // 3. null 제거 + 거리순 정렬
    const validUsers = usersWithDistance.filter(u => u !== null);
    validUsers.sort((a, b) => a.distance - b.distance);

    console.log(`[니어 탭 - 유저] 반경 ${searchRadiusKm}km 내 유저: ${validUsers.length}명`);

    // 4. 랜덤 선택 (거리가 가까운 상위 20명 중 랜덤)
    const candidates = validUsers.slice(0, Math.min(20, validUsers.length));
    const shuffled = candidates.sort(() => Math.random() - 0.5);
    const result = shuffled.slice(0, maxResults);

    const elapsed = Date.now() - startTime;
    console.log(`[니어 탭 - 유저] 완료: ${result.length}명 반환, 소요시간 ${elapsed}ms`);

    res.json({
      success: true,
      data: result,
      meta: {
        total: validUsers.length,
        returned: result.length,
        radius_km: searchRadiusKm,
        elapsed_ms: elapsed
      }
    });

  } catch (error) {
    console.error('[니어 탭 - 유저] 오류:', error);
    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

/**
 * GET /nearby-cache-stats
 *
 * Geocoding 캐시 통계 조회 (관리용)
 */
router.get('/nearby-cache-stats', (req, res) => {
  res.json({
    success: true,
    cache: {
      size: geocodeCache.size,
      entries: Array.from(geocodeCache.entries()).map(([address, data]) => ({
        address,
        lat: data.lat,
        lng: data.lng,
        age_hours: Math.round((Date.now() - data.timestamp) / (1000 * 60 * 60))
      }))
    }
  });
});

/**
 * POST /nearby-clear-cache
 *
 * Geocoding 캐시 초기화 (관리용)
 */
router.post('/nearby-clear-cache', (req, res) => {
  const oldSize = geocodeCache.size;
  geocodeCache.clear();
  res.json({
    success: true,
    message: `캐시 ${oldSize}개 항목이 삭제되었습니다.`
  });
});

/**
 * GET /nearby-job-posts
 *
 * 주변 직잡 게시글 검색
 * Query params:
 *   - lat: 사용자 위도
 *   - lng: 사용자 경도
 *   - radius: 검색 반경 (km, 기본값 10)
 *   - limit: 최대 결과 수 (기본값 10)
 *   - type: 게시글 타입 (선택, '도와드림' 또는 '함께해요')
 */
router.get('/nearby-job-posts', async (req, res) => {
  const startTime = Date.now();
  const { lat, lng, radius = 10, limit = 10, type } = req.query;

  if (!lat || !lng) {
    return res.status(400).json({
      success: false,
      error: '위도(lat)와 경도(lng)는 필수입니다.'
    });
  }

  const userLat = parseFloat(lat);
  const userLng = parseFloat(lng);
  const searchRadiusKm = parseFloat(radius);
  const maxResults = parseInt(limit);

  try {
    console.log(`[니어 탭 - 직잡] 검색 시작: lat=${userLat}, lng=${userLng}, radius=${searchRadiusKm}km`);

    // 1. 좌표가 있는 열린 게시글만 조회
    let query = `
      SELECT
        jp.id,
        jp.author_type,
        jp.author_corp_id,
        jp.author_user_id,
        jp.type,
        jp.title,
        jp.content,
        jp.location_text,
        jp.latitude,
        jp.longitude,
        jp.pay_amount,
        jp.pay_unit,
        jp.work_date_from,
        jp.work_date_to,
        jp.slots,
        jp.views,
        jp.created_at,
        jp.image_url,
        jp.post_mode
      FROM job_post jp
      WHERE jp.status = 'open'
        AND jp.latitude IS NOT NULL
        AND jp.longitude IS NOT NULL
    `;

    const params = [];

    // 타입 필터
    if (type) {
      query += ' AND jp.post_mode = ?';
      params.push(type);
    }

    query += ' ORDER BY jp.created_at DESC';

    const [posts] = await db.query(query, params);

    console.log(`[니어 탭 - 직잡] 전체 게시글 수: ${posts.length}`);

    // 2. 거리 계산 및 필터링
    const postsWithDistance = posts.map(post => {
      const distance = calculateDistance(
        userLat, userLng,
        parseFloat(post.latitude), parseFloat(post.longitude)
      );

      // 반경 내에 있는지 확인
      if (distance > searchRadiusKm * 1000) return null;

      return {
        id: post.id,
        authorType: post.author_type,
        authorCorpId: post.author_corp_id,
        authorUserId: post.author_user_id,
        type: post.type,
        title: post.title,
        content: post.content,
        locationText: post.location_text,
        lat: parseFloat(post.latitude),
        lng: parseFloat(post.longitude),
        payAmount: post.pay_amount,
        payUnit: post.pay_unit,
        workDateFrom: post.work_date_from,
        workDateTo: post.work_date_to,
        slots: post.slots,
        views: post.views,
        createdAt: post.created_at,
        imageUrl: post.image_url,
        postMode: post.post_mode,
        distance: Math.round(distance) // 미터
      };
    }).filter(p => p !== null);

    // 3. 거리순 정렬
    postsWithDistance.sort((a, b) => a.distance - b.distance);

    console.log(`[니어 탭 - 직잡] 반경 ${searchRadiusKm}km 내 게시글: ${postsWithDistance.length}개`);

    // 4. 결과 제한
    const result = postsWithDistance.slice(0, maxResults);

    // 5. 작성자 정보 조회
    const enrichedResult = await Promise.all(
      result.map(async (post) => {
        let authorName = '';
        let authorImage = null;

        if (post.authorType === 'corp' && post.authorCorpId) {
          const [corpRows] = await db.query(
            `SELECT business_name FROM company WHERE id = ?`,
            [post.authorCorpId]
          );
          if (corpRows.length > 0) {
            authorName = corpRows[0].business_name;
          }

          // 기업 이미지
          const [imgRows] = await db.query(
            `SELECT compressed_s3_key, s3_key FROM uploaded_images_corp WHERE corp_id = ? ORDER BY upload_date DESC LIMIT 1`,
            [post.authorCorpId]
          );
          if (imgRows.length > 0) {
            const { getPresignedUrl_corp } = require('./getPresignedUrl_corp');
            authorImage = getPresignedUrl_corp(imgRows[0].compressed_s3_key || imgRows[0].s3_key);
          }
        } else if (post.authorType === 'user' && post.authorUserId) {
          const [userRows] = await db.query(
            `SELECT name FROM users WHERE id = ?`,
            [post.authorUserId]
          );
          if (userRows.length > 0) {
            // 이름 마스킹 (예: 홍** )
            const name = userRows[0].name;
            authorName = name.length > 0 ? name[0] + '**' : name;
          }

          // 유저 이미지
          const [imgRows] = await db.query(
            `SELECT compressed_s3_key, s3_key FROM uploaded_images WHERE user_id = ? ORDER BY upload_date DESC LIMIT 1`,
            [post.authorUserId]
          );
          if (imgRows.length > 0) {
            const { getPresignedUrl } = require('./getPresignedUrl');
            authorImage = getPresignedUrl(imgRows[0].compressed_s3_key || imgRows[0].s3_key);
          }
        }

        return {
          ...post,
          authorName,
          authorImage
        };
      })
    );

    const elapsed = Date.now() - startTime;
    console.log(`[니어 탭 - 직잡] 완료: ${enrichedResult.length}개 반환, 소요시간 ${elapsed}ms`);

    res.json({
      success: true,
      data: enrichedResult,
      meta: {
        total: postsWithDistance.length,
        returned: enrichedResult.length,
        radius_km: searchRadiusKm,
        elapsed_ms: elapsed
      }
    });

  } catch (error) {
    console.error('[니어 탭 - 직잡] 오류:', error);
    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

module.exports = router;
