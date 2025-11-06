// proof_ok 값 확인 스크립트
require('dotenv').config();
const db = require('./db');

async function checkProofOk() {
  try {
    console.log('🔍 Company 테이블의 proof_ok 값 확인 중...\n');

    const [rows] = await db.query(`
      SELECT id, username, business_name, proof_ok
      FROM company
      ORDER BY created_at DESC
      LIMIT 20
    `);

    console.log('최근 20개 회사 계정의 proof_ok 값:');
    console.log('=====================================');
    rows.forEach(row => {
      console.log(`ID: ${row.id}, 사용자명: ${row.username}, 회사명: ${row.business_name}, proof_ok: ${row.proof_ok}`);
    });
    console.log('=====================================\n');

    const [stats] = await db.query(`
      SELECT
        COUNT(*) as total,
        SUM(CASE WHEN proof_ok IS NULL THEN 1 ELSE 0 END) as null_count,
        SUM(CASE WHEN proof_ok = 0 THEN 1 ELSE 0 END) as zero_count,
        SUM(CASE WHEN proof_ok = 2 THEN 1 ELSE 0 END) as two_count,
        SUM(CASE WHEN proof_ok = 3 THEN 1 ELSE 0 END) as three_count
      FROM company
    `);

    console.log('통계:');
    console.log(`전체 회사: ${stats[0].total}개`);
    console.log(`proof_ok = NULL: ${stats[0].null_count}개`);
    console.log(`proof_ok = 0: ${stats[0].zero_count}개`);
    console.log(`proof_ok = 2: ${stats[0].two_count}개`);
    console.log(`proof_ok = 3: ${stats[0].three_count}개`);

    process.exit(0);
  } catch (err) {
    console.error('❌ 조회 실패:', err);
    process.exit(1);
  }
}

checkProofOk();
