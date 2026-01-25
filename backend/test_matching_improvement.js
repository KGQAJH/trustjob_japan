// test_matching_improvement.js - 매칭 점수 시스템 개선 테스트
require('dotenv').config();
const pool = require('./db');
const matchingUtils = require('./matching_utils_v3');

const USER_ID = 152;
const CORP_ID = 59;

// ============================================
// 개선된 매칭 기능들
// ============================================

/**
 * 1. 상호 관심 보너스 계산
 * - 서로 좋아요: +15점
 * - 한쪽만 좋아요: +8점
 *
 * 사용 테이블:
 * - favorites: 유저가 기업을 좋아요 (user_id, corp_id)
 * - favorites_corp: 기업이 유저를 좋아요 (corp_id, user_id)
 */
async function calculateMutualInterestBonus(userId, corpId) {
  try {
    // 유저가 기업을 좋아요 했는지 (favorites 테이블)
    const [userLiked] = await pool.query(
      `SELECT id, created_at FROM favorites WHERE user_id = ? AND corp_id = ?`,
      [userId, corpId]
    );

    // 기업이 유저를 좋아요 했는지 (favorites_corp 테이블)
    const [corpLiked] = await pool.query(
      `SELECT id, created_at FROM favorites_corp WHERE corp_id = ? AND user_id = ?`,
      [corpId, userId]
    );

    const userLikedCorp = userLiked.length > 0;
    const corpLikedUser = corpLiked.length > 0;

    let bonus = 0;
    let reason = '';

    if (userLikedCorp && corpLikedUser) {
      bonus = 15;
      reason = '상호 좋아요 (매칭!)';
    } else if (userLikedCorp) {
      bonus = 8;
      reason = '유저가 기업에 관심';
    } else if (corpLikedUser) {
      bonus = 8;
      reason = '기업이 유저에 관심';
    }

    return {
      bonus,
      reason,
      userLikedCorp,
      corpLikedUser,
      userLikedAt: userLiked[0]?.created_at || null,
      corpLikedAt: corpLiked[0]?.created_at || null
    };
  } catch (e) {
    console.error('[MutualInterest] 오류:', e.message);
    return { bonus: 0, reason: '조회 실패', userLikedCorp: false, corpLikedUser: false };
  }
}

/**
 * 2. 경력-직무 키워드 매칭 보너스
 * 유저의 경력 텍스트에서 키워드 추출 → 기업 요구직종과 매칭
 */
function extractKeywordsFromText(text) {
  if (!text) return [];
  const keywords = text.toLowerCase()
    .replace(/[.,;:!?()]/g, ' ')
    .split(/\s+/)
    .filter(k => k.length > 1);
  return [...new Set(keywords)];
}

async function calculateCareerKeywordBonus(userId, corpJobs) {
  try {
    const [careers] = await pool.query(
      `SELECT company, task, duration FROM user_career WHERE user_id = ?`,
      [userId]
    );

    if (careers.length === 0) {
      return { bonus: 0, reason: '경력 없음', matchedKeywords: [] };
    }

    // 경력에서 키워드 추출
    const careerKeywords = [];
    careers.forEach(c => {
      if (c.company) careerKeywords.push(...extractKeywordsFromText(c.company));
      if (c.task) careerKeywords.push(...extractKeywordsFromText(c.task));
    });
    const uniqueCareerKeywords = [...new Set(careerKeywords)];

    // 기업 요구직종과 매칭
    const corpJobArr = matchingUtils.toStringArray(corpJobs).map(j => j.toLowerCase());
    const matchedKeywords = [];

    for (const keyword of uniqueCareerKeywords) {
      for (const corpJob of corpJobArr) {
        if (corpJob.includes(keyword) || keyword.includes(corpJob.split(' ').pop())) {
          matchedKeywords.push(keyword);
          break;
        }
      }
    }

    // 매칭된 키워드 수에 따른 보너스 (최대 10점)
    const bonus = Math.min(matchedKeywords.length * 3, 10);

    return {
      bonus,
      reason: matchedKeywords.length > 0 ? `경력 키워드 ${matchedKeywords.length}개 매칭` : '매칭 키워드 없음',
      matchedKeywords,
      totalCareerKeywords: uniqueCareerKeywords.length,
      careers: careers.map(c => ({ company: c.company, task: c.task }))
    };
  } catch (e) {
    console.error('[CareerKeyword] 오류:', e.message);
    return { bonus: 0, reason: '조회 실패', matchedKeywords: [] };
  }
}

