// test_ai_improvement.js - AI 분석 개선 테스트
require('dotenv').config();
const pool = require('./db');

const USER_ID = 152;
const CORP_ID = 59;

// 키워드 매칭 점수 계산
function calculateKeywordMatchScore(userKeywords, corpKeywords) {
  if (!userKeywords || !corpKeywords) return { score: 0, matched: [] };

  const userArr = Array.isArray(userKeywords)
    ? userKeywords.map(k => k.toLowerCase().trim())
    : String(userKeywords).split(',').map(k => k.toLowerCase().trim());

  const corpArr = Array.isArray(corpKeywords)
    ? corpKeywords.map(k => k.toLowerCase().trim())
    : String(corpKeywords).split(',').map(k => k.toLowerCase().trim());

  const matched = userArr.filter(k => corpArr.some(c => c.includes(k) || k.includes(c)));
  const score = Math.min(matched.length * 3, 10); // 최대 10점

  return { score, matched };
}

// 경력 텍스트에서 키워드 추출
function extractCareerKeywords(careers) {
  if (!careers || !Array.isArray(careers)) return [];
  const keywords = [];
  careers.forEach(c => {
    if (c.company) keywords.push(c.company.toLowerCase());
    if (c.task) {
      c.task.split(/[,\s]+/).forEach(t => {
        if (t.length > 1) keywords.push(t.toLowerCase());
      });
    }
  });
  return [...new Set(keywords)];
}

// JSON 파싱 헬퍼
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

async function fetchData() {
  // 1. 유저 기본 정보
  const [userRows] = await pool.query(
    "SELECT id, name, birthdate, gender, address FROM users WHERE id = ?",
    [USER_ID]
  );
  const user = userRows[0];

  // 2. 유저 키워드
  const [keywordRows] = await pool.query(
    "SELECT mbti, job_experience, appeal_status, self_intro, self_intro2, self_intro3, specialty FROM user_keywords WHERE user_id = ?",
    [USER_ID]
  );
  const userKeywords = keywordRows[0] || {};

  // 3. 유저 희망 조건
  const [prefRows] = await pool.query(
    "SELECT jobs, locations, work_types, pay, period FROM job_preferences WHERE user_id = ?",
    [USER_ID]
  );
  const userPref = prefRows[0] || {};

  // 4. 유저 경력
  const [careerRows] = await pool.query(
    "SELECT company, task, duration FROM user_career WHERE user_id = ?",
    [USER_ID]
  );

  // 5. 기업 정보
  const [corpRows] = await pool.query(
    "SELECT id, business_name FROM company WHERE id = ?",
    [CORP_ID]
  );
  const corp = corpRows[0];

  // 6. 기업 채용 조건
  const [corpTargetRows] = await pool.query(
    "SELECT jobs, locations, work_types, pay, period, career, age FROM corp_target WHERE corp_id = ?",
    [CORP_ID]
  );
  const corpTarget = corpTargetRows[0] || {};

  // 7. 기업 키워드
  const [corpKeywordRows] = await pool.query(
    "SELECT mbti, job_experience, appeal_status, self_intro, self_intro2, self_intro3 FROM corp_keywords WHERE corp_id = ?",
    [CORP_ID]
  );
  const corpKeywords = corpKeywordRows[0] || {};

  // 8. 기업 소개
  const [corpIntroRows] = await pool.query(
    "SELECT corp_introduce, corp_different FROM corp_intro WHERE corp_id = ?",
    [CORP_ID]
  );
  const corpIntro = corpIntroRows[0] || {};

  return {
    user,
    userKeywords,
    userPref,
    userCareers: careerRows,
    corp,
    corpTarget,
    corpKeywords,
    corpIntro
  };
}

