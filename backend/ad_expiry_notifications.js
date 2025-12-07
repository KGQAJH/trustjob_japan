const cron = require('node-cron');
const pool = require('./db');
const { sendFCMNotification, getFCMTokens, checkAlarmSettings } = require('./fcm_utils');

/**
 * 광고 만료 알림 시스템 v2.2
 *
 * 1. 종료 5분 전: 광고 소유자에게 "곧 종료됩니다" 알림
 * 2. 종료 시:
 *    - 만료 소유자에게 "광고가 종료되었습니다. 재등록하시겠어요?" 알림
 *    - 전체 유저/기업에게 "자리가 비었습니다" 알림
 * 3. 야간 시간대(22시~8시)에는 알림 전송 안 함 → 아침 8시에 전송
 */

// ════════════════════════════════════════════════
// 광고 타입별 이름 매핑
// ════════════════════════════════════════════════
const USER_AD_TYPE_NAMES = {
  'A': '프리미엄-탑 쇼케이스 A',
  'B': '프리미엄-탑 쇼케이스 B',
  'C': '프라임-쇼케이스 C',
  'D': '프라임-쇼케이스 D',
  'E': '라이트-쇼케이스 E',
  'F': '라이트-쇼케이스 F',
  'SEARCH_A': '검색 광고 A',
  'SEARCH_B': '검색 광고 B',
  'SEARCH_C': '검색 광고 C',
  'SEARCH_D': '검색 광고 D',
  'SEARCH_E': '검색 광고 E',
  'SEARCH_F': '검색 광고 F',
};

const CORP_AD_TYPE_NAMES = {
  'A': '프리미엄-탑 쇼케이스 A',
  'B': '프리미엄-탑 쇼케이스 B',
  'C': '프라임-쇼케이스 C',
  'D': '프라임-쇼케이스 D',
  'E': '라이트-쇼케이스 E',
  'F': '라이트-쇼케이스 F',
  'SEARCH_A': '검색 광고 A',
  'SEARCH_B': '검색 광고 B',
  'SEARCH_C': '검색 광고 C',
  'SEARCH_D': '검색 광고 D',
  'SEARCH_E': '검색 광고 E',
  'SEARCH_F': '검색 광고 F',
};

// ════════════════════════════════════════════════
// 유틸리티 함수
// ════════════════════════════════════════════════

/**
 * 현재 시간이 야간 시간대(22시~8시)인지 확인
 * KST 기준
 */
function isNightTime() {
  const now = new Date();
  // KST = UTC + 9
  const kstHour = (now.getUTCHours() + 9) % 24;
  // 22시 ~ 23시 또는 0시 ~ 7시 (8시 미만)
  return kstHour >= 22 || kstHour < 8;
}

/**
 * 야간에 전송하지 못한 알림을 대기열에 추가
 */
async function queueNightNotification(targetType, targetId, adType, notificationType) {
  try {
    await pool.query(
      `INSERT INTO ad_night_notification_queue
       (target_type, target_id, ad_type, notification_type)
       VALUES (?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE created_at = NOW()`,
      [targetType, targetId, adType, notificationType]
    );
  } catch (err) {
    console.error('[야간 알림 대기열] 추가 실패:', err);
  }
}

// ════════════════════════════════════════════════
// 유저 광고
// ════════════════════════════════════════════════

