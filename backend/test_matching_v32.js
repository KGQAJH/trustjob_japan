/**
 * test_matching_v32.js - 매칭 점수 시스템 v3.2 테스트 (AI 임베딩 포함)
 */

require('dotenv').config();
const pool = require('./db');
const matchingUtils = require('./matching_utils_v3');

const USER_ID = 152;
const CORP_ID = 59;

// ============================================
// 데이터 조회 (임베딩 포함)
// ============================================
async function fetchUserData(userId) {
  const [user] = await pool.query(`SELECT * FROM users WHERE id = ?`, [userId]);
  const [keywords] = await pool.query(`SELECT * FROM user_keywords WHERE user_id = ?`, [userId]);
  const [prefs] = await pool.query(`SELECT * FROM job_preferences WHERE user_id = ?`, [userId]);
  const [careers] = await pool.query(`SELECT * FROM user_career WHERE user_id = ?`, [userId]);

  // 임베딩 조회
  const [embedding] = await pool.query(
    `SELECT embedding FROM profile_embeddings WHERE profile_type = 'user' AND profile_id = ?`,
    [userId]
  );

  return {
    ...user[0],
    keywords: keywords[0] || {},
    prefs: prefs[0] || {},
    careers,
    embedding: embedding[0]?.embedding || null,  // MySQL JSON은 이미 배열로 반환
  };
}

async function fetchCorpData(corpId) {
  const [corp] = await pool.query(`SELECT * FROM company WHERE id = ?`, [corpId]);
  const [target] = await pool.query(`SELECT * FROM corp_target WHERE corp_id = ?`, [corpId]);
  const [keywords] = await pool.query(`SELECT * FROM corp_keywords WHERE corp_id = ?`, [corpId]);
  const [intro] = await pool.query(`SELECT * FROM corp_intro WHERE corp_id = ?`, [corpId]);

  // 임베딩 조회
  const [embedding] = await pool.query(
    `SELECT embedding FROM profile_embeddings WHERE profile_type = 'corp' AND profile_id = ?`,
    [corpId]
  );

  return {
    ...corp[0],
    target: target[0] || {},
    keywords: keywords[0] || {},
    intro: intro[0] || {},
    embedding: embedding[0]?.embedding || null,  // MySQL JSON은 이미 배열로 반환
  };
}