/**
 * 3. 자기소개 키워드 분석 보너스
 * 유저 자기소개 ↔ 기업 요구사항 키워드 매칭
 */
async function calculateSelfIntroBonus(userId, corpId) {
  try {
    const [userKeywords] = await pool.query(
      `SELECT self_intro, self_intro2, self_intro3, job_experience FROM user_keywords WHERE user_id = ?`,
      [userId]
    );

    const [corpKeywords] = await pool.query(
      `SELECT self_intro, self_intro2, self_intro3, job_experience FROM corp_keywords WHERE corp_id = ?`,
      [corpId]
    );

    if (!userKeywords[0] || !corpKeywords[0]) {
      return { bonus: 0, reason: '키워드 데이터 없음', matchedKeywords: [] };
    }

    // 유저 자기소개에서 키워드 추출
    const userIntro = [
      userKeywords[0].self_intro,
      userKeywords[0].self_intro2,
      userKeywords[0].self_intro3,
      userKeywords[0].job_experience
    ].filter(Boolean).join(' ');

    const userIntroKeywords = extractKeywordsFromText(userIntro);

    // 기업 요구사항 키워드 추출
    const corpIntro = [
      corpKeywords[0].self_intro,
      corpKeywords[0].self_intro2,
      corpKeywords[0].self_intro3,
      corpKeywords[0].job_experience
    ].filter(Boolean).join(' ');

    const corpIntroKeywords = extractKeywordsFromText(corpIntro);

    // 매칭
    const matchedKeywords = userIntroKeywords.filter(k =>
      corpIntroKeywords.some(ck => ck.includes(k) || k.includes(ck))
    );

    const bonus = Math.min(matchedKeywords.length * 2, 8);

    return {
      bonus,
      reason: matchedKeywords.length > 0 ? `자기소개 키워드 ${matchedKeywords.length}개 매칭` : '매칭 키워드 없음',
      matchedKeywords,
      userKeywordCount: userIntroKeywords.length,
      corpKeywordCount: corpIntroKeywords.length
    };
  } catch (e) {
    console.error('[SelfIntro] 오류:', e.message);
    return { bonus: 0, reason: '조회 실패', matchedKeywords: [] };
  }
}

/**
 * 4. 활동 보너스
 * - 최근 활동: +3점 (updated_at 기준 7일 이내)
 * - 프로필 완성도: +5점
 */
async function calculateActivityBonus(userId) {
  try {
    const [user] = await pool.query(
      `SELECT updated_at, created_at FROM users WHERE id = ?`,
      [userId]
    );

    if (!user[0]) {
      return { bonus: 0, reason: '유저 없음', details: {} };
    }

    let bonus = 0;
    const details = {};

    // 최근 활동 (7일 이내) - updated_at 사용
    if (user[0].updated_at) {
      const daysSinceUpdate = (Date.now() - new Date(user[0].updated_at).getTime()) / (1000 * 60 * 60 * 24);
      details.daysSinceUpdate = Math.floor(daysSinceUpdate);
      if (daysSinceUpdate <= 7) {
        bonus += 3;
        details.recentActivity = true;
      }
    }

    // 프로필 완성도 체크
    const [keywords] = await pool.query(
      `SELECT mbti, self_intro, job_experience FROM user_keywords WHERE user_id = ?`,
      [userId]
    );

    const [prefs] = await pool.query(
      `SELECT jobs, locations, pay FROM job_preferences WHERE user_id = ?`,
      [userId]
    );

    let profileScore = 0;
    if (keywords[0]?.mbti) profileScore++;
    if (keywords[0]?.self_intro) profileScore++;
    if (keywords[0]?.job_experience) profileScore++;
    if (prefs[0]?.jobs) profileScore++;
    if (prefs[0]?.locations) profileScore++;

    if (profileScore >= 4) {
      bonus += 5;
      details.profileComplete = true;
    } else if (profileScore >= 2) {
      bonus += 2;
      details.profilePartial = true;
    }

    details.profileFields = profileScore;

    return {
      bonus,
      reason: bonus > 0 ? `활동 보너스 (최근활동+프로필)` : '활동 보너스 없음',
      details
    };
  } catch (e) {
    console.error('[Activity] 오류:', e.message);
    return { bonus: 0, reason: '조회 실패', details: {} };
  }
}

