// post_ads 테이블에 act_type과 action 컬럼 추가하는 스크립트
const mysql = require('mysql2/promise');
require('dotenv').config();

async function addColumns() {
  const connection = await mysql.createConnection({
    host: process.env.DB_HOST,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME
  });

  try {
    console.log('✅ 데이터베이스 연결 성공');

    // 1. 현재 테이블 구조 확인
    console.log('\n📋 현재 post_ads 테이블 구조:');
    const [columns] = await connection.query('DESCRIBE post_ads');
    console.table(columns);

    // act_type 컬럼이 있는지 확인
    const hasActType = columns.some(col => col.Field === 'act_type');
    const hasAction = columns.some(col => col.Field === 'action');

    // 2. act_type 컬럼 추가
    if (!hasActType) {
      console.log('\n🔧 act_type 컬럼 추가 중...');
      await connection.query(`
        ALTER TABLE post_ads
        ADD COLUMN act_type VARCHAR(20) DEFAULT NULL COMMENT '액션 타입: url(외부링크) 또는 route(앱내라우트)'
      `);
      console.log('✅ act_type 컬럼 추가 완료');
    } else {
      console.log('\n⚠️  act_type 컬럼이 이미 존재합니다');
    }

    // 3. action 컬럼 추가
    if (!hasAction) {
      console.log('\n🔧 action 컬럼 추가 중...');
      await connection.query(`
        ALTER TABLE post_ads
        ADD COLUMN action VARCHAR(500) DEFAULT NULL COMMENT '액션 값: URL 또는 라우트 경로'
      `);
      console.log('✅ action 컬럼 추가 완료');
    } else {
      console.log('\n⚠️  action 컬럼이 이미 존재합니다');
    }

    // 4. 최종 테이블 구조 확인
    console.log('\n📋 최종 post_ads 테이블 구조:');
    const [finalColumns] = await connection.query('DESCRIBE post_ads');
    console.table(finalColumns);

    // 5. 샘플 데이터 확인
    console.log('\n📊 샘플 데이터 (최근 5개):');
    const [rows] = await connection.query(`
      SELECT id, title, target_component, act_type, action,
             DATE_FORMAT(start_at, '%Y-%m-%d %H:%i') as start_at,
             DATE_FORMAT(end_at, '%Y-%m-%d %H:%i') as end_at
      FROM post_ads
      ORDER BY id DESC
      LIMIT 5
    `);
    console.table(rows);

    console.log('\n✅ 작업 완료!');

  } catch (error) {
    console.error('❌ 에러 발생:', error.message);
    throw error;
  } finally {
    await connection.end();
    console.log('\n🔌 데이터베이스 연결 종료');
  }
}

addColumns().catch(err => {
  console.error('❌ 스크립트 실행 실패:', err);
  process.exit(1);
});
