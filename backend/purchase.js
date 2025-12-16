const express = require("express");
const router = express.Router();
const pool = require("./db");
const AWS = require("aws-sdk");
const https = require("https");

// ───────────────────────── 공용 헬퍼 ─────────────────────────
// usage_type 정규화: 공백/언더바 제거, 문자열화
const norm = (s) => (s ?? '').toString().trim().replace(/\s|_/g, '');
// 기간형 기능 매핑(기업/유저 공통 컨벤션)
const TIME_LIMITED = {
  // 정규화된 키 → feature_type
  '검색열기': 'SEARCH_UNLOCK',
  '채팅열기': 'CHAT_UNLOCK',
};

// ───────────────────────── Apple 영수증 검증 ─────────────────────────
/**
 * Apple 영수증 검증 함수
 * 1. 먼저 프로덕션 환경에서 검증 시도
 * 2. 샌드박스 영수증(21007 에러)인 경우 샌드박스 환경에서 재검증
 */
async function verifyAppleReceipt(receiptData) {
  // 프로덕션 URL
  const PRODUCTION_URL = 'https://buy.itunes.apple.com/verifyReceipt';
  // 샌드박스 URL
  const SANDBOX_URL = 'https://sandbox.itunes.apple.com/verifyReceipt';

  // 먼저 프로덕션에서 검증 시도
  const productionResult = await sendVerificationRequest(PRODUCTION_URL, receiptData);

  // 프로덕션 검증 성공
  if (productionResult.status === 0) {
    return { success: true, data: productionResult, environment: 'production' };
  }

  // 21007 = 샌드박스 영수증이 프로덕션에서 사용됨
  if (productionResult.status === 21007) {
    const sandboxResult = await sendVerificationRequest(SANDBOX_URL, receiptData);

    if (sandboxResult.status === 0) {
      return { success: true, data: sandboxResult, environment: 'sandbox' };
    }

    // 샌드박스 검증 실패 시 상세 정보 로그
    console.error('[Apple IAP] 샌드박스 검증 실패:', sandboxResult.status);
    return { success: false, error: '샌드박스 검증 실패', status: sandboxResult.status };
  }

  // 기타 에러
  console.error('[Apple IAP] 프로덕션 검증 실패:', productionResult.status);
  return { success: false, error: '영수증 검증 실패', status: productionResult.status };
}

/**
 * Apple 서버에 영수증 검증 요청 전송
 */
function sendVerificationRequest(url, receiptData) {
  return new Promise((resolve, reject) => {
    const requestBody = {
      'receipt-data': receiptData,
      'exclude-old-transactions': true
    };

    // 공유 비밀키 설정 (구독형 앱의 경우 필요)
    // 소모품(Consumable) IAP의 경우 shared secret이 필요 없음
    // if (process.env.APPLE_SHARED_SECRET) {
    //   requestBody.password = process.env.APPLE_SHARED_SECRET;
    // }

    const postData = JSON.stringify(requestBody);

    const options = {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(postData)
      }
    };

    const req = https.request(url, options, (res) => {
      let data = '';

      res.on('data', (chunk) => {
        data += chunk;
      });

      res.on('end', () => {
        try {
          const result = JSON.parse(data);
          resolve(result);
        } catch (e) {
          reject(new Error('영수증 검증 응답 파싱 실패'));
        }
      });
    });

    req.on('error', (error) => {
      reject(error);
    });

    req.write(postData);
    req.end();
  });
}


// 상품별 씨앗 수량 매핑
const productCoinMap = {
  'seed_1200': 150,
  'seed_2200': 300,
  'seed_4900': 700,
  'seed_9900': 1500,
  'seed_19900': 3500,
  'seed_49000': 8000,
};