// ────────────────────────────────────────────────
// 1️⃣ 유저 광고 종료 5분 전 알림 (매 1분마다 체크)
// ────────────────────────────────────────────────
cron.schedule('* * * * *', async () => {
  try {
    // 5분 후에 만료될 광고 찾기 (4~5분 사이)
    const [expiringAds] = await pool.query(`
      SELECT user_id, ad_type, expires_at
      FROM user_active_ads
      WHERE expires_at > DATE_ADD(NOW(), INTERVAL 4 MINUTE)
        AND expires_at <= DATE_ADD(NOW(), INTERVAL 5 MINUTE)
    `);

    if (expiringAds.length === 0) return;

    console.log(`[유저 광고 5분 전 알림] ${expiringAds.length}개 광고 곧 만료`);

    for (const ad of expiringAds) {
      const { user_id, ad_type } = ad;
      const adName = USER_AD_TYPE_NAMES[ad_type] || ad_type;

      // 이미 5분 전 알림을 보냈는지 확인
      const [[sent]] = await pool.query(
        `SELECT id FROM ad_expiry_5min_notifications
         WHERE target_type = 'user' AND target_id = ? AND ad_type = ?
         AND created_at > DATE_SUB(NOW(), INTERVAL 10 MINUTE)`,
        [user_id, ad_type]
      );

      if (sent) continue;

      // 야간 시간대 체크
      if (isNightTime()) {
        await queueNightNotification('user', user_id, ad_type, '5min_warning');
        console.log(`[유저 광고 5분 전 알림] 야간 - 대기열 추가 - user_id: ${user_id}`);
        continue;
      }

      try {
        const tokens = await getFCMTokens('user', user_id);
        const hasAlarm = await checkAlarmSettings('user', user_id, 'push_alarm_enabled');

        if (tokens.length > 0 && hasAlarm) {
          for (const token of tokens) {
            await sendFCMNotification(
              token,
              '광고가 곧 종료됩니다!',
              `[${adName}] 광고가 5분 후 종료됩니다. 연장하시겠어요?`,
              { type: 'ad_expiring_soon', ad_type }
            );
          }
          console.log(`[유저 광고 5분 전 알림] 전송 성공 - user_id: ${user_id}, ad_type: ${ad_type}`);
        }

        // 알림 전송 기록
        await pool.query(
          `INSERT INTO ad_expiry_5min_notifications (target_type, target_id, ad_type) VALUES ('user', ?, ?)`,
          [user_id, ad_type]
        );
      } catch (err) {
        console.error(`[유저 광고 5분 전 알림] 실패 - user_id: ${user_id}:`, err);
      }
    }
  } catch (err) {
    console.error('[유저 광고 5분 전 알림] 오류:', err);
  }
});

