const mysql = require('mysql2');

// MySQL 연결 설정
const db = mysql.createConnection({
  host: 'localhost', // MySQL 호스트
  user: 'root', // MySQL 사용자 이름
  password: 'qwer1234', // MySQL 비밀번호
  database: 'trustjob' // 사용할 데이터베이스 이름
  
});

// 연결 확인
db.connect((err) => {
  if (err) {
    console.error('MySQL 연결 실패:', err);
    return;
  }
  console.log('MySQL 연결 성공');
});

module.exports = db;