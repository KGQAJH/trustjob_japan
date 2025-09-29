const Redis = require("ioredis");

// Redis 연결 설정
const redisConfig = {
  host: process.env.REDIS_HOST || '127.0.0.1',
  port: process.env.REDIS_PORT || 6379,
  password: process.env.REDIS_PASSWORD || undefined,
  retryDelayOnFailover: 100,
  maxRetriesPerRequest: 3,
  lazyConnect: true, // 연결을 지연시켜 오류 처리 개선
};

const redis = new Redis(redisConfig);

// 연결 오류 처리
redis.on('error', (error) => {
  console.error('❌ Redis 연결 오류:', error.message);
  console.warn('⚠️ Redis가 설치되지 않았습니다. SMS 인증 기능이 제한됩니다.');
});

redis.on('connect', () => {
  console.log('✅ Redis 연결 성공');
});

redis.on('ready', () => {
  console.log('✅ Redis 준비 완료');
});

// Redis 연결 상태 확인 함수
redis.isConnected = async function() {
  try {
    await this.ping();
    return true;
  } catch (error) {
    return false;
  }
};

module.exports = redis;
