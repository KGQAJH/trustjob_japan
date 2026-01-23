// /home/ubuntu/trustjob_server/routes/ai.js
const express = require("express");
const rateLimit = require("express-rate-limit");
const pool = require("./db");

const router = express.Router();

// ID 패턴 감지 (숫자로만 구성된 경우)
const isIdPattern = (value) => {
  if (!value) return false;
  const str = String(value).trim();
  return /^[0-9]+$/.test(str);
};

// userId로 user 테이블에서 name 조회
const getUserNameById = async (userId) => {
  try {
    const [rows] = await pool.query("SELECT name FROM users WHERE id = ?", [userId]);
    return rows[0]?.name || "";
  } catch (e) {
    console.error("[getUserNameById] error:", e);
    return "";
  }
};

// corpId로 company 테이블에서 business_name 조회
const getCorpNameById = async (corpId) => {
  try {
    const [rows] = await pool.query("SELECT business_name FROM company WHERE id = ?", [corpId]);
    return rows[0]?.business_name || "";
  } catch (e) {
    console.error("[getCorpNameById] error:", e);
    return "";
  }
};

// 바디 크기 제한 + 레이트 리밋(분당 60건 예시)
router.use(express.json({ limit: "20kb" }));
router.use(rateLimit({
  windowMs: 60 * 1000,
  max: 60,
  standardHeaders: true,
  legacyHeaders: false,
  validate: { trustProxy: false }  // express-rate-limit v6+ trust proxy 검증 비활성화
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

    // corpName이 ID 패턴일 경우 DB에서 실제 이름 조회
    let safeCorpName = corpName || "";
    if (isIdPattern(corpName)) {
      safeCorpName = await getCorpNameById(corpName);
    }

    const apiKey = process.env.OPENAI_API_KEY;
    if (!apiKey) {
      return res.status(500).json({ error: "Server misconfigured: OPENAI_API_KEY missing" });
    }

    // 매칭 점수 상세 정보를 텍스트로 변환 (가중치 순서로 정렬)
    const weights = {
      location: 20, job: 20, salary: 15, age: 10, workType: 10,
      career: 8, period: 7, mbti: 4, appeal: 3, jobExp: 3,
      gender: 2, nationality: 2, education: 1
    };
    const labelMap = {
      location: '지역', job: '직종', salary: '급여', age: '연령', workType: '근무형태',
      career: '경력', period: '근무기간', mbti: 'MBTI', appeal: '어필', jobExp: '직무경험',
      gender: '성별', nationality: '국적', education: '학력'
    };

    // 점수 등급 판정
    const getGrade = (score) => {
      if (score >= 85) return 'S등급(최우수)';
      if (score >= 70) return 'A등급(우수)';
      if (score >= 55) return 'B등급(양호)';
      return 'C등급(보통)';
    };

    // 가중치 높은 순으로 정렬
    const sortedEntries = Object.entries(matchScoreDetail)
      .sort((a, b) => (weights[b[0]] || 0) - (weights[a[0]] || 0));

    // 핵심 매칭 요소 (가중치 10% 이상: 지역, 직종, 급여, 연령, 근무형태)
    const coreFactors = sortedEntries
      .filter(([key]) => (weights[key] || 0) >= 10)
      .map(([key, value]) => `${labelMap[key] || key}(${value}점)`)
      .join(', ');

    // 상위 강점 항목 (70점 이상)
    const strengths = sortedEntries
      .filter(([, value]) => value >= 70)
      .slice(0, 3)
      .map(([key, value]) => `${labelMap[key] || key}(${value}점)`)
      .join(', ');

    // 보완 필요 항목 (50점 미만)
    const weaknesses = sortedEntries
      .filter(([, value]) => value < 50)
      .slice(0, 2)
      .map(([key, value]) => `${labelMap[key] || key}(${value}점)`)
      .join(', ');

    const userPrompt = `
당신은 15년 경력의 시니어 HR 컨설턴트입니다. 기업 인사담당자에게 이 구직자의 채용 적합도를 전문가 관점에서 분석해주세요.
※ 중요: 일부 정보가 '미입력'이어도 입력된 정보만으로 최선의 분석을 제공하세요. 정보 부족을 이유로 분석을 거부하지 마세요.

## 구직자 프로필

[기본 정보]
• 연령: ${age || '미입력'}세 | 거주지: ${region || '미입력'}
• 희망직종: ${userJobs || '미입력'} | 근무형태: ${userWorkTypes || '미입력'}
• 희망급여: ${userPay || '미입력'} | 근무가능기간: ${userPeriod || '미입력'}

[역량 지표]
• 직무경험: ${userExp || '미입력'}
• MBTI: ${userMbti || '미입력'} | 어필포인트: ${userAppeal || '미입력'}
• 보유자격: 학력증명(${hasGrad ? 'O' : 'X'}) 자격증(${hasCert ? 'O' : 'X'}) 포트폴리오(${hasPort ? 'O' : 'X'}) 경력증명(${hasCareer ? 'O' : 'X'})
• 특기: ${specialty || '미입력'}

[자기소개서 - 핵심 역량 분석 대상]
${userIntro ? `▸ 자기소개: "${userIntro}"` : '▸ 자기소개: 미입력'}
${userIntro2 ? `▸ 경험/역량: "${userIntro2}"` : ''}
${userIntro3 ? `▸ 업무스타일: "${userIntro3}"` : ''}

## 채용 포지션 (${safeCorpName || '기업'})

• 모집직종: ${corpJobs || '미입력'} | 근무형태: ${corpWorkTypes || '미입력'}
• 근무지역: ${corpLocations || '미입력'} | 급여: ${corpSalary || '미입력'}

## AI 매칭 분석 결과

▶ 종합점수: ${matchScore}점/100점 → ${getGrade(matchScore)}
▶ 핵심매칭요소: ${coreFactors || '분석중'}
▶ 강점항목(70점↑): ${strengths || '해당없음'}
▶ 보완항목(50점↓): ${weaknesses || '해당없음'}

---

## 전문가 분석 가이드

### 1. 자기소개서 심층 분석 (입력된 경우)
- 자기소개: 지원자의 핵심가치, 성격특성, 직무동기 파악
- 경험/역량: 실무역량, 성과경험, 전문성 수준 평가
- 업무스타일: 협업성향, 문제해결방식, 조직적합도 판단

### 2. 매칭점수 해석 기준
- 85점 이상(S): 즉시 면접 권장, 조건 협의 가능
- 70-84점(A): 면접 권장, 일부 조건 조율 필요
- 55-69점(B): 조건부 면접, 보완점 확인 필요
- 55점 미만(C): 신중한 검토 필요

### 3. 핵심 평가 포인트 (입력된 정보 기반)
- 희망직종/지역이 채용조건과 맞는가?
- MBTI/어필포인트로 조직적합도를 예측할 수 있는가?
- 직무경험이 해당 포지션에 적합한가?

## 출력 형식 (필수 준수)

반드시 아래 형식으로 300자 이내 작성:
- 번호, **, 마크다운 기호 사용 금지
- 반드시 이모지(✅ ⚠️ 💡)로 각 줄 시작
- ★ 미입력 정보가 많아도 입력된 정보만으로 분석 진행 (정보 부족 언급 금지)

✅ 강점: 입력된 정보에서 확인된 핵심역량 2-3가지를 구체적으로 언급 (점수 숫자 언급 금지, 역량/특성 위주로 설명)

⚠️ 주의점: 면접시 확인이 필요한 사항 1-2가지 (점수 언급 금지, 구체적인 보완점/리스크 설명)

💡 추천: 구체적인 채용 액션 제안 (예: 즉시면접 권장/우선검토 대상/조건협의 필요 등) - 점수나 등급 언급 금지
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
            content: "You are a senior HR consultant with 15+ years of recruitment experience. Analyze candidates like a professional headhunter would. RULES: 1) Start each section with emoji (✅ ⚠️ 💡) 2) NO numbering, NO markdown bold (**) 3) Be specific - analyze based on available required info (region, job, experience, MBTI, appeal) even if optional info is missing 4) NEVER mention scores or numbers or grades in your response 5) Give actionable hiring recommendations 6) Write in Korean, max 300 chars total 7) If some info is missing, focus on what IS available and still provide meaningful analysis."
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

      // userName이 ID 패턴일 경우 DB에서 실제 이름 조회
      let safeUserName = userName || "";
      if (isIdPattern(userName)) {
        safeUserName = await getUserNameById(userName);
      }

      const apiKey = process.env.OPENAI_API_KEY;
      if (!apiKey) {
        return res.status(500).json({ error: "Server misconfigured: OPENAI_API_KEY missing" });
      }

      // 매칭 점수 상세 정보를 텍스트로 변환 (가중치 순서로 정렬)
      const weights = {
        location: 20, job: 20, salary: 15, age: 10, workType: 10,
        career: 8, period: 7, mbti: 4, appeal: 3, jobExp: 3,
        gender: 2, nationality: 2, education: 1
      };
      const labelMap = {
        location: '지역', job: '직종', salary: '급여', age: '연령', workType: '근무형태',
        career: '경력', period: '근무기간', mbti: 'MBTI', appeal: '어필', jobExp: '직무경험',
        gender: '성별', nationality: '국적', education: '학력'
      };

      // 점수 등급 판정
      const getGrade = (score) => {
        if (score >= 85) return 'S등급(최적합)';
        if (score >= 70) return 'A등급(적합)';
        if (score >= 55) return 'B등급(고려)';
        return 'C등급(검토필요)';
      };

      // 가중치 높은 순으로 정렬
      const sortedEntries = Object.entries(matchScoreDetail)
        .sort((a, b) => (weights[b[0]] || 0) - (weights[a[0]] || 0));

      // 핵심 매칭 요소 (가중치 10% 이상)
      const coreFactors = sortedEntries
        .filter(([key]) => (weights[key] || 0) >= 10)
        .map(([key, value]) => `${labelMap[key] || key}(${value}점)`)
        .join(', ');

      // 강점 항목 (70점 이상)
      const strengths = sortedEntries
        .filter(([, value]) => value >= 70)
        .slice(0, 3)
        .map(([key, value]) => `${labelMap[key] || key}(${value}점)`)
        .join(', ');

      // 보완 필요 항목 (50점 미만)
      const weaknesses = sortedEntries
        .filter(([, value]) => value < 50)
        .slice(0, 2)
        .map(([key, value]) => `${labelMap[key] || key}(${value}점)`)
        .join(', ');

      const userPrompt = `
당신은 15년 경력의 시니어 커리어 컨설턴트입니다. ${safeUserName || '구직자'}님에게 이 기업의 지원 적합도를 전문가 관점에서 분석해주세요.
※ 중요: 일부 정보가 '미입력'이어도 입력된 정보만으로 최선의 분석을 제공하세요. 정보 부족을 이유로 분석을 거부하지 마세요.

## 기업 프로필

[기본 정보]
• 회사소개: ${corpIntro || '미입력'}
• 차별점: ${corpDifferent || '미입력'}
• 근무지역: ${corpLocation || '미입력'} | 직원수: ${employee || '미공개'} | 매출: ${sales || '미공개'}

[채용 조건]
• 모집직종: ${corpJobs || '미입력'} | 근무형태: ${corpWorkTypes || '미입력'}
• 급여: ${corpSalary || '미입력'} | 경력요건: ${careerNoPref || '무관'}
• 요구경험: ${corpExp || '미입력'} | 선호MBTI: ${corpMbti || '무관'}
• 희망연령대: ${workerAge || '무관'} | 특기: ${corpSpecialty || '미입력'}

[기업 자기소개 - 핵심 분석 대상]
${corpSelfIntro ? `▸ 회사비전: "${corpSelfIntro}"` : '▸ 회사비전: 미입력'}
${corpSelfIntro2 ? `▸ 근무환경: "${corpSelfIntro2}"` : ''}
${corpSelfIntro3 ? `▸ 인재상: "${corpSelfIntro3}"` : ''}

## ${safeUserName || '구직자'}님 프로필

• 희망직종: ${userJobs || '미입력'} | 근무형태: ${userWorkTypes || '미입력'}
• 희망급여: ${userPay || '미입력'} | 직무경험: ${userExp || '미입력'}
• 자기소개: ${userIntro || '미입력'}

## AI 매칭 분석 결과

▶ 종합점수: ${matchScore}점/100점 → ${getGrade(matchScore)}
▶ 핵심매칭요소: ${coreFactors || '분석중'}
▶ 강점항목(70점↑): ${strengths || '해당없음'}
▶ 보완항목(50점↓): ${weaknesses || '해당없음'}

---

## 전문가 분석 가이드

### 1. 기업 자기소개 심층 분석 (입력된 경우)
- 회사비전: 기업의 성장방향, 안정성, 비전 매력도 평가
- 근무환경: 워라밸, 복지수준, 근무문화 장단점 파악
- 인재상: ${safeUserName || '구직자'}님의 특성과 기업이 원하는 인재상 매칭도 판단

### 2. 매칭점수 해석 기준
- 85점 이상(S): 적극 지원 추천, 높은 합격 가능성
- 70-84점(A): 지원 추천, 조건 조율로 가능성 높음
- 55-69점(B): 신중 검토, 보완점 확인 후 지원
- 55점 미만(C): 재검토 필요, 다른 포지션 고려

### 3. 핵심 평가 포인트 (입력된 정보 기반)
- 모집직종/근무지역이 ${safeUserName || '구직자'}님의 커리어 목표와 부합하는가?
- 급여/근무형태 등 핵심조건이 맞는가?
- 기업문화와 업무스타일이 맞는가?

## 출력 형식 (필수 준수)

반드시 아래 형식으로 300자 이내 작성:
- 번호, **, 마크다운 기호 사용 금지
- 반드시 이모지(✅ ⚠️ 💡)로 각 줄 시작
- ★ 미입력 정보가 많아도 입력된 정보만으로 분석 진행 (정보 부족 언급 금지)

✅ 강점: 입력된 정보에서 확인된 이 회사의 매력포인트 2-3가지 (점수 숫자 언급 금지, 회사 특성/장점 위주로 설명)

⚠️ 주의점: 지원 전 확인이 필요한 사항 1-2가지 (점수 언급 금지, 구체적인 고려사항 설명)

💡 추천: 구체적인 지원 액션 제안 (예: 적극지원 권장/우선검토 대상/조건확인 필요 등) - 점수나 등급 언급 금지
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
              content: "You are a senior career consultant with 15+ years of job placement experience. Analyze companies like a professional headhunter advising job seekers. RULES: 1) Start each section with emoji (✅ ⚠️ 💡) 2) NO numbering, NO markdown bold (**) 3) Be specific - analyze actual company culture/benefits from self-introduction 4) NEVER mention scores or numbers or grades in your response 5) Give actionable application recommendations 6) Write in Korean, max 300 chars total 7) If some info is missing, focus on what IS available and still provide meaningful analysis - never refuse to analyze due to lack of information."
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
