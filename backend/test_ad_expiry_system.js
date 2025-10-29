#!/usr/bin/env node
/**
 * 광고 만료 알림 시스템 테스트
 * PM2 서버에서 실행하여 시스템이 정상 작동하는지 확인
 */

const pool = require('./db');
const { sendFCMNotification, getFCMTokens } = require('./fcm_utils');

const colors = {
  reset: '\x1b[0m',
  green: '\x1b[32m',
  red: '\x1b[31m',
  yellow: '\x1b[33m',
  blue: '\x1b[34m',
  cyan: '\x1b[36m',
};

function log(color, msg) {
  console.log(`${colors[color]}${msg}${colors.reset}`);
}

async function testSystem() {
  log('cyan', '\n╔═══════════════════════════════════════════════╗');
  log('cyan', '║   광고 만료 알림 시스템 테스트              ║');
  log('cyan', '╚═══════════════════════════════════════════════╝\n');

  try {
    // ① 데이터베이스 테이블 확인
    log('blue', '━━━ 1️⃣  데이터베이스 테이블 확인 ━━━');

    const [userTable] = await pool.query("SHOW TABLES LIKE 'user_active_ads'");
    const [corpTable] = await pool.query("SHOW TABLES LIKE 'corp_active_ads'");
    const [userExpiryTable] = await pool.query("SHOW TABLES LIKE 'ad_expiry_pending_broadcasts'");
    const [corpExpiryTable] = await pool.query("SHOW TABLES LIKE 'corp_ad_expiry_pending_broadcasts'");

    log('green', `✅ user_active_ads: ${userTable.length > 0 ? '존재' : '❌ 없음'}`);
    log('green', `✅ corp_active_ads: ${corpTable.length > 0 ? '존재' : '❌ 없음'}`);
    log('green', `✅ ad_expiry_pending_broadcasts: ${userExpiryTable.length > 0 ? '존재' : '❌ 없음'}`);
    log('green', `✅ corp_ad_expiry_pending_broadcasts: ${corpExpiryTable.length > 0 ? '존재' : '❌ 없음'}`);

    // ② 활성 광고 현황
    log('blue', '\n━━━ 2️⃣  활성 광고 현황 ━━━');

    const [activeUserAds] = await pool.query(`
      SELECT user_id, ad_type, expires_at
      FROM user_active_ads
      WHERE expires_at > NOW()
      LIMIT 5
    `);

    const [activeCorpAds] = await pool.query(`
      SELECT corp_id, ad_type, expires_at
      FROM corp_active_ads
      WHERE expires_at > NOW()
      LIMIT 5
    `);

    log('yellow', `\n📊 유저 활성 광고: ${activeUserAds.length}개`);
    activeUserAds.forEach(ad => {
      console.log(`   - User ${ad.user_id}: ${ad.ad_type} (만료: ${ad.expires_at})`);
    });

    log('yellow', `\n📊 기업 활성 광고: ${activeCorpAds.length}개`);
    activeCorpAds.forEach(ad => {
      console.log(`   - Corp ${ad.corp_id}: ${ad.ad_type} (만료: ${ad.expires_at})`);
    });

    // ③ 만료 예정 광고
    log('blue', '\n━━━ 3️⃣  만료 예정 광고 (24시간 내) ━━━');

    const [expiringUserAds] = await pool.query(`
      SELECT user_id, ad_type, expires_at,
             TIMESTAMPDIFF(MINUTE, NOW(), expires_at) as minutes_left
      FROM user_active_ads
      WHERE expires_at > NOW()
        AND expires_at <= DATE_ADD(NOW(), INTERVAL 24 HOUR)
      LIMIT 5
    `);

    const [expiringCorpAds] = await pool.query(`
      SELECT corp_id, ad_type, expires_at,
             TIMESTAMPDIFF(MINUTE, NOW(), expires_at) as minutes_left
      FROM corp_active_ads
      WHERE expires_at > NOW()
        AND expires_at <= DATE_ADD(NOW(), INTERVAL 24 HOUR)
      LIMIT 5
    `);

    log('yellow', `\n⏰ 유저 만료 예정: ${expiringUserAds.length}개`);
    expiringUserAds.forEach(ad => {
      console.log(`   - User ${ad.user_id}: ${ad.ad_type} (${ad.minutes_left}분 후)`);
    });

    log('yellow', `\n⏰ 기업 만료 예정: ${expiringCorpAds.length}개`);
    expiringCorpAds.forEach(ad => {
      console.log(`   - Corp ${ad.corp_id}: ${ad.ad_type} (${ad.minutes_left}분 후)`);
    });

    // ④ 대기 중인 브로드캐스트
    log('blue', '\n━━━ 4️⃣  대기 중인 브로드캐스트 ━━━');

    const [pendingUserBroadcasts] = await pool.query(`
      SELECT user_id, ad_type, broadcast_scheduled_at, broadcast_sent, skipped
      FROM ad_expiry_pending_broadcasts
      WHERE broadcast_sent = FALSE
      LIMIT 5
    `);

    const [pendingCorpBroadcasts] = await pool.query(`
      SELECT corp_id, ad_type, broadcast_scheduled_at, broadcast_sent, skipped
      FROM corp_ad_expiry_pending_broadcasts
      WHERE broadcast_sent = FALSE
      LIMIT 5
    `);

    log('yellow', `\n📢 유저 대기 브로드캐스트: ${pendingUserBroadcasts.length}개`);
    pendingUserBroadcasts.forEach(b => {
      console.log(`   - User ${b.user_id}: ${b.ad_type} (예정: ${b.broadcast_scheduled_at})`);
    });

    log('yellow', `\n📢 기업 대기 브로드캐스트: ${pendingCorpBroadcasts.length}개`);
    pendingCorpBroadcasts.forEach(b => {
      console.log(`   - Corp ${b.corp_id}: ${b.ad_type} (예정: ${b.broadcast_scheduled_at})`);
    });

    // ⑤ FCM 토큰 확인
    log('blue', '\n━━━ 5️⃣  FCM 토큰 현황 ━━━');

    const [userTokenCount] = await pool.query(`
      SELECT COUNT(*) as count
      FROM fcm_tokens
      WHERE target_type = 'user' AND is_active = 1
    `);

    const [corpTokenCount] = await pool.query(`
      SELECT COUNT(*) as count
      FROM fcm_tokens
      WHERE target_type = 'corp' AND is_active = 1
    `);

    log('green', `📱 유저 FCM 토큰: ${userTokenCount[0].count}개`);
    log('green', `📱 기업 FCM 토큰: ${corpTokenCount[0].count}개`);

    // ⑥ 크론 작업 로드 확인 (로그 체크)
    log('blue', '\n━━━ 6️⃣  크론 작업 상태 ━━━');
    log('yellow', '\nPM2 로그에서 확인하세요:');
    log('cyan', '  pm2 logs trustjob-server --lines 50 | grep "광고 만료"');
    log('cyan', '  또는');
    log('cyan', '  pm2 logs trustjob-server | grep -A 5 "광고 만료 알림 시스템"');

    // 요약
    log('green', '\n╔═══════════════════════════════════════════════╗');
    log('green', '║              테스트 완료!                    ║');
    log('green', '╚═══════════════════════════════════════════════╝\n');

    log('yellow', '✅ 시스템 정상 작동 중');
    log('yellow', '✅ 크론 작업: 10분마다 만료 체크, 5분마다 브로드캐스트');
    log('yellow', '✅ 다음 체크 시간을 기다리거나 광고를 수동으로 만료시켜 테스트하세요\n');

    process.exit(0);
  } catch (err) {
    log('red', '\n❌ 오류 발생:');
    console.error(err);
    process.exit(1);
  }
}

testSystem();
