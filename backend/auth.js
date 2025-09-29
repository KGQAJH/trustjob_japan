const express = require("express");
// const { randomUUID } = require("crypto"); // 필요시 사용
const dayjs = require("dayjs");
const redis = require("./config/redis");
const { sendSms } = require("./config/sens");

const router = express.Router();

// OTP 요청
router.post("/otp/request", async (req, res) => {
  try {
    const { phone } = req.body;
    if (!phone) return res.status(400).json({ ok: false, error: "phone is required" });

    const otp = Math.floor(100000 + Math.random() * 900000).toString();

    // Redis 연결 상태 확인
    const isRedisConnected = await redis.isConnected();
    if (!isRedisConnected) {
      console.warn("⚠️ Redis가 연결되지 않았습니다. 메모리 저장으로 대체합니다.");
      // 메모리에 임시 저장 (프로덕션에서는 권장하지 않음)
      global.otpCache = global.otpCache || {};
      global.otpCache[phone] = {
        code: otp,
        expires: Date.now() + 300000 // 5분
      };
    } else {
      // Redis에 저장 (TTL 5분)
      await redis.setex(`otp:${phone}`, 300, otp);
    }

    // SMS 발송
    await sendSms(phone, `[TrustJob] 인증번호: ${otp}`);

    res.json({ ok: true });
  } catch (err) {
    console.error("OTP 요청 실패:", err.response?.data || err.message);
    res.status(500).json({ ok: false, error: "SMS 발송 실패" });
  }
});

// OTP 검증
router.post("/otp/verify", async (req, res) => {
  try {
    const { phone, code } = req.body;
    if (!phone || !code) return res.status(400).json({ ok: false, error: "phone/code required" });

    let saved = null;

    // Redis 연결 상태 확인
    const isRedisConnected = await redis.isConnected();
    if (!isRedisConnected) {
      console.warn("⚠️ Redis가 연결되지 않았습니다. 메모리 캐시에서 확인합니다.");
      // 메모리 캐시에서 확인
      const cachedOtp = global.otpCache?.[phone];
      if (cachedOtp && cachedOtp.expires > Date.now()) {
        saved = cachedOtp.code;
      }
    } else {
      // Redis에서 확인
      saved = await redis.get(`otp:${phone}`);
    }

    if (!saved) return res.status(400).json({ ok: false, error: "만료되었거나 잘못된 요청" });

    if (saved !== code) {
      return res.status(400).json({ ok: false, error: "인증번호 불일치" });
    }

    // 사용 후 OTP 삭제
    if (isRedisConnected) {
      await redis.del(`otp:${phone}`);
    } else {
      delete global.otpCache?.[phone];
    }

    // ✅ 네이버 SMS 인증 성공
    res.json({ ok: true, message: "SMS 인증 성공" });
  } catch (err) {
    console.error("OTP 검증 실패:", err.message);
    res.status(500).json({ ok: false, error: "OTP 검증 실패" });
  }
});

module.exports = router;
