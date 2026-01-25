// test_ai_compare.js - 기존 vs 개선 AI 분석 비교 테스트
require('dotenv').config();
const pool = require('./db');

const USER_ID = 152;
const CORP_ID = 59;

// 키워드 매칭 함수들
function parseJsonField(val) {
  if (!val) return [];
  if (Array.isArray(val)) return val;
  if (typeof val === 'string') {
    try {
      if (val.trim().startsWith('[')) return JSON.parse(val);
      return val.split(',').map(s => s.trim());
    } catch (e) {
      return val.split(',').map(s => s.trim());
    }
  }
  return [];
}

function calculateKeywordMatch(userArr, corpArr) {
  const uArr = userArr.map(k => k.toLowerCase().trim());
  const cArr = corpArr.map(k => k.toLowerCase().trim());
  const matched = uArr.filter(k => cArr.some(c => c.includes(k) || k.includes(c)));
  return { score: Math.min(matched.length * 3, 10), matched };
}

async function fetchAllData() {
  const [userRows] = await pool.query("SELECT * FROM users WHERE id = ?", [USER_ID]);
  const [userKeywords] = await pool.query("SELECT * FROM user_keywords WHERE user_id = ?", [USER_ID]);
  const [userPref] = await pool.query("SELECT * FROM job_preferences WHERE user_id = ?", [USER_ID]);
  const [userCareers] = await pool.query("SELECT * FROM user_career WHERE user_id = ?", [USER_ID]);

  const [corp] = await pool.query("SELECT * FROM company WHERE id = ?", [CORP_ID]);
  const [corpTarget] = await pool.query("SELECT * FROM corp_target WHERE corp_id = ?", [CORP_ID]);
  const [corpKeywords] = await pool.query("SELECT * FROM corp_keywords WHERE corp_id = ?", [CORP_ID]);
  const [corpIntro] = await pool.query("SELECT * FROM corp_intro WHERE corp_id = ?", [CORP_ID]);

  return {
    user: userRows[0],
    userKeywords: userKeywords[0] || {},
    userPref: userPref[0] || {},
    userCareers,
    corp: corp[0],
    corpTarget: corpTarget[0] || {},
    corpKeywords: corpKeywords[0] || {},
    corpIntro: corpIntro[0] || {}
  };
}

// 기존 AI 프롬프트 (현재 ai.js 방식)
function buildOriginalPrompt(data) {
  const userName = data.user?.name || '구직자';
  const corpName = data.corp?.business_name || '기업';

  return `
당신은 15년 경력의 시니어 커리어 컨설턴트입니다. ${userName}님에게 이 기업의 지원 적합도를 전문가 관점에서 분석해주세요.

## 기업 프로필
• 회사소개: ${data.corpIntro?.corp_introduce || '미입력'}
• 모집직종: ${data.corpTarget?.jobs || '미입력'}
• 근무지역: ${data.corpTarget?.locations || '미입력'}
• 급여: ${data.corpTarget?.pay || '미입력'}

## ${userName}님 프로필
• 희망직종: ${data.userPref?.jobs || '미입력'}
• 희망지역: ${data.userPref?.locations || '미입력'}
• 자기소개: ${data.userKeywords?.self_intro || '미입력'}

## 출력 형식
✅ 강점: 이 회사의 매력포인트 2-3가지
⚠️ 주의점: 지원 전 확인이 필요한 사항 1-2가지
💡 추천: 구체적인 지원 액션 제안
`.trim();
}

// 개선된 AI 프롬프트 (키워드 매칭 + 구체적 이유) - 점수 제외
function buildImprovedPrompt(data, matchResults) {
  const userName = data.user?.name || '구직자';
  const corpName = data.corp?.business_name || '기업';
  const { jobMatch, locMatch, careerDetail } = matchResults;

  // 구체적인 매칭 이유 (점수 제외)
  const reasons = [];
  if (jobMatch.matched.length > 0) {
    reasons.push(`✓ 직종 일치: "${jobMatch.matched.join(', ')}"`);
  }
  if (locMatch.matched.length > 0) {
    reasons.push(`✓ 지역 일치: "${locMatch.matched.join(', ')}"`);
  }

  return `
당신은 15년 경력의 시니어 커리어 컨설턴트입니다. ${userName}님에게 이 기업의 지원 적합도를 전문가 관점에서 분석해주세요.

## 🎯 키워드 매칭 분석 결과
${reasons.length > 0 ? reasons.join('\n') : '직접적인 키워드 일치 없음'}

## 기업 프로필 (${corpName})
• 회사소개: ${data.corpIntro?.corp_introduce || '미입력'}
• 모집직종: ${data.corpTarget?.jobs || '미입력'}
• 근무지역: ${data.corpTarget?.locations || '미입력'}
• 급여: ${data.corpTarget?.pay || '미입력'}
• 선호MBTI: ${data.corpKeywords?.mbti || '무관'}

## ${userName}님 프로필
• 희망직종: ${data.userPref?.jobs || '미입력'}
• 희망지역: ${data.userPref?.locations || '미입력'}
• MBTI: ${data.userKeywords?.mbti || '미입력'}
• 직무경험: ${data.userKeywords?.job_experience || '미입력'}
• 자기소개: ${data.userKeywords?.self_intro || '미입력'}
${careerDetail}

## 분석 요청
위 키워드 매칭 결과를 반드시 반영하여 분석해주세요. 특히:
1. 일치하는 직종/지역을 구체적으로 언급
2. ${userName}님의 경력이 해당 직종에 어떻게 도움이 되는지 설명
3. MBTI 차이가 있다면 어떻게 보완할 수 있는지 조언

## 출력 형식 (300자 이내)
✅ 강점: 키워드 매칭 결과를 바탕으로 구체적인 적합 이유 (예: "앱개발, IT기획/PM 직종이 정확히 일치하며...")
⚠️ 주의점: 면접 시 확인이 필요한 사항 (MBTI 차이 등)
💡 추천: 구체적인 지원 권장 수준
`.trim();
}

