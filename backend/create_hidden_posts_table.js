/**
 * hidden_posts 테이블 생성 스크립트
 * 실행 방법: node create_hidden_posts_table.js
 */

const mysql = require('mysql2/promise');

async function createHiddenPostsTable() {
  console.log('🔧 hidden_posts 테이블 생성 시작...\n');

  let connection;
  try {
    // DB 연결 (기존 설정과 동일하게)
    connection = await mysql.createConnection({
      host: 'localhost',
      port: 3306,
      user: 'root',
      password: 'tkdcn1234',
      database: 'trustjob'
    });

    // 1. 테이블 생성
    console.log('📋 hidden_posts 테이블 생성 중...');
    const createTableSQL = `
      CREATE TABLE IF NOT EXISTS hidden_posts (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL COMMENT '사용자 ID',
        user_type ENUM('user', 'corp') NOT NULL COMMENT '사용자 타입',
        post_id INT NOT NULL COMMENT '숨긴 게시물 ID',
        hidden_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '숨김 처리 시간',
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        
        -- 복합 인덱스 (사용자별로 같은 게시물을 중복 숨김 방지)
        UNIQUE KEY unique_user_post (user_id, user_type, post_id),
        
        -- 인덱스
        INDEX idx_user_type (user_id, user_type),
        INDEX idx_post_id (post_id),
        INDEX idx_hidden_at (hidden_at)
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='사용자가 숨긴 게시물 목록'
    `;

    await connection.execute(createTableSQL);
    console.log('✅ hidden_posts 테이블 생성 완료');

    // 2. 테이블 구조 확인
    console.log('\n📊 테이블 구조 확인:');
    const [columns] = await connection.execute(`
      SELECT COLUMN_NAME, COLUMN_TYPE, IS_NULLABLE, COLUMN_DEFAULT, COLUMN_COMMENT
      FROM INFORMATION_SCHEMA.COLUMNS
      WHERE TABLE_SCHEMA = DATABASE()
        AND TABLE_NAME = 'hidden_posts'
      ORDER BY ORDINAL_POSITION
    `);

    console.table(columns);

    // 3. 샘플 데이터 확인
    const [count] = await connection.execute('SELECT COUNT(*) as total FROM hidden_posts');
    console.log(`\n📈 현재 숨긴 게시물 수: ${count[0][0].total}`);

    console.log('\n🎉 hidden_posts 테이블 설정 완료!');

  } catch (error) {
    console.error('❌ 테이블 생성 중 오류 발생:', error);
  } finally {
    // DB 연결 종료
    if (connection) {
      await connection.end();
    }
  }
}

// 스크립트 실행
createHiddenPostsTable();
