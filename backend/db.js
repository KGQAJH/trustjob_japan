const mysql = require('mysql2/promise');  // Promise 기반으로만 설정

// MySQL 연결 풀 설정
const pool = mysql.createPool({
  host: 'localhost',       // MySQL 호스트
  user: 'root',            // MySQL 사용자 이름
  password: 'qwer1234',    // MySQL 비밀번호
  database: 'trustjob',    // 사용할 데이터베이스 이름
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
});

// 연결 확인 (테스트용)
async function testConnection() {
  try {
    const connection = await pool.getConnection();
    console.log('MySQL 연결 성공');
    connection.release();  // 연결 해제
  } catch (err) {
    console.error('MySQL 연결 실패:', err);
  }
}

testConnection();

module.exports = pool;