// ────────────────────────────────────────────────
// 2️⃣ 유저 광고 만료 시 알림 (매 1분마다)
// ────────────────────────────────────────────────
cron.schedule('* * * * *', async () => {
  try {
    // 방금 만료된 광고 (1분 이내)
    const [expiredAds] = await pool.query(`
      SELECT user_id, ad_type, expires_at
      FROM user_active_ads
      WHERE expires_at > DATE_SUB(NOW(), INTERVAL 1 MINUTE)
        AND expires_at <= NOW()
    `);

    if (expiredAds.length === 0) return;

    console.log(`[유저 광고 만료] ${expiredAds.length}개 광고 만료됨`);

    const isNight = isNightTime();

    for (const ad of expiredAds) {
      const { user_id: expiredUserId, ad_type, expires_at } = ad;
      const adName = USER_AD_TYPE_NAMES[ad_type] || ad_type;

      // 이미 처리된 만료인지 확인 (중복 전송 방지)
      const [[existing]] = await pool.query(
        `SELECT id FROM ad_expiry_broadcasts
         WHERE target_type = 'user' AND ad_type = ? AND expired_at = ?`,
        [ad_type, expires_at]
      );

      if (existing) continue;

      // ① 만료 소유자에게 알림
      if (isNight) {
        await queueNightNotification('user', expiredUserId, ad_type, 'expired_owner');
        console.log(`[유저 광고 만료] 야간 - 소유자 알림 대기열 추가 - user_id: ${expiredUserId}`);
      } else {
        try {
          const ownerTokens = await getFCMTokens('user', expiredUserId);
          const ownerHasAlarm = await checkAlarmSettings('user', expiredUserId, 'push_alarm_enabled');

          if (ownerTokens.length > 0 && ownerHasAlarm) {
            for (const token of ownerTokens) {
              await sendFCMNotification(
                token,
                '광고가 종료되었습니다',
                `[${adName}] 광고가 종료되었습니다. 재등록하시겠어요?`,
                { type: 'ad_expired_owner', ad_type }
              );
            }
            console.log(`[유저 광고 만료] 소유자 알림 전송 - user_id: ${expiredUserId}, ad_type: ${ad_type}`);
          }
        } catch (err) {
          console.error(`[유저 광고 만료] 소유자 알림 실패 - user_id: ${expiredUserId}:`, err);
        }
      }

      // ② 전체 유저에게 알림 (만료된 소유자 제외)
      if (isNight) {
        // 야간에는 브로드캐스트 대기열에 추가
        await pool.query(
          `INSERT INTO ad_night_broadcast_queue (target_type, ad_type, expired_owner_id)
           VALUES ('user', ?, ?)`,
          [ad_type, expiredUserId]
        );
        console.log(`[유저 광고 만료] 야간 - 브로드캐스트 대기열 추가 - ad_type: ${ad_type}`);
      } else {
        const [allUsers] = await pool.query(`
          SELECT DISTINCT ft.target_id as user_id, ft.token
          FROM fcm_tokens ft
          INNER JOIN users u ON CAST(u.id AS CHAR) = CAST(ft.target_id AS CHAR)
          LEFT JOIN alarm_settings als ON als.target_type = 'user'
            AND CAST(als.target_id AS CHAR) = CAST(ft.target_id AS CHAR)
          WHERE ft.target_type = 'user'
            AND ft.is_active = 1
            AND u.deleted_at IS NULL
            AND ft.target_id != ?
            AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
        `, [expiredUserId]);

        console.log(`[유저 광고 만료] ad_type: ${ad_type}, 알림 대상: ${allUsers.length}명`);

        let successCount = 0;
        let failCount = 0;

        for (const user of allUsers) {
          try {
            const success = await sendFCMNotification(
              user.token,
              '광고 자리가 비었습니다!',
              `[${adName}] 자리가 비었습니다. 지금 등록해보세요!`,
              { type: 'ad_slot_available', ad_type }
            );
            if (success) successCount++;
            else failCount++;
          } catch (err) {
            failCount++;
          }
        }

        console.log(`[유저 광고 만료 알림] ad_type: ${ad_type}, 성공: ${successCount}, 실패: ${failCount}`);
      }

      // 브로드캐스트 기록 (중복 전송 방지)
      await pool.query(
        `INSERT INTO ad_expiry_broadcasts (target_type, ad_type, expired_at, expired_owner_id, notified_count)
         VALUES ('user', ?, ?, ?, ?)`,
        [ad_type, expires_at, expiredUserId, isNight ? 0 : 1]
      );
    }

    // 만료된 광고 삭제
    await pool.query(`DELETE FROM user_active_ads WHERE expires_at <= NOW()`);

  } catch (err) {
    console.error('[유저 광고 만료] 오류:', err);
  }
});

// ════════════════════════════════════════════════
// 기업 광고
// ════════════════════════════════════════════════

// ────────────────────────────────────────────────
// 3️⃣ 기업 광고 종료 5분 전 알림 (매 1분마다 체크)
// ────────────────────────────────────────────────
cron.schedule('* * * * *', async () => {
  try {
    // 5분 후에 만료될 광고 찾기 (4~5분 사이)
    const [expiringAds] = await pool.query(`
      SELECT corp_id, ad_type, expires_at
      FROM corp_active_ads
      WHERE expires_at > DATE_ADD(NOW(), INTERVAL 4 MINUTE)
        AND expires_at <= DATE_ADD(NOW(), INTERVAL 5 MINUTE)
    `);

    if (expiringAds.length === 0) return;

    console.log(`[기업 광고 5분 전 알림] ${expiringAds.length}개 광고 곧 만료`);

    for (const ad of expiringAds) {
      const { corp_id, ad_type } = ad;
      const adName = CORP_AD_TYPE_NAMES[ad_type] || ad_type;

      // 이미 5분 전 알림을 보냈는지 확인
      const [[sent]] = await pool.query(
        `SELECT id FROM ad_expiry_5min_notifications
         WHERE target_type = 'corp' AND target_id = ? AND ad_type = ?
         AND created_at > DATE_SUB(NOW(), INTERVAL 10 MINUTE)`,
        [corp_id, ad_type]
      );

      if (sent) continue;

      // 야간 시간대 체크
      if (isNightTime()) {
        await queueNightNotification('corp', corp_id, ad_type, '5min_warning');
        console.log(`[기업 광고 5분 전 알림] 야간 - 대기열 추가 - corp_id: ${corp_id}`);
        continue;
      }

      try {
        const tokens = await getFCMTokens('corp', corp_id);
        const hasAlarm = await checkAlarmSettings('corp', corp_id, 'push_alarm_enabled');

        if (tokens.length > 0 && hasAlarm) {
          for (const token of tokens) {
            await sendFCMNotification(
              token,
              '광고가 곧 종료됩니다!',
              `[${adName}] 광고가 5분 후 종료됩니다. 연장하시겠어요?`,
              { type: 'ad_expiring_soon', ad_type }
            );
          }
          console.log(`[기업 광고 5분 전 알림] 전송 성공 - corp_id: ${corp_id}, ad_type: ${ad_type}`);
        }

        // 알림 전송 기록
        await pool.query(
          `INSERT INTO ad_expiry_5min_notifications (target_type, target_id, ad_type) VALUES ('corp', ?, ?)`,
          [corp_id, ad_type]
        );
      } catch (err) {
        console.error(`[기업 광고 5분 전 알림] 실패 - corp_id: ${corp_id}:`, err);
      }
    }
  } catch (err) {
    console.error('[기업 광고 5분 전 알림] 오류:', err);
  }
});

