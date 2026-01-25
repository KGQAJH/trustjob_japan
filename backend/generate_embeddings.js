/**
 * generate_embeddings.js - 기존 프로필 임베딩 생성
 *
 * 실행: node generate_embeddings.js
 */

require('dotenv').config();
const pool = require('./db');
const {
  getTextHash,
  createEmbedding,
  buildUserProfileText,
  buildCorpProfileText,
} = require('./embedding_utils');

// 테이블 생성
async function ensureTable() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS profile_embeddings (
      id INT AUTO_INCREMENT PRIMARY KEY,
      profile_type ENUM('user', 'corp') NOT NULL,
      profile_id INT NOT NULL,
      embedding JSON NOT NULL,
      text_hash VARCHAR(64) NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
      UNIQUE KEY unique_profile (profile_type, profile_id),
      INDEX idx_profile_type (profile_type)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  `);
  console.log('[DB] profile_embeddings 테이블 확인 완료');
}

// 유저 임베딩 생성
async function generateUserEmbeddings() {
  console.log('\n[User] 유저 프로필 임베딩 시작...');

  // 유저 데이터 조회
  const [users] = await pool.query(`
    SELECT
      u.id,
      u.name,
      uk.self_intro,
      uk.self_intro2,
      uk.self_intro3,
      uk.job_experience,
      uk.specialty,
      jp.jobs
    FROM users u
    LEFT JOIN user_keywords uk ON u.id = uk.user_id
    LEFT JOIN job_preferences jp ON u.id = jp.user_id
    WHERE uk.self_intro IS NOT NULL OR jp.jobs IS NOT NULL
  `);

  console.log(`[User] 대상 유저: ${users.length}명`);

  let created = 0;
  let skipped = 0;
  let failed = 0;

  for (const user of users) {
    // 경력 조회
    const [careers] = await pool.query(
      'SELECT company, task FROM user_career WHERE user_id = ?',
      [user.id]
    );

    const profileText = buildUserProfileText({
      ...user,
      careers,
    });

    if (!profileText) {
      skipped++;
      continue;
    }

    const textHash = getTextHash(profileText);

    // 기존 임베딩 확인
    const [existing] = await pool.query(
      'SELECT text_hash FROM profile_embeddings WHERE profile_type = ? AND profile_id = ?',
      ['user', user.id]
    );

    if (existing.length > 0 && existing[0].text_hash === textHash) {
      skipped++;
      continue;
    }

    // 임베딩 생성
    const embedding = await createEmbedding(profileText);
    if (!embedding) {
      failed++;
      continue;
    }

    // 저장
    await pool.query(`
      INSERT INTO profile_embeddings (profile_type, profile_id, embedding, text_hash)
      VALUES ('user', ?, ?, ?)
      ON DUPLICATE KEY UPDATE embedding = VALUES(embedding), text_hash = VALUES(text_hash)
    `, [user.id, JSON.stringify(embedding), textHash]);

    created++;
    console.log(`  [User ${user.id}] ${user.name || 'N/A'} - 임베딩 생성 완료`);

    // API 레이트 리밋 방지
    await new Promise(r => setTimeout(r, 100));
  }

  console.log(`[User] 완료 - 생성: ${created}, 스킵: ${skipped}, 실패: ${failed}`);
  return { created, skipped, failed };
}

// 기업 임베딩 생성
async function generateCorpEmbeddings() {
  console.log('\n[Corp] 기업 프로필 임베딩 시작...');

  // 기업 데이터 조회
  const [corps] = await pool.query(`
    SELECT
      c.id,
      c.business_name,
      ci.corp_introduce,
      ci.corp_different,
      ck.self_intro,
      ck.self_intro2,
      ck.self_intro3,
      ck.job_experience,
      ct.jobs
    FROM company c
    LEFT JOIN corp_intro ci ON c.id = ci.corp_id
    LEFT JOIN corp_keywords ck ON c.id = ck.corp_id
    LEFT JOIN corp_target ct ON c.id = ct.corp_id
    WHERE ci.corp_introduce IS NOT NULL OR ct.jobs IS NOT NULL
  `);

  console.log(`[Corp] 대상 기업: ${corps.length}개`);

  let created = 0;
  let skipped = 0;
  let failed = 0;

  for (const corp of corps) {
    const profileText = buildCorpProfileText(corp);

    if (!profileText) {
      skipped++;
      continue;
    }

    const textHash = getTextHash(profileText);

    // 기존 임베딩 확인
    const [existing] = await pool.query(
      'SELECT text_hash FROM profile_embeddings WHERE profile_type = ? AND profile_id = ?',
      ['corp', corp.id]
    );

    if (existing.length > 0 && existing[0].text_hash === textHash) {
      skipped++;
      continue;
    }

    // 임베딩 생성
    const embedding = await createEmbedding(profileText);
    if (!embedding) {
      failed++;
      continue;
    }

    // 저장
    await pool.query(`
      INSERT INTO profile_embeddings (profile_type, profile_id, embedding, text_hash)
      VALUES ('corp', ?, ?, ?)
      ON DUPLICATE KEY UPDATE embedding = VALUES(embedding), text_hash = VALUES(text_hash)
    `, [corp.id, JSON.stringify(embedding), textHash]);

    created++;
    console.log(`  [Corp ${corp.id}] ${corp.business_name || 'N/A'} - 임베딩 생성 완료`);

    // API 레이트 리밋 방지
    await new Promise(r => setTimeout(r, 100));
  }

  console.log(`[Corp] 완료 - 생성: ${created}, 스킵: ${skipped}, 실패: ${failed}`);
  return { created, skipped, failed };
}

// 메인
async function main() {
  console.log('='.repeat(60));
  console.log('프로필 임베딩 생성 시작');
  console.log('모델: text-embedding-3-small (1536차원)');
  console.log('='.repeat(60));

  try {
    await ensureTable();

    const userResult = await generateUserEmbeddings();
    const corpResult = await generateCorpEmbeddings();

    console.log('\n' + '='.repeat(60));
    console.log('임베딩 생성 완료');
    console.log('='.repeat(60));
    console.log(`유저: 생성 ${userResult.created}, 스킵 ${userResult.skipped}, 실패 ${userResult.failed}`);
    console.log(`기업: 생성 ${corpResult.created}, 스킵 ${corpResult.skipped}, 실패 ${corpResult.failed}`);

    // 토큰 사용량 추정
    const totalCreated = userResult.created + corpResult.created;
    const estimatedTokens = totalCreated * 150; // 평균 150토큰/프로필
    const estimatedCost = (estimatedTokens / 1000) * 0.00002;
    console.log(`\n예상 비용: $${estimatedCost.toFixed(6)} (약 ${Math.round(estimatedCost * 1400)}원)`);

  } catch (error) {
    console.error('오류:', error);
  } finally {
    await pool.end();
  }
}

main();