// -----------------------------
// 유저 씨앗 구매
router.post('/user', async (req, res) => {
  const { user_id, product_id, order_id, receipt } = req.body;

  if (!user_id || !product_id || !order_id || !receipt) {
    console.log('❌ [IAP/USER] 필수 값 누락:', { user_id, product_id, order_id, receipt: receipt ? 'exists' : 'missing' });
    return res.status(400).json({ success:false, message:'필수 값 누락 (user_id, product_id, order_id, receipt 필요)' });
  }

  const coinAmount = productCoinMap[product_id] || 0;

  if (coinAmount === 0) {
    console.log('❌ [IAP/USER] 유효하지 않은 상품 ID:', product_id);
    return res.status(400).json({ success: false, message: '유효하지 않은 상품 ID' });
  }

  try {
    // 플랫폼 감지 (Google Play 주문 ID는 GPA.로 시작)
    const isGooglePlay = order_id.startsWith('GPA.');
    const isApple = !isGooglePlay;

    console.log(`[IAP/USER] 구매 시작: user_id=${user_id}, product=${product_id}, platform=${isGooglePlay ? 'GooglePlay' : 'Apple'}`);

    let transactionId = order_id;
    let environment = isGooglePlay ? 'google-play' : 'unknown';

    // 1. 플랫폼별 영수증 검증
    if (isApple) {
      // Apple 영수증 검증
      const verificationResult = await verifyAppleReceipt(receipt);

      if (!verificationResult.success) {
        console.error('❌ [IAP/USER] Apple 영수증 검증 실패:', verificationResult.error, 'status:', verificationResult.status);
        return res.status(400).json({
          success: false,
          message: '영수증 검증 실패',
          error: verificationResult.error,
          status: verificationResult.status
        });
      }

      console.log(`✅ [IAP/USER] Apple 영수증 검증 성공 (${verificationResult.environment})`);
      environment = verificationResult.environment;

      // transaction_id 추출
      transactionId = verificationResult.data.receipt?.in_app?.[0]?.transaction_id ||
                     verificationResult.data.latest_receipt_info?.[0]?.transaction_id ||
                     order_id;
    } else {
      // Google Play - 개발 단계에서는 검증 스킵
      // TODO: 프로덕션에서는 Google Play Developer API로 검증 필요
      console.log('⚠️  [IAP/USER] Google Play 영수증 - 검증 스킵 (개발 모드)');
      environment = 'google-play-dev';
      transactionId = order_id;
    }

    // 2. 중복 구매 확인 (transaction_id로 체크)
    const [existingPurchase] = await pool.query(
      `SELECT id FROM user_consumable_purchases WHERE order_id = ?`,
      [transactionId]
    );

    if (existingPurchase.length > 0) {
      console.log('⚠️  [IAP/USER] 이미 처리된 구매:', transactionId);
      return res.json({ success: true, message: '이미 처리된 구매입니다', environment });
    }

    // 3. 구매 내역 저장
    await pool.query(
      `INSERT INTO user_consumable_purchases
        (user_id, product_id, order_id, quantity, remaining, receipt)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [user_id, product_id, transactionId, coinAmount, coinAmount, receipt]
    );

    console.log(`✅ [IAP/USER] 구매 완료: user_id=${user_id}, ${coinAmount}씨앗 지급`);

    return res.json({
      success: true,
      coins_added: coinAmount,
      environment: environment
    });
  } catch (e) {
    console.error("❌ [IAP/USER] 구매 처리 실패:", e.message);
    console.error("❌ [IAP/USER] Stack:", e.stack);
    return res.status(500).json({ success: false, message: '구매 처리 중 오류 발생', error: e.message });
  }
});

// 유저 씨앗 사용
router.post('/user/use', async (req, res) => {
  // use_type도 지원 (Flutter에서 use_type으로 보낼 수 있음)
  const { user_id, product_id, use_quantity, usage_type, use_type, order_id, receipt } = req.body;
  const finalUsageType = usage_type || use_type;
  const coinAmount = productCoinMap[product_id] || 0;  // ★ 추가

  // product_id는 구매 시에만 필수, 카드섞기 등 단순 차감은 product_id 없이 가능
  if (!user_id || !use_quantity || !finalUsageType) {
    return res.status(400).json({ success:false, message:'필수 값 누락' });
  }

  try {
    if (finalUsageType === '구매') {
      if (!order_id || !receipt) {
        return res.status(400).json({ success: false, message: '구매 시 order_id, receipt 필요' });
      }

      // 플랫폼 감지
      const isGooglePlay = order_id.startsWith('GPA.');
      const isApple = !isGooglePlay;

      console.log(`📝 [/user/use] 영수증 검증 시작: user_id=${user_id}, product_id=${product_id}, platform=${isGooglePlay ? 'Google Play' : 'Apple'}`);

      let transactionId = order_id;

      // 1. 플랫폼별 영수증 검증
      if (isApple) {
        const verificationResult = await verifyAppleReceipt(receipt);

        if (!verificationResult.success) {
          console.error('❌ Apple 영수증 검증 실패:', verificationResult);
          return res.status(400).json({
            success: false,
            message: '영수증 검증 실패',
            error: verificationResult.error,
            status: verificationResult.status
          });
        }

        console.log(`✅ Apple 영수증 검증 성공 (환경: ${verificationResult.environment})`);

        // transaction_id 추출
        transactionId = verificationResult.data.receipt?.in_app?.[0]?.transaction_id ||
                       verificationResult.data.latest_receipt_info?.[0]?.transaction_id ||
                       order_id;
      } else {
        // Google Play - 개발 단계에서는 검증 스킵
        console.log('⚠️  [/user/use] Google Play 영수증 - 검증 스킵 (개발 모드)');
        transactionId = order_id;
      }

      // 2. 중복 구매 확인
      const [existingPurchase] = await pool.query(
        `SELECT id FROM user_consumable_purchases WHERE order_id = ?`,
        [transactionId]
      );

      if (existingPurchase.length > 0) {
        console.log('⚠️  이미 처리된 구매:', transactionId);
        // 이미 처리된 경우에도 성공 반환 (중복 구매 방지)
      } else {
        // 4. 씨앗 구매 기록
        await pool.query(
          `INSERT INTO user_consumable_purchases
            (user_id, product_id, order_id, quantity, remaining, receipt)
           VALUES (?, ?, ?, ?, ?, ?)`,
          [user_id, product_id, transactionId, coinAmount, coinAmount, receipt]
        );
        console.log(`✅ 구매 저장 완료: ${coinAmount} 씨앗 지급`);
      }
    } else {
      // 기존 씨앗에서 차감
        const [rows] = await pool.query(
            `SELECT * FROM user_consumable_purchases
             WHERE user_id = ? AND product_id LIKE 'seed_%' AND remaining > 0
             ORDER BY purchased_at ASC`,   // 🔵 모든 seed_xxx 행에서 오래된 순으로 차감
            [user_id]                      // 🔵 파라미터는 user_id만
          );

      let toUse = parseInt(use_quantity);

      for (const row of rows) {
        const deduct = Math.min(row.remaining, toUse);
        await pool.query(
          `UPDATE user_consumable_purchases
           SET remaining = remaining - ?
           WHERE id = ?`,
          [deduct, row.id]
        );
        toUse -= deduct;
        if (toUse <= 0) break;
      }

      if (toUse > 0) {
        return res.status(400).json({ success: false, message: '잔여 씨앗 부족' });
      }
      // ✅ 기간형 기능(유저) 활성/연장 (30일)
      const timeLimitedUser = {
        '검색 열기' : 'SEARCH_UNLOCK',
        '채팅 열기' : 'CHAT_UNLOCK',
      };
      if (timeLimitedUser[finalUsageType]) {
        const f = timeLimitedUser[finalUsageType];
        await pool.query(
          `INSERT INTO user_active_features (user_id, feature_type, activated_at, expires_at)
           VALUES (?, ?, NOW(), DATE_ADD(NOW(), INTERVAL 30 DAY))
           ON DUPLICATE KEY UPDATE
             expires_at = CASE
               WHEN expires_at > NOW() THEN DATE_ADD(expires_at, INTERVAL 30 DAY)
               ELSE DATE_ADD(NOW(), INTERVAL 30 DAY)
             END,
             activated_at = COALESCE(activated_at, NOW())`,
          [user_id, f]
        );
      }
    }

    // ✅ 씨앗 사용 또는 구매 후, 남은 씨앗 잔액 조회
    const [[balanceResult]] = await pool.query(
      `SELECT COALESCE(SUM(remaining), 0) AS total_balance
       FROM user_consumable_purchases
       WHERE user_id = ?`,
      [user_id]
    );

    const remaining_balance = balanceResult.total_balance;

    // ✅ 로그 저장 (product_id가 없으면 usage_type을 product_id로 사용)
    await pool.query(
      `INSERT INTO user_coin_use_logs
        (user_id, product_id, used_quantity, usage_type, remaining_balance)
       VALUES (?, ?, ?, ?, ?)`,
       [user_id, product_id || finalUsageType, use_quantity, finalUsageType, remaining_balance]
    );

    return res.json({ success: true, remaining_balance });
  } catch (e) {
    console.error("❌ 유저 씨앗 처리 실패:", e);
    return res.status(500).json({ success:false });
  }
});

// 기업 총 씨앗 조회
router.get('/user/total_balance', async (req, res) => {
  const { user_id } = req.query;

  if (!user_id) {
    return res.status(400).json({ success: false, message: '필수 값 누락' });
  }

  try {
    const [[row]] = await pool.query(
      `SELECT COALESCE(SUM(remaining), 0) AS total_balance
       FROM user_consumable_purchases
       WHERE user_id = CAST(? AS UNSIGNED)`,
      [user_id]
    );

    res.json({ success: true, balance: row.total_balance });
  } catch (err) {
    console.error('❌ 기업 총 씨앗 조회 실패', err);
    res.status(500).json({ success: false });
  }
});

// 특정 상품 구매 여부 확인
router.get('/user/check_purchase', async (req, res) => {
  const { user_id, usage_type } = req.query;

  if (!user_id || !usage_type) {
    return res.status(400).json({ success: false, message: '필수 값 누락' });
  }

  try {
            let purchased = false;
    
            /* ① 기간형 기능 매핑 */
            const timeLimited = {
              '검색 열기' : 'SEARCH_UNLOCK',
              '채팅 열기' : 'CHAT_UNLOCK'
            };
    
            /* ② 광고 타입 매핑 (usage_type → ad_type) */
            const adTypeMap = {
              'A광고': 'A', 'B광고': 'B', 'C광고': 'C', 'D광고': 'D', 'E광고': 'E', 'F광고': 'F',
              '서치A광고': 'SEARCH_A', '서치B광고': 'SEARCH_B', '서치C광고': 'SEARCH_C',
              '서치D광고': 'SEARCH_D', '서치E광고': 'SEARCH_E', '서치F광고': 'SEARCH_F'
            };
            const adType = adTypeMap[usage_type];

            /* ────── 광고 구매 확인 (해당 광고 타입 자체만 확인) ────── */
            if (adType) {
              /* 해당 광고 타입이 본인에 의해 활성화되어 있는지 확인 */
              const [active] = await pool.query(
                `SELECT 1 FROM user_active_ads
                  WHERE user_id = ? AND ad_type = ? AND expires_at > NOW() LIMIT 1`,
                [user_id, adType]
              );
              purchased = active.length > 0;

            } else if (timeLimited[usage_type]) {
          /* ① 유효 기간이 남은 레코드가 있으면 purchased = true */
          const [active] = await pool.query(
            `SELECT 1
               FROM user_active_features
              WHERE user_id    = ?
                AND feature_type = ?
                AND expires_at > NOW()
              LIMIT 1`,
            [user_id, timeLimited[usage_type]]
          );
          purchased = active.length > 0;
        } else {
          /* ② 일반 상품 → 씨앗 사용 로그 존재 여부로 판단 */
          const [rows] = await pool.query(
            `SELECT COUNT(*) AS cnt
               FROM user_coin_use_logs
              WHERE user_id = ?
                AND usage_type = ?`,
            [user_id, usage_type]
          );
          purchased = rows[0].cnt > 0;
        }
    
        return res.json({ success: true, purchased });
  } catch (e) {
    console.error("❌ 구매 이력 확인 실패:", e);
    return res.status(500).json({ success: false });
  }
});

// -----------------------------
// 기업 씨앗 구매
router.post('/corp', async (req, res) => {
  console.log('🎯 [IAP/CORP] 구매 요청 수신');
  console.log('📦 [IAP/CORP] Body:', JSON.stringify(req.body).substring(0, 300));

  const { corp_id, product_id, order_id, receipt } = req.body;

  if (!corp_id || !product_id || !order_id || !receipt) {
    console.log('❌ [IAP/CORP] 필수 값 누락:', { corp_id, product_id, order_id });
    return res.status(400).json({ success:false, message:'필수 값 누락 (corp_id, product_id, order_id, receipt 필요)' });
  }

  const coinAmount = productCoinMap[product_id] || 0;
  console.log('💰 [IAP/CORP] 상품ID:', product_id, '씨앗 수량:', coinAmount);

  if (coinAmount === 0) {
    console.log('❌ [IAP/CORP] 유효하지 않은 상품 ID:', product_id);
    return res.status(400).json({ success: false, message: '유효하지 않은 상품 ID' });
  }

  try {
    // 플랫폼 감지 (Google Play 주문 ID는 GPA.로 시작)
    const isGooglePlay = order_id.startsWith('GPA.');
    const isApple = !isGooglePlay;

    console.log(`📝 [IAP/CORP] 영수증 검증 시작: corp_id=${corp_id}, product_id=${product_id}, order_id=${order_id}, platform=${isGooglePlay ? 'Google Play' : 'Apple'}`);

    let transactionId = order_id;
    let environment = 'unknown';

    // 1. 플랫폼별 영수증 검증
    if (isApple) {
      // Apple 영수증 검증
      const verificationResult = await verifyAppleReceipt(receipt);

      if (!verificationResult.success) {
        console.error('❌ [IAP/CORP] Apple 영수증 검증 실패:', verificationResult);
        return res.status(400).json({
          success: false,
          message: '영수증 검증 실패',
          error: verificationResult.error,
          status: verificationResult.status
        });
      }

      console.log(`✅ [IAP/CORP] Apple 영수증 검증 성공 (환경: ${verificationResult.environment})`);
      environment = verificationResult.environment;

      // transaction_id 추출
      transactionId = verificationResult.data.receipt?.in_app?.[0]?.transaction_id ||
                     verificationResult.data.latest_receipt_info?.[0]?.transaction_id ||
                     order_id;
    } else {
      // Google Play - 개발 단계에서는 검증 스킵
      // TODO: 프로덕션에서는 Google Play Developer API로 검증 필요
      console.log('⚠️  [IAP/CORP] Google Play 영수증 - 검증 스킵 (개발 모드)');
      environment = 'google-play-dev';
      transactionId = order_id;
    }

    // 2. 중복 구매 확인 (transaction_id로 체크)
    const [existingPurchase] = await pool.query(
      `SELECT id FROM corp_consumable_purchases WHERE order_id = ?`,
      [transactionId]
    );

    if (existingPurchase.length > 0) {
      console.log('⚠️  [IAP/CORP] 이미 처리된 구매:', transactionId);
      return res.json({ success: true, message: '이미 처리된 구매입니다' });
    }

    // 3. 구매 내역 저장
    console.log('📝 [IAP/CORP] DB에 구매 기록 저장 중...');
    const result = await pool.query(
      `INSERT INTO corp_consumable_purchases
        (corp_id, product_id, order_id, quantity, remaining, receipt)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [corp_id, product_id, transactionId, coinAmount, coinAmount, receipt]
    );
    console.log(`✅ [IAP/CORP] 구매 저장 완료: ${coinAmount} 씨앗 지급`);

    return res.json({
      success: true,
      coins_added: coinAmount,
      environment: environment
    });
  } catch (e) {
    console.error("❌ [IAP/CORP] 기업 구매 저장 실패:", e.message);
    return res.status(500).json({ success: false, error: e.message });
  }
});

