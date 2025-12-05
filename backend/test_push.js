// 푸쉬 알림 테스트 스크립트
// 사용법: node test_push.js [user|corp] [id]
// 예시: node test_push.js user 1

const pool = require('./db');
const { getFCMTokens, sendFCMNotification, sendMultipleFCMNotifications } = require('./fcm_utils');

async function testPush() {
  const targetType = process.argv[2] || 'user';
  const targetId = process.argv[3] || '1';

  console.log(`\n🔔 푸쉬 테스트 시작: ${targetType} ID=${targetId}\n`);

  try {
    // 1. FCM 토큰 조회
    const tokens = await getFCMTokens(targetType, targetId);

    if (tokens.length === 0) {
      console.log('❌ FCM 토큰이 없습니다.');

      // 해당 대상의 정보 확인
      if (targetType === 'user') {
        const [users] = await pool.query('SELECT id, name FROM users WHERE id = ?', [targetId]);
        if (users.length > 0) {
          console.log(`👤 사용자 존재: ${users[0].name} (ID: ${users[0].id})`);
        } else {
          console.log('👤 사용자를 찾을 수 없습니다.');
        }
      } else {
        const [corps] = await pool.query('SELECT id, corp_name FROM corps WHERE id = ?', [targetId]);
        if (corps.length > 0) {
          console.log(`🏢 기업 존재: ${corps[0].corp_name} (ID: ${corps[0].id})`);
        } else {
          console.log('🏢 기업을 찾을 수 없습니다.');
        }
      }

      process.exit(1);
    }

    console.log(`✅ FCM 토큰 ${tokens.length}개 발견\n`);

    // 2. 테스트 푸쉬 전송
    const title = '푸쉬 테스트';
    const body = `테스트 알림입니다. (${new Date().toLocaleString('ko-KR', { timeZone: 'Asia/Seoul' })})`;
    const data = {
      type: 'test',
      timestamp: String(Date.now())
    };

    console.log('📤 푸쉬 전송 중...');
    console.log(`   제목: ${title}`);
    console.log(`   내용: ${body}\n`);

    const result = await sendMultipleFCMNotifications(tokens, title, body, data, true);

    console.log('\n📊 결과:');
    console.log(`   성공: ${result.successCount}개`);
    console.log(`   실패: ${result.failCount}개`);

    if (result.expiredTokens.length > 0) {
      console.log(`   만료된 토큰: ${result.expiredTokens.length}개 (자동 비활성화됨)`);
    }

    console.log('\n✅ 테스트 완료!\n');

  } catch (err) {
    console.error('❌ 테스트 실패:', err);
  } finally {
    process.exit(0);
  }
}

testPush();
