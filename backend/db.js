require('dotenv').config();
const mysql = require('mysql2/promise');  // Promise 기반으로 설정

// MySQL 연결 풀 설정 - 환경변수 사용
const pool = mysql.createPool({
  host: process.env.DB_HOST,
  port: process.env.DB_PORT || 3306,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
  // 연결 시 시간대를 KST로 설정
  timezone: '+09:00'
});

// 연결 후 시간대 설정
pool.on('connection', function (connection) {
  connection.query("SET time_zone = '+09:00'");
});

// pool.promise() 불필요, 이미 프로미스 기반 풀임
module.exports = pool;