async function callOpenAI(prompt, label) {
  const apiKey = process.env.OPENAI_API_KEY;
  if (!apiKey) {
    console.log(`[${label}] OPENAI_API_KEY 없음 - 스킵`);
    return null;
  }

  try {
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
            content: "You are a senior career consultant. Analyze and respond in Korean. Start each section with emoji (✅ ⚠️ 💡). Max 300 chars. Be specific about keyword matches."
          },
          { role: "user", content: prompt },
        ],
        max_tokens: 500,
        temperature: 0.5,
      }),
    });

    if (!resp.ok) {
      const text = await resp.text();
      console.log(`[${label}] API 오류:`, text);
      return null;
    }

    const data = await resp.json();
    return data?.choices?.[0]?.message?.content || null;
  } catch (e) {
    console.log(`[${label}] 호출 실패:`, e.message);
    return null;
  }
}

async function main() {
  try {
    console.log("=".repeat(80));
    console.log("🔬 AI 분석 비교 테스트");
    console.log("   User:", USER_ID, "/ Company:", CORP_ID);
    console.log("=".repeat(80));

    const data = await fetchAllData();

    // 키워드 매칭 계산
    const userJobs = parseJsonField(data.userPref?.jobs);
    const corpJobs = parseJsonField(data.corpTarget?.jobs);
    const jobMatch = calculateKeywordMatch(userJobs, corpJobs);

    const userLocs = parseJsonField(data.userPref?.locations);
    const corpLocs = parseJsonField(data.corpTarget?.locations);
    const locMatch = calculateKeywordMatch(userLocs, corpLocs);

    const totalScore = jobMatch.score + locMatch.score;

    // 경력 상세
    let careerDetail = '';
    if (data.userCareers?.length > 0) {
      careerDetail = '\n• 경력: ' + data.userCareers.map(c =>
        `${c.company}(${c.task})`
      ).join(', ');
    }

    const matchResults = { jobMatch, locMatch, careerDetail, totalScore };

    // 프롬프트 생성
    const originalPrompt = buildOriginalPrompt(data);
    const improvedPrompt = buildImprovedPrompt(data, matchResults);

    console.log("\n" + "─".repeat(80));
    console.log("📄 [기존 프롬프트]");
    console.log("─".repeat(80));
    console.log(originalPrompt);

    console.log("\n" + "─".repeat(80));
    console.log("📄 [개선된 프롬프트]");
    console.log("─".repeat(80));
    console.log(improvedPrompt);

    // API 호출
    console.log("\n" + "═".repeat(80));
    console.log("🤖 OpenAI API 호출 중...");
    console.log("═".repeat(80));

    const [originalResult, improvedResult] = await Promise.all([
      callOpenAI(originalPrompt, "기존"),
      callOpenAI(improvedPrompt, "개선")
    ]);

    console.log("\n" + "─".repeat(80));
    console.log("📊 [기존 AI 분석 결과]");
    console.log("─".repeat(80));
    console.log(originalResult || "(API 호출 실패)");

    console.log("\n" + "─".repeat(80));
    console.log("📊 [개선된 AI 분석 결과]");
    console.log("─".repeat(80));
    console.log(improvedResult || "(API 호출 실패)");

    console.log("\n" + "═".repeat(80));
    console.log("📈 [비교 요약]");
    console.log("═".repeat(80));
    console.log(`키워드 매칭 점수: ${totalScore}점`);
    console.log(`  - 직종 매칭: ${jobMatch.score}점 (${jobMatch.matched.join(', ') || '없음'})`);
    console.log(`  - 지역 매칭: ${locMatch.score}점 (${locMatch.matched.join(', ') || '없음'})`);
    console.log("\n개선 포인트:");
    console.log("  1. 키워드 매칭 점수가 프롬프트에 명시됨");
    console.log("  2. 일치하는 직종/지역을 구체적으로 언급하도록 유도");
    console.log("  3. 경력 정보를 상세히 제공하여 적합도 분석 강화");

    await pool.end();

  } catch (err) {
    console.error("Error:", err);
    await pool.end();
    process.exit(1);
  }
}

main();
