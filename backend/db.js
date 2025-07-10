const mysql = require('mysql2/promise');  // Promise 기반으로 설정

// MySQL 연결 풀 설정
const pool = mysql.createPool({
  host: 'trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com',       // MySQL 호스트
  user: 'strike123',            // MySQL 사용자 이름
  password: 'Ssibal0708!',    // MySQL 비밀번호
  database: 'trustjob_db',    // 사용할 데이터베이스 이름
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
});

// pool.promise() 불필요, 이미 프로미스 기반 풀임
module.exports = pool;
