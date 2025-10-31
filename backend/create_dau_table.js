require('dotenv').config();
const mysql = require('mysql2/promise');

async function createDAUTable() {
  const connection = await mysql.createConnection({
    host: process.env.DB_HOST,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME
  });

  try {
    console.log('📊 DAU 추적 테이블 생성 중...');

    await connection.query(`
      CREATE TABLE IF NOT EXISTS daily_active_users (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id VARCHAR(255) NULL,
        corp_id VARCHAR(255) NULL,
        user_type ENUM('user', 'corp') NOT NULL,
        access_date DATE NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        UNIQUE KEY unique_daily_access (user_type, user_id, corp_id, access_date),
        INDEX idx_access_date (access_date),
        INDEX idx_user_type (user_type)
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    `);

    console.log('✅ daily_active_users 테이블 생성 완료!');

    // 테이블 구조 확인
    const [rows] = await connection.query('DESCRIBE daily_active_users');
    console.log('\n📋 테이블 구조:');
    console.table(rows);

  } catch (error) {
    console.error('❌ 테이블 생성 실패:', error);
  } finally {
    await connection.end();
  }
}

createDAUTable();
