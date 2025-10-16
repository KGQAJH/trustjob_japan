/**
 * job_post 테이블에 필요한 컬럼 추가 스크립트
 * 실행 방법: node migrate_job_post.js
 */

const db = require('./db');

async function migrateJobPost() {
  console.log('🔧 job_post 테이블 마이그레이션 시작...\n');

  try {
    // 1. 현재 테이블 구조 확인
    console.log('📋 현재 테이블 구조 확인 중...');
    const [columns] = await db.query(`
      SELECT COLUMN_NAME, COLUMN_TYPE, IS_NULLABLE, COLUMN_DEFAULT
      FROM INFORMATION_SCHEMA.COLUMNS
      WHERE TABLE_SCHEMA = DATABASE()
        AND TABLE_NAME = 'job_post'
      ORDER BY ORDINAL_POSITION
    `);
    
    const existingColumns = columns.map(col => col.COLUMN_NAME);
    console.log('✅ 기존 컬럼:', existingColumns.join(', '));
    console.log('');

    // 2. 필요한 컬럼 목록
    const requiredColumns = {
      'location_text': 'VARCHAR(255) NULL COMMENT "위치 정보"',
      'pay_unit': 'VARCHAR(50) NULL COMMENT "급여 단위 (시급/일급/건당)"',
      'image_url': 'VARCHAR(512) NULL COMMENT "게시글 첨부 이미지 URL"',
      'image_key': 'VARCHAR(256) NULL COMMENT "게시글 첨부 이미지 S3 키"'
    };

    // 3. 누락된 컬럼 추가
    for (const [columnName, columnDef] of Object.entries(requiredColumns)) {
      if (!existingColumns.includes(columnName)) {
        console.log(`➕ ${columnName} 컬럼 추가 중...`);
        try {
          await db.query(`ALTER TABLE job_post ADD COLUMN ${columnName} ${columnDef}`);
          console.log(`✅ ${columnName} 컬럼 추가 완료`);
        } catch (err) {
          console.error(`❌ ${columnName} 컬럼 추가 실패:`, err.message);
        }
      } else {
        console.log(`✓ ${columnName} 컬럼은 이미 존재합니다`);
      }
    }

    console.log('');

    // 4. 최종 결과 확인
    console.log('📊 최종 테이블 구조:');
    const [finalColumns] = await db.query(`
      SELECT 
        COLUMN_NAME AS '컬럼명',
        COLUMN_TYPE AS '타입',
        IS_NULLABLE AS 'NULL',
        COLUMN_DEFAULT AS '기본값'
      FROM INFORMATION_SCHEMA.COLUMNS
      WHERE TABLE_SCHEMA = DATABASE()
        AND TABLE_NAME = 'job_post'
      ORDER BY ORDINAL_POSITION
    `);
    console.table(finalColumns);

    console.log('\n✅ 마이그레이션 완료!');
    process.exit(0);

  } catch (error) {
    console.error('\n❌ 마이그레이션 실패:', error.message);
    console.error(error);
    process.exit(1);
  }
}

// 실행
migrateJobPost();