async function main() {
  try {
    console.log("=".repeat(80));
    console.log("AI 분석 개선 테스트 - User ID:", USER_ID, "/ Company ID:", CORP_ID);
    console.log("=".repeat(80));

    const data = await fetchData();

    // 데이터 출력
    console.log("\n📋 [유저 정보]");
    console.log("  이름:", data.user?.name || '없음');
    console.log("  주소:", data.user?.address || '없음');
    console.log("  MBTI:", data.userKeywords?.mbti || '없음');
    console.log("  희망직종:", data.userPref?.jobs || '없음');
    console.log("  희망지역:", data.userPref?.locations || '없음');
    console.log("  희망급여:", data.userPref?.pay || '없음');
    console.log("  직무경험:", data.userKeywords?.job_experience || '없음');
    console.log("  자기소개:", (data.userKeywords?.self_intro || '없음').substring(0, 100));
    console.log("  경력 수:", data.userCareers?.length || 0);
    if (data.userCareers?.length > 0) {
      data.userCareers.forEach((c, i) => {
        console.log(`    경력${i+1}: ${c.company || ''} - ${c.task || ''} (${c.duration || ''})`);
      });
    }

    console.log("\n🏢 [기업 정보]");
    console.log("  회사명:", data.corp?.business_name || '없음');
    console.log("  모집직종:", data.corpTarget?.jobs || '없음');
    console.log("  근무지역:", data.corpTarget?.locations || '없음');
    console.log("  급여:", data.corpTarget?.pay || '없음');
    console.log("  경력요건:", data.corpTarget?.career || '없음');
    console.log("  요구경험:", data.corpKeywords?.job_experience || '없음');
    console.log("  선호MBTI:", data.corpKeywords?.mbti || '없음');
    console.log("  회사소개:", (data.corpIntro?.corp_introduce || '없음').substring(0, 100));

    // 키워드 매칭 분석
    console.log("\n" + "=".repeat(80));
    console.log("🔍 [키워드 매칭 분석]");
    console.log("=".repeat(80));

    // 1. 직종 매칭
    const userJobs = parseJsonField(data.userPref?.jobs);
    const corpJobs = parseJsonField(data.corpTarget?.jobs);
    const jobMatch = calculateKeywordMatchScore(userJobs, corpJobs);
    console.log("\n1. 직종 매칭:");
    console.log("   유저 희망:", userJobs.join(', '));
    console.log("   기업 모집:", corpJobs.join(', '));
    console.log("   매칭 키워드:", jobMatch.matched.join(', ') || '없음');
    console.log("   점수:", jobMatch.score, "점");

    // 2. 지역 매칭
    const userLocs = parseJsonField(data.userPref?.locations);
    const corpLocs = parseJsonField(data.corpTarget?.locations);
    const locMatch = calculateKeywordMatchScore(userLocs, corpLocs);
    console.log("\n2. 지역 매칭:");
    console.log("   유저 희망:", userLocs.join(', '));
    console.log("   기업 위치:", corpLocs.join(', '));
    console.log("   매칭 키워드:", locMatch.matched.join(', ') || '없음');
    console.log("   점수:", locMatch.score, "점");

    // 3. 경력-요구경험 매칭
    const careerKeywords = extractCareerKeywords(data.userCareers);
    const corpExpKeywords = parseJsonField(data.corpKeywords?.job_experience);
    const careerMatch = calculateKeywordMatchScore(careerKeywords, corpExpKeywords);
    console.log("\n3. 경력-요구경험 매칭:");
    console.log("   유저 경력 키워드:", careerKeywords.join(', ') || '없음');
    console.log("   기업 요구경험:", corpExpKeywords.join(', ') || '없음');
    console.log("   매칭 키워드:", careerMatch.matched.join(', ') || '없음');
    console.log("   점수:", careerMatch.score, "점");

    // 4. MBTI 매칭
    const userMbti = (data.userKeywords?.mbti || '').toUpperCase();
    const corpMbti = (data.corpKeywords?.mbti || '').toUpperCase();
    let mbtiScore = 0;
    let mbtiReason = '';
    if (userMbti && corpMbti) {
      if (userMbti === corpMbti) {
        mbtiScore = 5;
        mbtiReason = '완전 일치';
      } else if (userMbti.slice(0,2) === corpMbti.slice(0,2)) {
        mbtiScore = 3;
        mbtiReason = '앞 2글자 일치';
      } else {
        mbtiScore = 0;
        mbtiReason = '불일치';
      }
    }
    console.log("\n4. MBTI 매칭:");
    console.log("   유저:", userMbti || '없음');
    console.log("   기업 선호:", corpMbti || '없음');
    console.log("   결과:", mbtiReason || '비교 불가');
    console.log("   점수:", mbtiScore, "점");

    // 총점 계산
    const totalKeywordScore = jobMatch.score + locMatch.score + careerMatch.score + mbtiScore;
    console.log("\n" + "-".repeat(40));
    console.log("📊 키워드 매칭 총점:", totalKeywordScore, "점 (최대 35점)");

    // 개선된 AI 프롬프트 생성
    console.log("\n" + "=".repeat(80));
    console.log("🤖 [개선된 AI 분석 프롬프트]");
    console.log("=".repeat(80));

    const improvedPrompt = generateImprovedPrompt(data, {
      jobMatch, locMatch, careerMatch, mbtiScore, mbtiReason, totalKeywordScore
    });
    console.log(improvedPrompt);

    // 기존 프롬프트와 비교
    console.log("\n" + "=".repeat(80));
    console.log("📝 [기존 vs 개선 비교]");
    console.log("=".repeat(80));

    console.log("\n[기존 방식]");
    console.log("- 일반적인 분석만 제공");
    console.log("- 매칭 점수와 연계 없음");
    console.log("- 구체적인 이유 부족");

    console.log("\n[개선 방식]");
    console.log("- 키워드 매칭 점수:", totalKeywordScore, "점 추가 가산");
    console.log("- 직종 매칭:", jobMatch.matched.length > 0 ? `"${jobMatch.matched.join(', ')}" 키워드 일치` : "일치 항목 없음");
    console.log("- 지역 매칭:", locMatch.matched.length > 0 ? `"${locMatch.matched.join(', ')}" 키워드 일치` : "일치 항목 없음");
    console.log("- 경력 매칭:", careerMatch.matched.length > 0 ? `"${careerMatch.matched.join(', ')}" 경험 보유` : "관련 경험 없음");
    console.log("- MBTI:", mbtiReason || "비교 불가");

    await pool.end();

  } catch (err) {
    console.error("Error:", err);
    await pool.end();
    process.exit(1);
  }
}

