// /home/ubuntu/trustjob_server/routes/ai.js
const express = require("express");
const rateLimit = require("express-rate-limit");

const router = express.Router();

// 바디 크기 제한 + 레이트 리밋(분당 60건 예시)
router.use(express.json({ limit: "20kb" }));
router.use(rateLimit({ windowMs: 60 * 1000, max: 60 }));

router.post("/summarize", async (req, res) => {
  try {
    const {
      userExp = "",
      userMbti = "",
      userAppeal = "",
      userIntro = "",
      userIntro2 = "",
      userIntro3 = "",
    } = req.body || {};

    const apiKey = process.env.OPENAI_API_KEY;
    if (!apiKey) {
      return res.status(500).json({ error: "Server misconfigured: OPENAI_API_KEY missing" });
    }

    const userPrompt = `
유저 정보:
- 직무 경험: ${userExp}
- MBTI: ${userMbti}
- 어필: ${userAppeal}
- 자기소개: ${userIntro}
- 자기소개2: ${userIntro2}
- 자기소개3: ${userIntro3}

이 유저에 대해 기업 입장에서 요약 평가해 주세요 (200자 이내)
`.trim();

    // Node 18+ 이면 global fetch 사용 가능
    const resp = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "gpt-4o-mini",
        messages: [
          { role: "system", content: "You are an HR expert summarizing applicants." },
          { role: "user", content: userPrompt },
        ],
        max_tokens: 300,
        temperature: 0.3,
      }),
    });

    if (!resp.ok) {
      const text = await resp.text();
      return res.status(resp.status).json({ error: "openai_error", detail: text });
    }

    const data = await resp.json();
    const summary = data?.choices?.[0]?.message?.content?.toString() || "";
    return res.json({ summary, model: "gpt-4o-mini" });
  } catch (e) {
    console.error("[/ai/summarize] error:", e);
    res.status(500).json({ error: "server_error" });
  }
});

module.exports = router;