// 기업 씨앗 사용
router.post('/corp/use', async (req, res) => {
  // use_type도 지원 (Flutter에서 use_type으로 보낼 수 있음)
  const { corp_id, product_id, use_quantity, usage_type, use_type, order_id, receipt } = req.body;
  const finalUsageType = usage_type || use_type;

  // product_id는 구매 시에만 필수, 카드섞기 등 단순 차감은 product_id 없이 가능
  if (!corp_id || !finalUsageType) {
    return res.status(400).json({ success: false, message: '필수 값 누락' });
  }

    // 숫자 가드 (문자열/NaN 방지)
  const useQty = Number.parseInt(use_quantity, 10);
  if (finalUsageType !== '구매' && (!Number.isFinite(useQty) || useQty <= 0)) {
    return res.status(400).json({ success: false, message: 'use_quantity 유효하지 않음' });
  }

  // 정규화된 usage_type
  const ut = norm(finalUsageType); // ex) '검색 열기' → '검색열기'
  const featureType = TIME_LIMITED[ut] || null;

  console.log(`[CORP/USE] corp_id=${corp_id}, product_id=${product_id}, usage_type='${finalUsageType}'(norm='${ut}'), useQty=${useQty}, featureType=${featureType}`);


  try {
        // 트랜잭션 시작
    const conn = await pool.getConnection();
    try {
      await conn.beginTransaction();
    if (finalUsageType === '구매') {
      if (!order_id || !receipt) {
                  await conn.rollback();
          conn.release();
          return res.status(400).json({ success: false, message: '구매 시 order_id, receipt 필요' });
      }

      // 씨앗 구매 기록
      await conn.query(
        `INSERT INTO corp_consumable_purchases 
          (corp_id, product_id, order_id, quantity, remaining, receipt)
         VALUES (?, ?, ?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE 
           quantity = quantity + VALUES(quantity),
           remaining = remaining + VALUES(remaining),
           receipt = VALUES(receipt)`,
        [corp_id, product_id, order_id, useQty, useQty, receipt]
      );
    } else {
      // 기존 씨앗에서 차감 (corp_id를 숫자로 변환하여 비교)
      const [rows] = await conn.query(
           `SELECT * FROM corp_consumable_purchases
            WHERE corp_id = CAST(? AS UNSIGNED) AND product_id LIKE 'seed_%' AND remaining > 0
             ORDER BY purchased_at ASC`,
            [corp_id]                      // 🔵 파라미터는 corp_id만
          );

      let toUse = useQty;

      for (const row of rows) {
        const deduct = Math.min(row.remaining, toUse);
        await conn.query(
          `UPDATE corp_consumable_purchases
           SET remaining = remaining - ?
           WHERE id = ?`,
          [deduct, row.id]
        );
        toUse -= deduct;
        if (toUse <= 0) break;
      }

      if (toUse > 0) {
        await conn.rollback();
        conn.release();
        return res.status(400).json({ success: false, message: '잔여 씨앗 부족' });      }

      // ✅ 기간형 기능(기업) 활성/연장 (7일) — 정규화된 featureType 사용
      if (featureType) {
        const [r] = await conn.query(
          `INSERT INTO corp_active_features (corp_id, feature_type, activated_at, expires_at)
           VALUES (?, ?, NOW(), DATE_ADD(NOW(), INTERVAL 7 DAY))
           ON DUPLICATE KEY UPDATE
             expires_at = CASE
               WHEN expires_at > NOW() THEN DATE_ADD(expires_at, INTERVAL 7 DAY)
               ELSE DATE_ADD(NOW(), INTERVAL 7 DAY)
             END,
             activated_at = COALESCE(activated_at, NOW())`,
          [corp_id, featureType]
        );
        console.log(`[CORP/USE] upsert corp_active_features ok. corp_id=${corp_id}, feature=${featureType}`);
      }
    }

    // ✅ 씨앗 사용 또는 구매 후, 남은 씨앗 잔액 조회
    const [[balanceResult]] = await conn.query(
      `SELECT COALESCE(SUM(remaining), 0) AS total_balance
       FROM corp_consumable_purchases
       WHERE corp_id = CAST(? AS UNSIGNED)`,
      [corp_id]
    );

    const remaining_balance = balanceResult.total_balance;

    // ✅ 로그 저장 (사용 또는 구매 공통, product_id 없으면 usage_type 사용)
    await conn.query(
      `INSERT INTO corp_coin_use_logs
        (corp_id, product_id, used_quantity, usage_type, remaining_balance)
       VALUES (?, ?, ?, ?, ?)`,
      [corp_id, product_id || finalUsageType, useQty, finalUsageType, remaining_balance]
    );

      await conn.commit();
      conn.release();
      return res.json({ success: true, remaining_balance });
    } catch (txErr) {
      try { await conn.rollback(); } catch(_) {}
      conn.release();
      throw txErr;
    }
  } catch (e) {
    console.error("❌ 기업 씨앗 처리 실패:", e);
    return res.status(500).json({ success: false });
  }
});