// ────────────────────────────────────────────────
// 4️⃣ 기업 광고 만료 시 알림 (매 1분마다)
// ────────────────────────────────────────────────
cron.schedule('* * * * *', async () => {
  try {
    // 방금 만료된 광고 (1분 이내)
    const [expiredAds] = await pool.query(`
      SELECT corp_id, ad_type, expires_at
      FROM corp_active_ads
      WHERE expires_at > DATE_SUB(NOW(), INTERVAL 1 MINUTE)
        AND expires_at <= NOW()
    `);

    if (expiredAds.length === 0) return;

    console.log(`[기업 광고 만료] ${expiredAds.length}개 광고 만료됨`);

    const isNight = isNightTime();

    for (const ad of expiredAds) {
      const { corp_id: expiredCorpId, ad_type, expires_at } = ad;
      const adName = CORP_AD_TYPE_NAMES[ad_type] || ad_type;

      // 이미 처리된 만료인지 확인 (중복 전송 방지)
      const [[existing]] = await pool.query(
        `SELECT id FROM ad_expiry_broadcasts
         WHERE target_type = 'corp' AND ad_type = ? AND expired_at = ?`,
        [ad_type, expires_at]
      );

      if (existing) continue;

      // ① 만료 소유자(기업)에게 알림
      if (isNight) {
        await queueNightNotification('corp', expiredCorpId, ad_type, 'expired_owner');
        console.log(`[기업 광고 만료] 야간 - 소유자 알림 대기열 추가 - corp_id: ${expiredCorpId}`);
      } else {
        try {
          const ownerTokens = await getFCMTokens('corp', expiredCorpId);
          const ownerHasAlarm = await checkAlarmSettings('corp', expiredCorpId, 'push_alarm_enabled');

          if (ownerTokens.length > 0 && ownerHasAlarm) {
            for (const token of ownerTokens) {
              await sendFCMNotification(
                token,
                '광고가 종료되었습니다',
                `[${adName}] 광고가 종료되었습니다. 재등록하시겠어요?`,
                { type: 'ad_expired_owner', ad_type }
              );
            }
            console.log(`[기업 광고 만료] 소유자 알림 전송 - corp_id: ${expiredCorpId}, ad_type: ${ad_type}`);
          }
        } catch (err) {
          console.error(`[기업 광고 만료] 소유자 알림 실패 - corp_id: ${expiredCorpId}:`, err);
        }
      }

      // ② 전체 기업에게 알림 (만료된 소유자 제외)
      if (isNight) {
        // 야간에는 브로드캐스트 대기열에 추가
        await pool.query(
          `INSERT INTO ad_night_broadcast_queue (target_type, ad_type, expired_owner_id)
           VALUES ('corp', ?, ?)`,
          [ad_type, expiredCorpId]
        );
        console.log(`[기업 광고 만료] 야간 - 브로드캐스트 대기열 추가 - ad_type: ${ad_type}`);
      } else {
        const [allCorps] = await pool.query(`
          SELECT DISTINCT ft.target_id as corp_id, ft.token
          FROM fcm_tokens ft
          INNER JOIN company c ON CAST(c.id AS CHAR) = CAST(ft.target_id AS CHAR)
          LEFT JOIN alarm_settings als ON als.target_type = 'corp'
            AND CAST(als.target_id AS CHAR) = CAST(ft.target_id AS CHAR)
          WHERE ft.target_type = 'corp'
            AND ft.is_active = 1
            AND ft.target_id != ?
            AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
        `, [expiredCorpId]);

        console.log(`[기업 광고 만료] ad_type: ${ad_type}, 알림 대상: ${allCorps.length}개 기업`);

        let successCount = 0;
        let failCount = 0;

        for (const corp of allCorps) {
          try {
            const success = await sendFCMNotification(
              corp.token,
              '광고 자리가 비었습니다!',
              `[${adName}] 자리가 비었습니다. 지금 등록해보세요!`,
              { type: 'ad_slot_available', ad_type }
            );
            if (success) successCount++;
            else failCount++;
          } catch (err) {
            failCount++;
          }
        }

        console.log(`[기업 광고 만료 알림] ad_type: ${ad_type}, 성공: ${successCount}, 실패: ${failCount}`);
      }

      // 브로드캐스트 기록 (중복 전송 방지)
      await pool.query(
        `INSERT INTO ad_expiry_broadcasts (target_type, ad_type, expired_at, expired_owner_id, notified_count)
         VALUES ('corp', ?, ?, ?, ?)`,
        [ad_type, expires_at, expiredCorpId, isNight ? 0 : 1]
      );
    }

    // 만료된 광고 삭제
    await pool.query(`DELETE FROM corp_active_ads WHERE expires_at <= NOW()`);

  } catch (err) {
    console.error('[기업 광고 만료] 오류:', err);
  }
});

