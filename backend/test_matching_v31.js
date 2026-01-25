// test_matching_v31.js - 매칭 점수 시스템 v3.1 테스트
require('dotenv').config();
const pool = require('./db');
const matchingUtils = require('./matching_utils_v3');

const USER_ID = 152;
const CORP_ID = 59;

// ============================================
// 데이터 조회
// ============================================
async function fetchUserData(userId) {
  const [user] = await pool.query(`SELECT * FROM users WHERE id = ?`, [userId]);
  const [keywords] = await pool.query(`SELECT * FROM user_keywords WHERE user_id = ?`, [userId]);
  const [prefs] = await pool.query(`SELECT * FROM job_preferences WHERE user_id = ?`, [userId]);
  const [careers] = await pool.query(`SELECT * FROM user_career WHERE user_id = ?`, [userId]);

  return {
    ...user[0],
    keywords: keywords[0] || {},
    prefs: prefs[0] || {},
    careers
  };
}

async function fetchCorpData(corpId) {
  const [corp] = await pool.query(`SELECT * FROM company WHERE id = ?`, [corpId]);
  const [target] = await pool.query(`SELECT * FROM corp_target WHERE corp_id = ?`, [corpId]);
  const [keywords] = await pool.query(`SELECT * FROM corp_keywords WHERE corp_id = ?`, [corpId]);
  const [intro] = await pool.query(`SELECT * FROM corp_intro WHERE corp_id = ?`, [corpId]);

  return {
    ...corp[0],
    target: target[0] || {},
    keywords: keywords[0] || {},
    intro: intro[0] || {}
  };
}

// ============================================
// 메인 테스트
// ============================================
async function main() {
  try {
    console.log("=".repeat(80));
    console.log("매칭 점수 시스템 v3.1 테스트");
    console.log(`User ID: ${USER_ID} / Company ID: ${CORP_ID}`);
    console.log("=".repeat(80));

    // 데이터 조회
    const userData = await fetchUserData(USER_ID);
    const corpData = await fetchCorpData(CORP_ID);

    console.log(`\n유저: ${userData.name || userData.id}`);
    console.log(`기업: ${corpData.business_name || corpData.id}`);

    // 유저 경력 정보 출력
    console.log("\n[유저 경력 정보]");
    if (userData.careers?.length > 0) {
      userData.careers.forEach((c, i) => {
        console.log(`  경력${i+1}: ${c.company} - ${c.task}`);
      });
    } else {
      console.log("  경력 없음");
    }

    // 기업 모집 직종 출력
    console.log("\n[기업 모집 직종]");
    console.log(`  ${corpData.target?.jobs || '없음'}`);

    // 자기소개 정보 출력
    console.log("\n[자기소개 정보]");
    console.log(`  유저: ${(userData.keywords?.self_intro || '없음').substring(0, 50)}...`);
    console.log(`  기업: ${(corpData.keywords?.self_intro || '없음').substring(0, 50)}...`);

    // ============================================
    // v3.1 점수 계산
    // ============================================
    console.log("\n" + "─".repeat(80));
    console.log("📊 [v3.1 매칭 점수 계산]");
    console.log("─".repeat(80));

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
      nationality: userData.nationality,
      education_level: userData.education_level,
      // v3.1 신규
      careers: userData.careers,
      self_intro: userData.keywords?.self_intro,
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
      target_nationality: corpData.target?.nationality,
      education_requirement: corpData.target?.education,
      // v3.1 신규
      self_intro: corpData.keywords?.self_intro,
    };

    const score = matchingUtils.computeWeightedMatchScore(userForMatching, corpForMatching, 0);

    // 결과 요약
    console.log("\n" + "═".repeat(80));
    console.log("📈 [점수 요약]");
    console.log("═".repeat(80));

    console.log(`\n┌─────────────────────────────────────────┐`);
    console.log(`│  v3.1 총점:          ${score.total.toFixed(1).padStart(6)}점           │`);
    console.log(`├─────────────────────────────────────────┤`);
    console.log(`│  기본 가중치 점수:   ${score.weightedBase.toFixed(1).padStart(6)}점           │`);
    console.log(`│  생활습관 보너스:    ${('+' + score.lifestyleBonus).padStart(6)}점           │`);
    console.log(`└─────────────────────────────────────────┘`);

    // 세부 점수
    console.log("\n[세부 점수 (0~10점)]");
    const detail = score.detail;
    console.log(`  지역:         ${detail.location}점 (가중치 18%)`);
    console.log(`  직종:         ${detail.job}점 (가중치 18%)`);
    console.log(`  급여:         ${detail.salary}점 (가중치 12%)`);
    console.log(`  나이:         ${detail.age}점 (가중치 7%)`);
    console.log(`  근무형태:     ${detail.workType}점 (가중치 8%)`);
    console.log(`  경력(연차):   ${detail.career}점 (가중치 8%)`);
    console.log(`  근무기간:     ${detail.period}점 (가중치 5%)`);
    console.log(`  MBTI:         ${detail.mbti}점 (가중치 3%)`);
    console.log(`  어필:         ${detail.appeal}점 (가중치 2%)`);
    console.log(`  직무경험:     ${detail.jobExp}점 (가중치 3%)`);
    console.log(`  성별:         ${detail.gender}점 (가중치 1%)`);
    console.log("  ─────────────────────────────────");
    console.log(`  🆕 경력키워드: ${detail.careerKeyword}점 (가중치 10%)`);
    console.log(`  🆕 자기소개:   ${detail.selfIntroKeyword}점 (가중치 5%)`);

    await pool.end();

  } catch (err) {
    console.error("Error:", err);
    await pool.end();
    process.exit(1);
  }
}

main();
