// /home/ubuntu/trustjob_server/routes/ai.js
const express = require("express");
const rateLimit = require("express-rate-limit");

const router = express.Router();

// 바디 크기 제한 + 레이트 리밋(분당 60건 예시)
router.use(express.json({ limit: "20kb" }));
router.use(rateLimit({
  windowMs: 60 * 1000,
  max: 60,
  standardHeaders: true,
  legacyHeaders: false,
  // ✅ app.js에서 전역으로 trust proxy 설정되어 있으므로 여기서는 생략
  // trustProxy는 app.js의 app.set('trust proxy', true)를 상속받음
}));

router.post("/summarize", async (req, res) => {
  try {
    const {
      // === 유저 정보 ===
      userExp = "",
      userMbti = "",
      userAppeal = "",
      userIntro = "",
      userIntro2 = "",
      userIntro3 = "",
      userJobs = "",
      userWorkTypes = "",
      userPeriod = "",
      userDate = "",
      userPay = "",
      region = "",
      age = "",
      hasGrad = false,
      hasCert = false,
      hasPort = false,
      hasCareer = false,
      specialty = "",

      // === 기업 정보 (컨텍스트) ===
      corpName = "",
      corpIntro = "",
      corpDifferent = "",
      corpJobs = "",
      corpWorkTypes = "",
      corpLocations = "",
      corpSalary = "",

      // === 매칭 점수 ===
      matchScore = 0,
      matchScoreDetail = {},

      // === 요약 타입 ===
      summaryType = "corp_view_user",
    } = req.body || {};

    const apiKey = process.env.OPENAI_API_KEY;
    if (!apiKey) {
      return res.status(500).json({ error: "Server misconfigured: OPENAI_API_KEY missing" });
    }

    // 매칭 점수 상세 정보를 텍스트로 변환
    const scoreDetails = Object.entries(matchScoreDetail)
      .map(([key, value]) => `${key}: ${value}점`)
      .join(', ');

    const userPrompt = `
당신은 채용 전문가입니다. 아래 정보를 바탕으로 기업이 이 구직자를 채용해야 하는 이유를 분석해주세요.

### 📋 구직자 기본 정보
- 나이: ${age}세
- 거주 지역: ${region}
- 희망 직종: ${userJobs}
- 희망 근무 형태: ${userWorkTypes}
- 희망 급여: ${userPay}
- 근무 가능 기간: ${userPeriod}
- 근무 가능 날짜: ${userDate}

### 💼 구직자 역량 정보
- 직무 경험: ${userExp}
- MBTI: ${userMbti}
- 어필 포인트: ${userAppeal}
- 특기: ${specialty}
- 학력증명: ${hasGrad ? '있음' : '없음'}
- 자격증: ${hasCert ? '있음' : '없음'}
- 포트폴리오: ${hasPort ? '있음' : '없음'}
- 경력: ${hasCareer ? '있음' : '없음'}

### 🎤 구직자 자기소개 (중요)
${userIntro ? `1. 자기소개: ${userIntro}` : ''}
${userIntro2 ? `2. 경험/경력 소개: ${userIntro2}` : ''}
${userIntro3 ? `3. 가치관/성격/일하는 방식: ${userIntro3}` : ''}

### 🏢 기업 모집 정보
- 회사명: ${corpName}
- 모집 직종: ${corpJobs}
- 근무 형태: ${corpWorkTypes}
- 근무 지역: ${corpLocations}
- 급여: ${corpSalary}

### 📊 매칭 분석 결과
- 종합 점수: ${matchScore}점 (100점 만점)
- 세부 점수: ${scoreDetails}

---

## 분석 지침
- 자기소개 내용을 핵심적으로 분석하세요: 구직자가 작성한 자기소개, 경험/경력, 가치관 내용에서 이 사람의 강점과 약점을 파악하세요.
- 매칭 점수와 연결하세요: 세부 점수가 높은 항목은 왜 강점인지, 낮은 항목은 왜 약점인지 자기소개 내용과 연결하여 설명하세요.
- 기업 관점에서 평가하세요: 이 구직자가 우리 회사의 ${corpJobs} 직무에 적합한지, 자기소개에서 드러난 성향이 우리 회사와 맞는지 판단하세요.

## 출력 형식 (중요: 반드시 이모지 사용!)
아래 형식을 정확히 따라주세요 (총 250자 이내):
- 번호나 ** 기호를 절대 사용하지 마세요
- 반드시 이모지(✅, ⚠️, 💡)로 시작하세요
- 각 항목을 줄바꿈으로 구분하세요

✅ 강점: 자기소개에서 파악된 강점 2-3가지를 간결하게 설명

⚠️ 주의점: 주의할 점 1-2가지를 간결하게 설명

💡 추천: 최종 채용 추천 의견

예시:
✅ 강점: MBTI가 기업과 잘 맞고, 희망 연령대가 일치합니다. 근무 형태도 부합하여 적합성이 높습니다.
⚠️ 주의점: 직무 경험이 요구 수준에 미치지 못하며, 급여 기대치가 다소 높습니다.
💡 추천: MBTI와 연령대가 부합하므로 면접 진행을 권장합니다.
`.trim();

    const resp = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "gpt-4o-mini",
        messages: [
          {
            role: "system",
            content: "You are an expert HR consultant. IMPORTANT: Your response MUST start each line with emoji icons (✅, ⚠️, 💡). Never use numbering (1., 2., 3.) or markdown bold (**). Format: '✅ 강점: content', '⚠️ 주의점: content', '💡 추천: content'. Provide concise insights in Korean (max 250 chars)."
          },
          { role: "user", content: userPrompt },
        ],
        max_tokens: 500,
        temperature: 0.5,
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
        // === 기업 정보 ===
        corpIntro = "",
        corpDifferent = "",
        corpSelfIntro = "",
        corpSelfIntro2 = "",
        corpSelfIntro3 = "",
        corpLocation = "",
        corpExp = "",
        corpMbti = "",
        corpSpecialty = "",
        careerNoPref = "",
        corpJobs = "",
        corpWorkTypes = "",
        corpSalary = "",
        employee = "",
        sales = "",
        workerAge = "",

        // === 유저 정보 (컨텍스트) ===
        userIntro = "",
        userName = "",
        userJobs = "",
        userWorkTypes = "",
        userPay = "",
        userExp = "",

        // === 매칭 점수 ===
        matchScore = 0,
        matchScoreDetail = {},

        // === 요약 타입 ===
        summaryType = "user_view_corp",
      } = req.body || {};

      const apiKey = process.env.OPENAI_API_KEY;
      if (!apiKey) {
        return res.status(500).json({ error: "Server misconfigured: OPENAI_API_KEY missing" });
      }

      // 매칭 점수 상세 정보를 텍스트로 변환
      const scoreDetails = Object.entries(matchScoreDetail)
        .map(([key, value]) => `${key}: ${value}점`)
        .join(', ');

      const userPrompt = `
당신은 취업 컨설턴트입니다. 아래 정보를 바탕으로 구직자가 이 기업에 지원해야 하는 이유를 분석해주세요.

### 🏢 기업 기본 정보
- 회사 소개: ${corpIntro}
- 차별점: ${corpDifferent}
- 근무 지역: ${corpLocation}
- 직원 수: ${employee}
- 연 매출: ${sales}

### 💼 모집 조건
- 모집 직종: ${corpJobs}
- 근무 형태: ${corpWorkTypes}
- 급여: ${corpSalary}
- 경력 요건: ${careerNoPref}
- 요구 경험: ${corpExp}
- 선호 MBTI: ${corpMbti}
- 희망 연령대: ${workerAge}
- 특기: ${corpSpecialty}

### 🎤 기업 자기소개 (중요)
${corpSelfIntro ? `1. 회사 비전/방향성: ${corpSelfIntro}` : ''}
${corpSelfIntro2 ? `2. 근무 환경/복지: ${corpSelfIntro2}` : ''}
${corpSelfIntro3 ? `3. 인재상/원하는 사람: ${corpSelfIntro3}` : ''}

### 👤 구직자 정보
- 이름: ${userName}
- 자기소개: ${userIntro}
- 희망 직종: ${userJobs}
- 희망 근무 형태: ${userWorkTypes}
- 희망 급여: ${userPay}
- 직무 경험: ${userExp}

### 📊 매칭 분석 결과
- 종합 점수: ${matchScore}점 (100점 만점)
- 세부 점수: ${scoreDetails}

---

## 분석 지침
- 기업 자기소개 내용을 핵심적으로 분석하세요: 기업이 작성한 회사 비전, 근무 환경, 인재상 내용에서 이 회사의 강점과 약점(또는 주의할 점)을 파악하세요.
- 매칭 점수와 연결하세요: 세부 점수가 높은 항목은 왜 이 기업이 나에게 맞는지, 낮은 항목은 왜 미스매치가 발생했는지 기업 자기소개 내용과 연결하여 설명하세요.
- 구직자 관점에서 평가하세요: 이 기업의 ${corpJobs} 직무가 ${userName}님에게 적합한지, 기업 자기소개에서 드러난 회사 문화나 환경이 나와 맞는지 판단하세요.

## 출력 형식 (중요: 반드시 이모지 사용!)
아래 형식을 정확히 따라주세요 (총 250자 이내):
- 번호나 ** 기호를 절대 사용하지 마세요
- 반드시 이모지(✅, ⚠️, 💡)로 시작하세요
- 각 항목을 줄바꿈으로 구분하세요

✅ 강점: 기업 자기소개에서 파악된 이 회사의 장점 2-3가지를 간결하게 설명

⚠️ 주의점: 고려해야 할 점 1-2가지를 간결하게 설명

💡 추천: 최종 지원 추천 의견

예시:
✅ 강점: 회사의 비전이 명확하고, 근무 환경이 우수합니다. 복지 제도도 잘 갖춰져 있습니다.
⚠️ 주의점: 요구하는 경력 수준이 높으며, 급여가 기대치보다 낮을 수 있습니다.
💡 추천: 회사 문화와 복지가 좋으므로 장기 근무를 원한다면 지원을 권장합니다.
`.trim();

      const resp = await fetch("https://api.openai.com/v1/chat/completions", {
        method: "POST",
        headers: {
          "Authorization": `Bearer ${apiKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          model: "gpt-4o-mini",
          messages: [
            {
              role: "system",
              content: "You are an expert career consultant. IMPORTANT: Your response MUST start each line with emoji icons (✅, ⚠️, 💡). Never use numbering (1., 2., 3.) or markdown bold (**). Format: '✅ 강점: content', '⚠️ 주의점: content', '💡 추천: content'. Provide concise insights in Korean (max 250 chars)."
            },
            { role: "user", content: userPrompt },
          ],
          max_tokens: 500,
          temperature: 0.5,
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
      console.error("[/ai/summarize_corp] error:", e);
      res.status(500).json({ error: "server_error" });
    }
  });

module.exports = router;