// ════════════════════════════════════════════════
// 야간 대기열 처리 (매일 아침 8시)
// ════════════════════════════════════════════════

// ────────────────────────────────────────────────
// 5️⃣ 야간 대기열 알림 전송 (매일 아침 8시 - KST)
// ────────────────────────────────────────────────
cron.schedule('0 23 * * *', async () => {  // UTC 23시 = KST 8시
  console.log('[야간 대기열 처리] 시작...');

  try {
    // ① 개인 알림 대기열 처리
    const [personalQueue] = await pool.query(`
      SELECT * FROM ad_night_notification_queue
      WHERE sent = FALSE
    `);

    console.log(`[야간 대기열] 개인 알림: ${personalQueue.length}건`);

    for (const item of personalQueue) {
      const { id, target_type, target_id, ad_type, notification_type } = item;
      const adNames = target_type === 'user' ? USER_AD_TYPE_NAMES : CORP_AD_TYPE_NAMES;
      const adName = adNames[ad_type] || ad_type;

      try {
        const tokens = await getFCMTokens(target_type, target_id);
        const hasAlarm = await checkAlarmSettings(target_type, target_id, 'push_alarm_enabled');

        if (tokens.length > 0 && hasAlarm) {
          let title, body, type;

          if (notification_type === '5min_warning') {
            title = '광고 알림';
            body = `[${adName}] 광고가 종료되었습니다. 확인해주세요!`;
            type = 'ad_expiring_soon';
          } else if (notification_type === 'expired_owner') {
            title = '광고가 종료되었습니다';
            body = `[${adName}] 광고가 종료되었습니다. 재등록하시겠어요?`;
            type = 'ad_expired_owner';
          }

          for (const token of tokens) {
            await sendFCMNotification(token, title, body, { type, ad_type });
          }
        }

        await pool.query(`UPDATE ad_night_notification_queue SET sent = TRUE WHERE id = ?`, [id]);
      } catch (err) {
        console.error(`[야간 대기열] 개인 알림 실패:`, err);
      }
    }

    // ② 브로드캐스트 대기열 처리
    const [broadcastQueue] = await pool.query(`
      SELECT * FROM ad_night_broadcast_queue
      WHERE sent = FALSE
    `);

    console.log(`[야간 대기열] 브로드캐스트: ${broadcastQueue.length}건`);

    for (const item of broadcastQueue) {
      const { id, target_type, ad_type, expired_owner_id } = item;
      const adNames = target_type === 'user' ? USER_AD_TYPE_NAMES : CORP_AD_TYPE_NAMES;
      const adName = adNames[ad_type] || ad_type;

      try {
        let allTargets;
        if (target_type === 'user') {
          [allTargets] = await pool.query(`
            SELECT DISTINCT ft.target_id, ft.token
            FROM fcm_tokens ft
            INNER JOIN users u ON CAST(u.id AS CHAR) = CAST(ft.target_id AS CHAR)
            LEFT JOIN alarm_settings als ON als.target_type = 'user'
              AND CAST(als.target_id AS CHAR) = CAST(ft.target_id AS CHAR)
            WHERE ft.target_type = 'user'
              AND ft.is_active = 1
              AND u.deleted_at IS NULL
              AND ft.target_id != ?
              AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
          `, [expired_owner_id]);
        } else {
          [allTargets] = await pool.query(`
            SELECT DISTINCT ft.target_id, ft.token
            FROM fcm_tokens ft
            INNER JOIN company c ON CAST(c.id AS CHAR) = CAST(ft.target_id AS CHAR)
            LEFT JOIN alarm_settings als ON als.target_type = 'corp'
              AND CAST(als.target_id AS CHAR) = CAST(ft.target_id AS CHAR)
            WHERE ft.target_type = 'corp'
              AND ft.is_active = 1
              AND ft.target_id != ?
              AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
          `, [expired_owner_id]);
        }

        let successCount = 0;
        for (const target of allTargets) {
          try {
            const success = await sendFCMNotification(
              target.token,
              '광고 자리가 비었습니다!',
              `[${adName}] 자리가 비었습니다. 지금 등록해보세요!`,
              { type: 'ad_slot_available', ad_type }
            );
            if (success) successCount++;
          } catch (err) {}
        }

        console.log(`[야간 대기열] 브로드캐스트 완료 - ad_type: ${ad_type}, 성공: ${successCount}`);

        await pool.query(`UPDATE ad_night_broadcast_queue SET sent = TRUE WHERE id = ?`, [id]);
      } catch (err) {
        console.error(`[야간 대기열] 브로드캐스트 실패:`, err);
      }
    }

    // ③ 처리된 대기열 정리 (7일 이전)
    await pool.query(`DELETE FROM ad_night_notification_queue WHERE created_at < DATE_SUB(NOW(), INTERVAL 7 DAY)`);
    await pool.query(`DELETE FROM ad_night_broadcast_queue WHERE created_at < DATE_SUB(NOW(), INTERVAL 7 DAY)`);

    console.log('[야간 대기열 처리] 완료');
  } catch (err) {
    console.error('[야간 대기열 처리] 오류:', err);
  }
});