/**
 * 5. 중복 노출 패널티
 * - 이미 본 카드: -10점
 * - 스킵한 카드: -20점
 */
async function calculateExposurePenalty(userId, corpId) {
  try {
    // 유저가 기업 카드를 본 기록
    const [views] = await pool.query(
      `SELECT status FROM user_card_views WHERE user_id = ? AND corp_id = ?`,
      [userId, corpId]
    );

    if (views.length === 0) {
      return { penalty: 0, reason: '첫 노출', viewed: false, skipped: false };
    }

    const view = views[0];
    let penalty = 0;
    let reason = '';

    if (view.status === 'skipped' || view.status === 'dislike') {
      penalty = -20;
      reason = '이전에 스킵/싫어요';
    } else {
      penalty = -10;
      reason = '이전에 조회함';
    }

    return { penalty, reason, viewed: true, skipped: view.status === 'skipped' };
  } catch (e) {
    // 테이블이 없을 수 있음
    return { penalty: 0, reason: '조회 실패 (테이블 없음?)', viewed: false, skipped: false };
  }
}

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
    console.log("매칭 점수 시스템 개선 테스트");
    console.log(`User ID: ${USER_ID} / Company ID: ${CORP_ID}`);
    console.log("=".repeat(80));

    // 데이터 조회
    const userData = await fetchUserData(USER_ID);
    const corpData = await fetchCorpData(CORP_ID);

    console.log(`\n유저: ${userData.name || userData.id}`);
    console.log(`기업: ${corpData.business_name || corpData.id}`);

    // ============================================
    // 1. 기존 점수 계산 (v3.0)
    // ============================================
    console.log("\n" + "─".repeat(80));
    console.log("📊 [기존 v3.0 점수 계산]");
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
      careers: userData.careers,  // 경력 배열 [{company, task, duration}, ...]
      self_intro: userData.keywords?.self_intro,  // 자기소개 텍스트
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
      self_intro: corpData.keywords?.self_intro,  // 기업 자기소개/요구사항 텍스트
    };

    const originalScore = matchingUtils.computeWeightedMatchScore(userForMatching, corpForMatching, 0);

    console.log(`\n기존 총점: ${originalScore.total}점`);
    console.log(`  - 기본 가중치 점수: ${originalScore.weightedBase}점`);
    console.log(`  - 생활습관 보너스: ${originalScore.lifestyleBonus}점`);

    // ============================================
    // 2. 개선된 보너스/패널티 계산
    // ============================================
    console.log("\n" + "─".repeat(80));
    console.log("🚀 [개선된 점수 요소 계산]");
    console.log("─".repeat(80));

    // 2-1. 상호 관심 보너스
    const mutualInterest = await calculateMutualInterestBonus(USER_ID, CORP_ID);
    console.log(`\n1. 상호 관심 보너스: +${mutualInterest.bonus}점`);
    console.log(`   - 유저→기업 좋아요: ${mutualInterest.userLikedCorp ? 'O' : 'X'}${mutualInterest.userLikedAt ? ' (' + new Date(mutualInterest.userLikedAt).toLocaleDateString() + ')' : ''}`);
    console.log(`   - 기업→유저 좋아요: ${mutualInterest.corpLikedUser ? 'O' : 'X'}${mutualInterest.corpLikedAt ? ' (' + new Date(mutualInterest.corpLikedAt).toLocaleDateString() + ')' : ''}`);
    console.log(`   - 사유: ${mutualInterest.reason}`);

    // 2-2. 경력-직무 키워드 매칭
    const careerKeyword = await calculateCareerKeywordBonus(USER_ID, corpData.target?.jobs);
    console.log(`\n2. 경력-직무 키워드 보너스: +${careerKeyword.bonus}점`);
    console.log(`   - 경력 키워드 수: ${careerKeyword.totalCareerKeywords || 0}개`);
    console.log(`   - 매칭된 키워드: ${careerKeyword.matchedKeywords.join(', ') || '없음'}`);
    if (careerKeyword.careers?.length > 0) {
      careerKeyword.careers.forEach((c, i) => {
        console.log(`   - 경력${i+1}: ${c.company} (${c.task})`);
      });
    }

    // 2-3. 자기소개 키워드 분석
    const selfIntro = await calculateSelfIntroBonus(USER_ID, CORP_ID);
    console.log(`\n3. 자기소개 키워드 보너스: +${selfIntro.bonus}점`);
    console.log(`   - 유저 키워드 수: ${selfIntro.userKeywordCount || 0}개`);
    console.log(`   - 기업 키워드 수: ${selfIntro.corpKeywordCount || 0}개`);
    console.log(`   - 매칭된 키워드: ${selfIntro.matchedKeywords?.join(', ') || '없음'}`);

    // 2-4. 활동 보너스
    const activity = await calculateActivityBonus(USER_ID);
    console.log(`\n4. 활동 보너스: +${activity.bonus}점`);
    console.log(`   - 최근 활동: ${activity.details.recentActivity ? `O (${activity.details.daysSinceUpdate}일 전)` : `X (${activity.details.daysSinceUpdate || '?'}일 전)`}`);
    console.log(`   - 프로필 완성도: ${activity.details.profileFields || 0}/5 필드`);

    // 2-5. 중복 노출 패널티
    const exposure = await calculateExposurePenalty(USER_ID, CORP_ID);
    console.log(`\n5. 중복 노출 패널티: ${exposure.penalty}점`);
    console.log(`   - 이전 조회: ${exposure.viewed ? 'O' : 'X'}`);
    console.log(`   - 스킵 여부: ${exposure.skipped ? 'O' : 'X'}`);

    // ============================================
    // 3. 개선된 총점 계산
    // ============================================
    const improvedBonus =
      mutualInterest.bonus +
      careerKeyword.bonus +
      selfIntro.bonus +
      activity.bonus +
      exposure.penalty;

    const improvedTotal = originalScore.total + improvedBonus;

    console.log("\n" + "═".repeat(80));
    console.log("📈 [점수 비교 요약]");
    console.log("═".repeat(80));

    console.log(`\n┌─────────────────────────────────────────┐`);
    console.log(`│  기존 v3.0 점수:     ${originalScore.total.toFixed(1).padStart(6)}점           │`);
    console.log(`├─────────────────────────────────────────┤`);
    console.log(`│  + 상호 관심:        ${('+' + mutualInterest.bonus).padStart(6)}점           │`);
    console.log(`│  + 경력 키워드:      ${('+' + careerKeyword.bonus).padStart(6)}점           │`);
    console.log(`│  + 자기소개 키워드:  ${('+' + selfIntro.bonus).padStart(6)}점           │`);
    console.log(`│  + 활동 보너스:      ${('+' + activity.bonus).padStart(6)}점           │`);
    console.log(`│  + 노출 패널티:      ${(exposure.penalty >= 0 ? '+' : '') + exposure.penalty}점`.padEnd(42) + `│`);
    console.log(`├─────────────────────────────────────────┤`);
    console.log(`│  개선된 총점:        ${improvedTotal.toFixed(1).padStart(6)}점           │`);
    console.log(`│  점수 변화:          ${(improvedBonus >= 0 ? '+' : '') + improvedBonus.toFixed(1).padStart(5)}점           │`);
    console.log(`└─────────────────────────────────────────┘`);

    // 개선 효과 분석
    console.log("\n📝 [개선 효과 분석]");

    if (improvedBonus > 0) {
      console.log(`\n✅ 점수가 ${improvedBonus}점 상승했습니다.`);

      const improvements = [];
      if (mutualInterest.bonus > 0) improvements.push(`상호 관심 (+${mutualInterest.bonus})`);
      if (careerKeyword.bonus > 0) improvements.push(`경력 매칭 (+${careerKeyword.bonus})`);
      if (selfIntro.bonus > 0) improvements.push(`자기소개 매칭 (+${selfIntro.bonus})`);
      if (activity.bonus > 0) improvements.push(`활동 보너스 (+${activity.bonus})`);

      console.log(`   기여 요소: ${improvements.join(', ')}`);
    } else if (improvedBonus < 0) {
      console.log(`\n⚠️ 점수가 ${Math.abs(improvedBonus)}점 하락했습니다.`);
      console.log(`   원인: ${exposure.reason}`);
    } else {
      console.log(`\n➡️ 점수 변화 없음`);
    }

    // 추천 순위 변화 예측
    const rankChange = improvedBonus >= 10 ? '상위권 상승 예상' :
                       improvedBonus >= 5 ? '소폭 순위 상승' :
                       improvedBonus <= -10 ? '순위 하락 가능' :
                       '순위 변화 미미';

    console.log(`\n🎯 추천 순위 영향: ${rankChange}`);

    await pool.end();

  } catch (err) {
    console.error("Error:", err);
    await pool.end();
    process.exit(1);
  }
}

main();