// 기업 총 씨앗 조회
router.get('/corp/total_balance', async (req, res) => {
  const { corp_id } = req.query;

  if (!corp_id) {
    return res.status(400).json({ success: false, message: '필수 값 누락' });
  }

  try {
    const [[row]] = await pool.query(
      `SELECT COALESCE(SUM(remaining), 0) AS total_balance
       FROM corp_consumable_purchases
       WHERE corp_id = CAST(? AS UNSIGNED)`,
      [corp_id]
    );

    res.json({ success: true, balance: row.total_balance });
  } catch (err) {
    console.error('❌ 기업 총 씨앗 조회 실패', err);
    res.status(500).json({ success: false });
  }
});

// 특정 상품 구매 여부 확인
router.get('/corp/check_purchase', async (req, res) => {
  let { corp_id, usage_type } = req.query;
  const norm = s => (s||'').toString().trim().replace(/\s|_/g,'');
  const ut = norm(usage_type);
  const map = { '검색열기':'SEARCH_UNLOCK', '채팅열기':'CHAT_UNLOCK' };

  if (!corp_id || !usage_type) {
    return res.status(400).json({ success: false, message: '필수 값 누락' });
  }

  try {
        let purchased = false;

        // ① 광고 셋 (그룹별 분리)
        const mainAdSet = new Set(['A광고','B광고','C광고']);
        const searchAdSet = new Set(['서치A광고','서치B광고','서치C광고']);
        const MAIN_AD_TYPES = ['A', 'B', 'C', 'D', 'E', 'F'];
        const SEARCH_AD_TYPES = ['SEARCH_A', 'SEARCH_B', 'SEARCH_C'];

        // ② 기간형 기능(기업) — 정규화 키 사용
        const ut = norm(usage_type);
        const featureType = TIME_LIMITED[ut] || null;
        console.log(`[CORP/CHECK] corp_id=${corp_id}, usage_type='${usage_type}'(norm='${ut}'), featureType=${featureType}`);

        if (mainAdSet.has(usage_type)) {
          // 메인 광고 그룹: 같은 그룹 내 하나라도 살아 있으면 true
          const [active] = await pool.query(
            `SELECT 1 FROM corp_active_ads
              WHERE corp_id = ? AND ad_type IN (?) AND expires_at > NOW() LIMIT 1`,
            [corp_id, MAIN_AD_TYPES]
          );
          purchased = active.length > 0;
        } else if (searchAdSet.has(usage_type)) {
          // 서치 광고 그룹: 같은 그룹 내 하나라도 살아 있으면 true
          const [active] = await pool.query(
            `SELECT 1 FROM corp_active_ads
              WHERE corp_id = ? AND ad_type IN (?) AND expires_at > NOW() LIMIT 1`,
            [corp_id, SEARCH_AD_TYPES]
          );
          purchased = active.length > 0;
        } else if (featureType) {
          // 기간형 기능은 만료 테이블에서 확인
          const [active] = await pool.query(
            `SELECT 1 FROM corp_active_features
              WHERE corp_id = ?
                AND feature_type = ?
                AND expires_at > NOW()
              LIMIT 1`,
            [corp_id, featureType]
          );
          purchased = active.length > 0;
        } else {
          // 일반 상품은 로그 존재 여부
          const [rows] = await pool.query(
            `SELECT COUNT(*) AS cnt
               FROM corp_coin_use_logs
              WHERE corp_id = ?
                AND usage_type = ?`,
            [corp_id, usage_type]
          );
          purchased = rows[0].cnt > 0;
        }
    
        return res.json({ success: true, purchased });
  } catch (e) {
    console.error("❌ 구매 이력 확인 실패:", e);
    return res.status(500).json({ success: false });
  }
});

module.exports = router;
