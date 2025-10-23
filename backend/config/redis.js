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

// Redis 연결 상태 확인 함수 (커스텀 메서드)
async function isRedisConnected() {
  try {
    console.log('🔍 [Redis] 연결 상태 확인 중...');
    const result = await redis.ping();
    console.log('✅ [Redis] PING 성공:', result);
    return true;
  } catch (error) {
    console.error('❌ [Redis] PING 실패:', error.message);
    return false;
  }
}

// 커스텀 메서드를 Redis 인스턴스에 바인딩
redis.isConnected = isRedisConnected;

module.exports = redis;
