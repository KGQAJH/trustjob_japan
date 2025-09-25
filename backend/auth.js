 // const { randomUUID } = require("crypto"); // 필요시 사용
 const dayjs = require("dayjs");
 const admin = require("./config/firebase");
 const redis = require("./config/redis");
 const { sendSms } = require("./config/sens");

const router = express.Router();

// OTP 요청
router.post("/otp/request", async (req, res) => {
  try {
    const { phone } = req.body;
    if (!phone) return res.status(400).json({ ok: false, error: "phone is required" });

    const otp = Math.floor(100000 + Math.random() * 900000).toString();

    // Redis에 저장 (TTL 5분)
    await redis.setex(`otp:${phone}`, 300, otp);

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

    const saved = await redis.get(`otp:${phone}`);
    if (!saved) return res.status(400).json({ ok: false, error: "만료되었거나 잘못된 요청" });

    if (saved !== code) {
      return res.status(400).json({ ok: false, error: "인증번호 불일치" });
    }

    // ✅ Firebase Custom Token 발급
    const uid = `user_${phone}`;
    const token = await admin.auth().createCustomToken(uid, { phone });

    // 사용 후 OTP 삭제
    await redis.del(`otp:${phone}`);

    res.json({ ok: true, token });
  } catch (err) {
    console.error("OTP 검증 실패:", err.message);
    res.status(500).json({ ok: false, error: "OTP 검증 실패" });
  }
});

module.exports = router;
