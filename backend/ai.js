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
    region = "",          // 예: "서울특별시 강남구"
    age = "",             // 예: 29
    hasGrad = false,
    hasCert = false,
    hasPort = false,
    hasCareer = false,
    specialty = "",   

    corpIntro = "",   
    corpDifferent = "",   


  } = req.body || {};

    const apiKey = process.env.OPENAI_API_KEY;
    if (!apiKey) {
      return res.status(500).json({ error: "Server misconfigured: OPENAI_API_KEY missing" });
    }

    const userPrompt = `
기업 정보: ${corpIntro},
기업 차별점: ${corpDifferent},
유저 정보:
- 직무 경험: ${userExp}
- MBTI: ${userMbti}
- 어필: ${userAppeal}
- 자기소개: ${userIntro}
- 자기소개2: ${userIntro2}
- 자기소개3: ${userIntro3}
- 지역: ${region}
- 나이: ${age}
- 학력 보유(hasGrad): ${hasGrad}
- 자격증 보유(hasCert): ${hasCert}
- 포트폴리오 보유(hasPort): ${hasPort}
- 커리어 보유(hasCareer): ${hasCareer}
- 특기: ${specialty}

이 유저에 대해 기업 입장에서 요약 평가해 주고 추천 여부를 알려주세요. (200자 이내)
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

router.post("/summarize_corp", async (req, res) => {
    try {
      const {
        corpIntro = "",
        corpDifferent = "",
        userIntro = "",
        corpLocation   = "",   // 위치
        corpExp        = "",   // job_experience
        corpMbti       = "",   // MBTI
        corpSelfIntro  = "",   // 자기소개 1
        corpSelfIntro2 = "",
        corpSelfIntro3 = "",
        corpSpecialty  = "",
        careerNoPref   = "",   // 경력 요구(신입/경력/무관)
        corpJobs       = "",   // 직무(리스트/문자열)
        employee       = "", 
        sales          = "", 
        workerAge      = "", 
      } = req.body || {};
  
      const apiKey = process.env.OPENAI_API_KEY;
      if (!apiKey) {
        return res.status(500).json({ error: "Server misconfigured: OPENAI_API_KEY missing" });
      }
  
      const userPrompt = `
  구직자 정보: ${userIntro}
  기업 정보:
   소개: ${corpIntro}
   차별점: ${corpDifferent}
   위치: ${corpLocation}
   직무 경험 요구: ${corpExp}
   선호 MBTI: ${corpMbti}
   자기소개1: ${corpSelfIntro}
   자기소개2: ${corpSelfIntro2}
   자기소개3: ${corpSelfIntro3}
   특기: ${corpSpecialty}
   경력 요건: ${careerNoPref}
   채용 직무(jobs): ${corpJobs}
   직원수: ${employee}
   연매출: ${sales}
   구인나이: ${workerAge}
  
  이 기업에 대해 유저 입장에서 요약 평가해 주고 추천 여부를 알려주세요 (200자 이내)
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