// ────────────────────────────────────────────────
// 6️⃣ 오래된 기록 정리 (매일 새벽 3시)
// ────────────────────────────────────────────────
cron.schedule('0 18 * * *', async () => {  // UTC 18시 = KST 3시
  console.log('[광고 알림 기록 정리] 시작...');

  try {
    const [result1] = await pool.query(`
      DELETE FROM ad_expiry_5min_notifications
      WHERE created_at < DATE_SUB(NOW(), INTERVAL 30 DAY)
    `);

    const [result2] = await pool.query(`
      DELETE FROM ad_expiry_broadcasts
      WHERE created_at < DATE_SUB(NOW(), INTERVAL 30 DAY)
    `);

    console.log(`[광고 알림 기록 정리] 5분알림: ${result1.affectedRows}개, 브로드캐스트: ${result2.affectedRows}개 삭제`);
  } catch (err) {
    console.error('[광고 알림 기록 정리] 오류:', err);
  }
});

console.log('[광고 만료 알림 시스템 v2.2] 초기화 완료');
console.log('  - 5분 전 알림: 매 1분 체크 (소유자에게)');
console.log('  - 만료 알림: 매 1분 체크 (소유자 + 전체)');
console.log('  - 야간(22시~8시): 알림 대기 → 아침 8시 전송');
console.log('  - 기록 정리: 매일 새벽 3시');