// ============================================
// 메인 테스트
// ============================================
async function main() {
  try {
    console.log("=".repeat(70));
    console.log("매칭 점수 시스템 v3.2 테스트 (AI 임베딩 포함)");
    console.log(`User ID: ${USER_ID} / Company ID: ${CORP_ID}`);
    console.log("=".repeat(70));

    // 데이터 조회
    const userData = await fetchUserData(USER_ID);
    const corpData = await fetchCorpData(CORP_ID);

    console.log(`\n유저: ${userData.name || userData.id}`);
    console.log(`기업: ${corpData.business_name || corpData.id}`);
    console.log(`유저 임베딩: ${userData.embedding ? '있음 (' + userData.embedding.length + '차원)' : '없음'}`);
    console.log(`기업 임베딩: ${corpData.embedding ? '있음 (' + corpData.embedding.length + '차원)' : '없음'}`);

    // ============================================
    // v3.2 점수 계산
    // ============================================
    console.log("\n" + "─".repeat(70));
    console.log("📊 [v3.2 매칭 점수 계산]");
    console.log("─".repeat(70));

    const userForMatching = {
      userLocations: userData.prefs?.locations,
      selectedJobs: userData.prefs?.jobs,
      pay: userData.prefs?.pay,
      birthdate: userData.birthdate,
      work_types: userData.prefs?.work_types,
      careerCount: userData.careers?.length || 0,
      period: userData.prefs?.period,
      mbti: userData.keywords?.mbti,
      appeal: userData.keywords?.appeal_status,
      job_experience: userData.keywords?.job_experience,
      gender: userData.gender,
      // v3.1
      careers: userData.careers,
      self_intro: userData.keywords?.self_intro,
      // v3.2
      embedding: userData.embedding,
    };

    const corpForMatching = {
      corpLocations: corpData.target?.locations,
      selectedJobs: corpData.target?.jobs,
      pay: corpData.target?.pay,
      target_age: corpData.target?.age,
      work_types: corpData.target?.work_types,
      career_pref: corpData.target?.career,
      period: corpData.target?.period,
      mbti: corpData.keywords?.mbti,
      appeal: corpData.keywords?.appeal_status,
      job_experience: corpData.keywords?.job_experience,
      target_gender: corpData.target?.gender,
      // v3.1
      self_intro: corpData.keywords?.self_intro,
      // v3.2
      embedding: corpData.embedding,
    };

    const score = matchingUtils.computeWeightedMatchScore(userForMatching, corpForMatching, 0);

    // 결과 요약
    console.log("\n" + "═".repeat(70));
    console.log("📈 [점수 요약]");
    console.log("═".repeat(70));

    console.log(`\n┌───────────────────────────────────────────────┐`);
    console.log(`│  v3.2 총점:              ${score.total.toFixed(1).padStart(6)}점             │`);
    console.log(`├───────────────────────────────────────────────┤`);
    console.log(`│  기본 가중치 점수:       ${score.weightedBase.toFixed(1).padStart(6)}점             │`);
    console.log(`│  생활습관 보너스:        ${('+' + score.lifestyleBonus).padStart(6)}점             │`);
    console.log(`└───────────────────────────────────────────────┘`);

    // 세부 점수
    console.log("\n[세부 점수 (0~10점)]");
    const detail = score.detail;
    console.log(`  지역:          ${detail.location}점 (16%)`);
    console.log(`  직종:          ${detail.job}점 (16%)`);
    console.log(`  급여:          ${detail.salary}점 (11%)`);
    console.log(`  나이:          ${detail.age}점 (7%)`);
    console.log(`  근무형태:      ${detail.workType}점 (7%)`);
    console.log(`  경력(연차):    ${detail.career}점 (6%)`);
    console.log(`  근무기간:      ${detail.period}점 (5%)`);
    console.log(`  MBTI:          ${detail.mbti}점 (2%)`);
    console.log(`  어필:          ${detail.appeal}점 (2%)`);
    console.log(`  직무경험:      ${detail.jobExp}점 (2%)`);
    console.log(`  성별:          ${detail.gender}점 (1%)`);
    console.log("  ───────────────────────────────────");
    console.log(`  📝 경력키워드:  ${detail.careerKeyword}점 (10%)`);
    console.log(`  📝 자기소개:    ${detail.selfIntroKeyword}점 (5%)`);
    console.log(`  🤖 AI유사도:    ${detail.embeddingSimilarity}점 (10%)`);

    // AI 기여도 분석
    console.log("\n" + "─".repeat(70));
    console.log("🤖 [AI 기여도 분석]");
    console.log("─".repeat(70));

    const aiContribution =
      detail.careerKeyword * 0.10 +
      detail.selfIntroKeyword * 0.05 +
      detail.embeddingSimilarity * 0.10;

    const ruleContribution =
      detail.location * 0.16 +
      detail.job * 0.16 +
      detail.salary * 0.11 +
      detail.age * 0.07 +
      detail.workType * 0.07 +
      detail.career * 0.06 +
      detail.period * 0.05 +
      detail.mbti * 0.02 +
      detail.appeal * 0.02 +
      detail.jobExp * 0.02 +
      detail.gender * 0.01;

    const totalContribution = aiContribution + ruleContribution;
    const aiPercent = (aiContribution / totalContribution * 100).toFixed(1);

    console.log(`\n  규칙 기반 점수: ${(ruleContribution * 10).toFixed(1)}점 (${(100 - parseFloat(aiPercent)).toFixed(1)}%)`);
    console.log(`  AI 기반 점수:   ${(aiContribution * 10).toFixed(1)}점 (${aiPercent}%)`);
    console.log(`\n  → AI가 전체 점수의 ${aiPercent}%를 기여`);

    await pool.end();

  } catch (err) {
    console.error("Error:", err);
    await pool.end();
    process.exit(1);
  }
}

main();
