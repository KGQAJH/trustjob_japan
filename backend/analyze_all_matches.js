/**
 * analyze_all_matches.js - 전체 유저-기업 매칭 분석
 */

require('dotenv').config();
const pool = require('./db');
const matchingUtils = require('./matching_utils_v3');

// 코사인 유사도 계산
function cosineSimilarity(a, b) {
  if (!a || !b || a.length !== b.length) return 0;
  let dot = 0, normA = 0, normB = 0;
  for (let i = 0; i < a.length; i++) {
    dot += a[i] * b[i];
    normA += a[i] * a[i];
    normB += b[i] * b[i];
  }
  return dot / (Math.sqrt(normA) * Math.sqrt(normB));
}

async function fetchAllUsers() {
  const [users] = await pool.query(`
    SELECT
      u.id, u.name, u.birthdate, u.gender,
      uk.mbti, uk.self_intro, uk.job_experience, uk.appeal_status,
      jp.jobs, jp.locations, jp.pay, jp.work_types, jp.period,
      pe.embedding
    FROM users u
    LEFT JOIN user_keywords uk ON u.id = uk.user_id
    LEFT JOIN job_preferences jp ON u.id = jp.user_id
    LEFT JOIN profile_embeddings pe ON pe.profile_type = 'user' AND pe.profile_id = u.id
    WHERE uk.self_intro IS NOT NULL OR jp.jobs IS NOT NULL
  `);

  // 경력 정보 추가
  for (const user of users) {
    const [careers] = await pool.query(
      'SELECT company, task FROM user_career WHERE user_id = ?',
      [user.id]
    );
    user.careers = careers;
  }

  return users;
}

async function fetchAllCorps() {
  const [corps] = await pool.query(`
    SELECT
      c.id, c.business_name,
      ct.jobs, ct.locations, ct.pay, ct.work_types, ct.period, ct.age, ct.career, ct.gender,
      ck.mbti, ck.self_intro, ck.job_experience, ck.appeal_status,
      ci.corp_introduce,
      pe.embedding
    FROM company c
    LEFT JOIN corp_target ct ON c.id = ct.corp_id
    LEFT JOIN corp_keywords ck ON c.id = ck.corp_id
    LEFT JOIN corp_intro ci ON c.id = ci.corp_id
    LEFT JOIN profile_embeddings pe ON pe.profile_type = 'corp' AND pe.profile_id = c.id
    WHERE ct.jobs IS NOT NULL OR ci.corp_introduce IS NOT NULL
  `);
  return corps;
}

