const express = require("express");
// const { randomUUID } = require("crypto"); // 필요시 사용
const dayjs = require("dayjs");
const redis = require("./config/redis");
const { sendSms } = require("./config/sens");

const router = express.Router();

// OTP 요청
router.post("/otp/request", async (req, res) => {
  try {
    console.log('🔐 [OTP] 요청 시작');
    const { phone } = req.body;
    console.log('🔐 [OTP] 요청 데이터:', { phone });

    if (!phone) {
      console.error('❌ [OTP] 전화번호 누락');
      return res.status(400).json({ ok: false, error: "phone is required" });
    }

    const otp = Math.floor(100000 + Math.random() * 900000).toString();
    console.log('🔐 [OTP] 생성된 OTP:', otp);

    // Redis 연결 상태 확인
    console.log('🔐 [OTP] Redis 연결 확인 중...');
    const isRedisConnected = await redis.isConnected();
    console.log('🔐 [OTP] Redis 연결 상태:', isRedisConnected);

    if (!isRedisConnected) {
      console.warn("⚠️ [OTP] Redis가 연결되지 않았습니다. 메모리 저장으로 대체합니다.");
      // 메모리에 임시 저장 (프로덕션에서는 권장하지 않음)
      global.otpCache = global.otpCache || {};
      global.otpCache[phone] = {
        code: otp,
        expires: Date.now() + 300000 // 5분
      };
      console.log('💾 [OTP] 메모리 캐시에 저장 완료:', { phone, otp });
    } else {
      // Redis에 저장 (TTL 5분)
      console.log('💾 [OTP] Redis에 저장 시도...');
      await redis.setex(`otp:${phone}`, 300, otp);
      console.log('✅ [OTP] Redis 저장 완료:', { phone, otp, ttl: 300 });
    }

    // SMS 발송
    console.log('📱 [OTP] SMS 발송 시작...');
    await sendSms(phone, `[사잇]] 인증번호: ${otp}`);
    console.log('✅ [OTP] SMS 발송 완료');

    res.json({ ok: true });
  } catch (err) {
    console.error("❌ [OTP] 요청 실패:");
    console.error("❌ [OTP] Error:", err);
    console.error("❌ [OTP] Error Message:", err.message);
    console.error("❌ [OTP] Error Stack:", err.stack);
    if (err.response) {
      console.error("❌ [OTP] Response Status:", err.response.status);
      console.error("❌ [OTP] Response Data:", JSON.stringify(err.response.data, null, 2));
    }
    res.status(500).json({ ok: false, error: "SMS 발송 실패", detail: err.message });
  }
});

// OTP 검증
router.post("/otp/verify", async (req, res) => {
  try {
    console.log('🔐 [VERIFY] 검증 시작');
    const { phone, code } = req.body;
    console.log('🔐 [VERIFY] 요청 데이터:', { phone, code });

    if (!phone || !code) {
      console.error('❌ [VERIFY] 필수 파라미터 누락');
      return res.status(400).json({ ok: false, error: "phone/code required" });
    }

    let saved = null;

    // Redis 연결 상태 확인
    console.log('🔐 [VERIFY] Redis 연결 확인 중...');
    const isRedisConnected = await redis.isConnected();
    console.log('🔐 [VERIFY] Redis 연결 상태:', isRedisConnected);

    if (!isRedisConnected) {
      console.warn("⚠️ [VERIFY] Redis가 연결되지 않았습니다. 메모리 캐시에서 확인합니다.");
      // 메모리 캐시에서 확인
      const cachedOtp = global.otpCache?.[phone];
      console.log('💾 [VERIFY] 메모리 캐시 데이터:', cachedOtp);
      if (cachedOtp && cachedOtp.expires > Date.now()) {
        saved = cachedOtp.code;
        console.log('✅ [VERIFY] 메모리 캐시에서 OTP 찾음:', saved);
      } else {
        console.log('❌ [VERIFY] 메모리 캐시에 OTP 없음 또는 만료됨');
      }
    } else {
      // Redis에서 확인
      console.log('💾 [VERIFY] Redis에서 조회 시도...');
      saved = await redis.get(`otp:${phone}`);
      console.log('💾 [VERIFY] Redis 조회 결과:', saved);
    }

    if (!saved) {
      console.error('❌ [VERIFY] 저장된 OTP가 없음');
      return res.status(400).json({ ok: false, error: "만료되었거나 잘못된 요청" });
    }

    // 타입 통일 및 공백 제거 (string으로 변환)
    const savedStr = String(saved).trim();
    const codeStr = String(code).trim();

    console.log('🔐 [VERIFY] OTP 비교:', {
      saved: savedStr,
      input: codeStr,
      savedType: typeof savedStr,
      codeType: typeof codeStr,
      match: savedStr === codeStr
    });

    if (savedStr !== codeStr) {
      console.error('❌ [VERIFY] OTP 불일치');
      return res.status(400).json({ ok: false, error: "인증번호 불일치" });
    }

    // 사용 후 OTP 삭제
    if (isRedisConnected) {
      console.log('💾 [VERIFY] Redis에서 OTP 삭제...');
      await redis.del(`otp:${phone}`);
    } else {
      console.log('💾 [VERIFY] 메모리 캐시에서 OTP 삭제...');
      delete global.otpCache?.[phone];
    }

    console.log('✅ [VERIFY] SMS 인증 성공');
    // ✅ 네이버 SMS 인증 성공
    res.json({ ok: true, message: "SMS 인증 성공" });
  } catch (err) {
    console.error("❌ [VERIFY] 검증 실패:", err);
    console.error("❌ [VERIFY] Error Message:", err.message);
    console.error("❌ [VERIFY] Error Stack:", err.stack);
    res.status(500).json({ ok: false, error: "OTP 검증 실패" });
  }
});

// SNS 로그인 유저인지 확인
router.get("/check-sns-login/:userId", async (req, res) => {
  try {
    const { userId } = req.params;
    console.log('🔍 [SNS CHECK] userId:', userId);

    if (!userId) {
      return res.status(400).json({ ok: false, error: "userId is required" });
    }

    const db = require("./db");
    const [rows] = await db.execute(
      `SELECT google_uid, apple_uid, kakao_uid, naver_uid FROM users WHERE id = ?`,
      [userId]
    );

    if (rows.length === 0) {
      return res.status(404).json({ ok: false, error: "User not found" });
    }

    const user = rows[0];
    const isSnsLogin = !!(
      user.google_uid ||
      user.apple_uid ||
      user.kakao_uid ||
      user.naver_uid
    );

    let snsType = null;
    if (user.kakao_uid) snsType = 'kakao';
    else if (user.naver_uid) snsType = 'naver';
    else if (user.google_uid) snsType = 'google';
    else if (user.apple_uid) snsType = 'apple';

    console.log('✅ [SNS CHECK] isSnsLogin:', isSnsLogin, 'snsType:', snsType);

    res.json({ ok: true, isSnsLogin, snsType });
  } catch (err) {
    console.error("❌ [SNS CHECK] Error:", err);
    res.status(500).json({ ok: false, error: "Server error" });
  }
});

module.exports = router;