function generateImprovedPrompt(data, matchResults) {
  const { jobMatch, locMatch, careerMatch, mbtiScore, mbtiReason, totalKeywordScore } = matchResults;

  const userName = data.user?.name || '구직자';
  const corpName = data.corp?.business_name || '기업';

  // 구체적인 매칭 이유 생성
  const matchReasons = [];

  if (jobMatch.matched.length > 0) {
    matchReasons.push(`희망직종 "${jobMatch.matched.join(', ')}"이(가) 모집 분야와 일치합니다`);
  }

  if (locMatch.matched.length > 0) {
    matchReasons.push(`희망지역 "${locMatch.matched.join(', ')}"이(가) 근무지역과 일치합니다`);
  }

  if (careerMatch.matched.length > 0) {
    matchReasons.push(`"${careerMatch.matched.join(', ')}" 관련 경력이 있어 즉시 업무 투입이 가능합니다`);
  }

  if (mbtiScore >= 3) {
    matchReasons.push(`MBTI ${data.userKeywords?.mbti}가 기업 선호 성향과 ${mbtiReason}합니다`);
  }

  // 경력 상세 분석
  let careerDetail = '';
  if (data.userCareers?.length > 0) {
    const careers = data.userCareers.map(c => `${c.company}(${c.task})`).join(', ');
    careerDetail = `\n경력사항: ${careers}`;
  }

  return `
## 개선된 AI 분석 프롬프트

[${userName}님 → ${corpName} 매칭 분석]

### 키워드 매칭 결과 (${totalKeywordScore}점)
${matchReasons.length > 0 ? matchReasons.map((r, i) => `${i+1}. ${r}`).join('\n') : '- 직접적인 매칭 항목 없음'}
${careerDetail}

### AI 분석 요청
위 키워드 매칭 결과를 바탕으로 다음 형식으로 분석해주세요:

✅ 강점: ${matchReasons.length > 0 ? matchReasons[0] : '유저의 잠재력과 성장 가능성'}
${matchReasons.length > 1 ? `추가로, ${matchReasons.slice(1).join('. ')}` : ''}

⚠️ 주의점: 면접 시 확인이 필요한 구체적인 사항

💡 추천: 키워드 매칭 ${totalKeywordScore}점을 고려한 채용 권장 수준
`;
}

main();