async function main() {
  try {
    console.log('='.repeat(80));
    console.log('전체 유저-기업 매칭 분석');
    console.log('='.repeat(80));

    const users = await fetchAllUsers();
    const corps = await fetchAllCorps();

    console.log(`\n분석 대상: 유저 ${users.length}명 × 기업 ${corps.length}개 = ${users.length * corps.length}개 조합\n`);

    // 모든 조합 계산
    const allMatches = [];
    const originalLog = console.log;

    for (const user of users) {
      for (const corp of corps) {
        // 로그 끄기
        console.log = () => {};

        const userForMatching = {
          userLocations: user.locations,
          selectedJobs: user.jobs,
          pay: user.pay,
          birthdate: user.birthdate,
          work_types: user.work_types,
          careerCount: user.careers?.length || 0,
          period: user.period,
          mbti: user.mbti,
          appeal: user.appeal_status,
          job_experience: user.job_experience,
          gender: user.gender,
          careers: user.careers,
          self_intro: user.self_intro,
          embedding: user.embedding,
        };

        const corpForMatching = {
          corpLocations: corp.locations,
          selectedJobs: corp.jobs,
          pay: corp.pay,
          target_age: corp.age,
          work_types: corp.work_types,
          career_pref: corp.career,
          period: corp.period,
          mbti: corp.mbti,
          appeal: corp.appeal_status,
          job_experience: corp.job_experience,
          target_gender: corp.gender,
          self_intro: corp.self_intro,
          embedding: corp.embedding,
        };

        const score = matchingUtils.computeWeightedMatchScore(userForMatching, corpForMatching, 0);
        const embeddingSimilarity = user.embedding && corp.embedding
          ? cosineSimilarity(user.embedding, corp.embedding)
          : 0;

        allMatches.push({
          userId: user.id,
          userName: user.name,
          userJobs: user.jobs,
          corpId: corp.id,
          corpName: corp.business_name,
          corpJobs: corp.jobs,
          totalScore: score.total,
          embeddingScore: score.detail.embeddingSimilarity,
          embeddingSimilarity: embeddingSimilarity,
          careerKeywordScore: score.detail.careerKeyword,
          jobScore: score.detail.job,
          locationScore: score.detail.location,
        });

        console.log = originalLog;
      }
    }

    // 총점 기준 정렬
    allMatches.sort((a, b) => b.totalScore - a.totalScore);

    console.log('─'.repeat(80));
    console.log('📊 [총점 기준 상위 20개 매칭]');
    console.log('─'.repeat(80));
    console.log('순위 | 유저              | 기업              | 총점  | AI유사도 | 직종 | 지역');
    console.log('─'.repeat(80));

    allMatches.slice(0, 20).forEach((m, i) => {
      const userName = (m.userName || 'N/A').padEnd(8).substring(0, 8);
      const corpName = (m.corpName || 'N/A').padEnd(12).substring(0, 12);
      console.log(
        `${String(i + 1).padStart(2)}   | ${userName}(${m.userId}) | ${corpName}(${m.corpId}) | ${m.totalScore.toFixed(1).padStart(5)} | ${(m.embeddingSimilarity * 100).toFixed(0).padStart(3)}%     | ${m.jobScore.toFixed(0).padStart(2)}   | ${m.locationScore.toFixed(0).padStart(2)}`
      );
    });

    console.log('\n─'.repeat(80));
    console.log('📊 [총점 기준 하위 20개 매칭]');
    console.log('─'.repeat(80));

    allMatches.slice(-20).forEach((m, i) => {
      const userName = (m.userName || 'N/A').padEnd(8).substring(0, 8);
      const corpName = (m.corpName || 'N/A').padEnd(12).substring(0, 12);
      console.log(
        `${String(allMatches.length - 19 + i).padStart(4)} | ${userName}(${m.userId}) | ${corpName}(${m.corpId}) | ${m.totalScore.toFixed(1).padStart(5)} | ${(m.embeddingSimilarity * 100).toFixed(0).padStart(3)}%     | ${m.jobScore.toFixed(0).padStart(2)}   | ${m.locationScore.toFixed(0).padStart(2)}`
      );
    });

    // AI 임베딩 유사도 기준 정렬
    const embeddingMatches = allMatches.filter(m => m.embeddingSimilarity > 0);
    embeddingMatches.sort((a, b) => b.embeddingSimilarity - a.embeddingSimilarity);

    console.log('\n─'.repeat(80));
    console.log('🤖 [AI 임베딩 유사도 기준 상위 20개]');
    console.log('─'.repeat(80));
    console.log('순위 | 유저              | 기업              | AI유사도 | 총점  | 경력KW');
    console.log('─'.repeat(80));

    embeddingMatches.slice(0, 20).forEach((m, i) => {
      const userName = (m.userName || 'N/A').padEnd(8).substring(0, 8);
      const corpName = (m.corpName || 'N/A').padEnd(12).substring(0, 12);
      console.log(
        `${String(i + 1).padStart(2)}   | ${userName}(${m.userId}) | ${corpName}(${m.corpId}) | ${(m.embeddingSimilarity * 100).toFixed(1).padStart(5)}%   | ${m.totalScore.toFixed(1).padStart(5)} | ${m.careerKeywordScore.toFixed(0).padStart(2)}`
      );
    });

    // 통계 분석
    console.log('\n' + '═'.repeat(80));
    console.log('📈 [통계 분석]');
    console.log('═'.repeat(80));

    const avgTotal = allMatches.reduce((s, m) => s + m.totalScore, 0) / allMatches.length;
    const avgEmbedding = embeddingMatches.reduce((s, m) => s + m.embeddingSimilarity, 0) / embeddingMatches.length;

    console.log(`\n총 매칭 수: ${allMatches.length}개`);
    console.log(`평균 총점: ${avgTotal.toFixed(1)}점`);
    console.log(`평균 AI 유사도: ${(avgEmbedding * 100).toFixed(1)}%`);

    // 점수 분포
    const scoreRanges = {
      '90점 이상': allMatches.filter(m => m.totalScore >= 90).length,
      '80-89점': allMatches.filter(m => m.totalScore >= 80 && m.totalScore < 90).length,
      '70-79점': allMatches.filter(m => m.totalScore >= 70 && m.totalScore < 80).length,
      '60-69점': allMatches.filter(m => m.totalScore >= 60 && m.totalScore < 70).length,
      '60점 미만': allMatches.filter(m => m.totalScore < 60).length,
    };

    console.log('\n[총점 분포]');
    Object.entries(scoreRanges).forEach(([range, count]) => {
      const percent = (count / allMatches.length * 100).toFixed(1);
      const bar = '█'.repeat(Math.round(percent / 2));
      console.log(`  ${range.padEnd(10)}: ${String(count).padStart(4)}개 (${percent.padStart(5)}%) ${bar}`);
    });

    // AI 유사도 분포
    const simRanges = {
      '60% 이상': embeddingMatches.filter(m => m.embeddingSimilarity >= 0.6).length,
      '50-59%': embeddingMatches.filter(m => m.embeddingSimilarity >= 0.5 && m.embeddingSimilarity < 0.6).length,
      '40-49%': embeddingMatches.filter(m => m.embeddingSimilarity >= 0.4 && m.embeddingSimilarity < 0.5).length,
      '40% 미만': embeddingMatches.filter(m => m.embeddingSimilarity < 0.4).length,
    };

    console.log('\n[AI 유사도 분포]');
    Object.entries(simRanges).forEach(([range, count]) => {
      const percent = (count / embeddingMatches.length * 100).toFixed(1);
      const bar = '█'.repeat(Math.round(percent / 2));
      console.log(`  ${range.padEnd(10)}: ${String(count).padStart(4)}개 (${percent.padStart(5)}%) ${bar}`);
    });

    // 총점과 AI 유사도 상관관계 분석
    console.log('\n[총점 vs AI 유사도 상관관계]');
    const top20ByTotal = allMatches.slice(0, 20);
    const top20ByEmbedding = embeddingMatches.slice(0, 20);

    const overlap = top20ByTotal.filter(t =>
      top20ByEmbedding.some(e => e.userId === t.userId && e.corpId === t.corpId)
    );

    console.log(`  총점 상위 20개 중 AI 유사도 상위 20개에 포함: ${overlap.length}개 (${(overlap.length / 20 * 100).toFixed(0)}%)`);

    // 불일치 사례 분석
    console.log('\n[흥미로운 불일치 사례]');
    console.log('  (총점은 높지만 AI 유사도가 낮은 경우 - 규칙 매칭 우세)');

    const highScoreLowAI = allMatches
      .filter(m => m.totalScore >= 70 && m.embeddingSimilarity < 0.4 && m.embeddingSimilarity > 0)
      .slice(0, 5);

    highScoreLowAI.forEach(m => {
      console.log(`    ${m.userName}(${m.userId}) ↔ ${m.corpName}(${m.corpId}): 총점 ${m.totalScore.toFixed(1)}, AI ${(m.embeddingSimilarity * 100).toFixed(0)}%`);
    });

    console.log('\n  (AI 유사도는 높지만 총점이 낮은 경우 - AI 인사이트 제공)');

    const lowScoreHighAI = embeddingMatches
      .filter(m => m.totalScore < 60 && m.embeddingSimilarity >= 0.5)
      .slice(0, 5);

    lowScoreHighAI.forEach(m => {
      console.log(`    ${m.userName}(${m.userId}) ↔ ${m.corpName}(${m.corpId}): 총점 ${m.totalScore.toFixed(1)}, AI ${(m.embeddingSimilarity * 100).toFixed(0)}%`);
    });

    // 최종 판단
    console.log('\n' + '═'.repeat(80));
    console.log('🎯 [AI 추천 시스템 평가]');
    console.log('═'.repeat(80));

    const avgTopAISim = embeddingMatches.slice(0, 20).reduce((s, m) => s + m.embeddingSimilarity, 0) / 20;
    const avgBottomAISim = embeddingMatches.slice(-20).reduce((s, m) => s + m.embeddingSimilarity, 0) / 20;
    const aiDifferentiation = avgTopAISim - avgBottomAISim;

    console.log(`\n1. AI 유사도 차별화 능력: ${(aiDifferentiation * 100).toFixed(1)}%p 차이`);
    console.log(`   (상위 20개 평균: ${(avgTopAISim * 100).toFixed(1)}%, 하위 20개 평균: ${(avgBottomAISim * 100).toFixed(1)}%)`);

    const correlationWithTotal = overlap.length / 20;
    console.log(`\n2. 규칙 기반과의 일치도: ${(correlationWithTotal * 100).toFixed(0)}%`);
    console.log(`   (총점 상위 20개 중 ${overlap.length}개가 AI 상위 20개에 포함)`);

    console.log('\n3. 종합 판단:');

    if (aiDifferentiation >= 0.15 && correlationWithTotal >= 0.3) {
      console.log('   ✅ AI 임베딩이 의미 있는 차별화를 제공하며 규칙 기반과 적절히 보완됨');
      console.log('   → 추천 시스템에 AI 활용이 적절함');
    } else if (aiDifferentiation >= 0.10) {
      console.log('   ⚠️ AI 임베딩이 일부 차별화를 제공하지만 규칙 기반과 다른 관점 제시');
      console.log('   → AI 가중치 조정 검토 필요');
    } else {
      console.log('   ❌ AI 임베딩의 차별화 효과가 미미함');
      console.log('   → 프로필 텍스트 품질 개선 또는 임베딩 모델 변경 검토');
    }

    await pool.end();

  } catch (err) {
    console.error('Error:', err);
    await pool.end();
    process.exit(1);
  }
}

main();
