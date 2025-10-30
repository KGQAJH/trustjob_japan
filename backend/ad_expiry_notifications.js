const cron = require('node-cron');
const pool = require('./db');
const { sendFCMNotification, getFCMTokens, checkAlarmSettings } = require('./fcm_utils');

/**
 * 광고 만료 알림 시스템
 * 1. 만료된 유저 광고를 감지하여 원래 소유자에게 즉시 알림
 * 2. 1시간 후 해당 슬롯이 재구매되지 않았으면 전체 유저에게 브로드캐스트
 */

// ────────────────────────────────────────────────
// 1️⃣ 만료 광고 체크 및 즉시 알림 (매 10분마다)
// ────────────────────────────────────────────────
cron.schedule('*/10 * * * *', async () => {
  console.log('[광고 만료 체크] 시작...');

  try {
    // ① 방금 만료된 광고 찾기 (지난 10분 이내에 만료된 것)
    const [expiredAds] = await pool.query(`
      SELECT user_id, ad_type, expires_at
      FROM user_active_ads
      WHERE expires_at > DATE_SUB(NOW(), INTERVAL 10 MINUTE)
        AND expires_at <= NOW()
    `);

    if (expiredAds.length === 0) {
      console.log('[광고 만료 체크] 만료된 광고 없음');
      return;
    }

    console.log(`[광고 만료 체크] ${expiredAds.length}개의 만료된 광고 발견`);

    for (const ad of expiredAds) {
      const { user_id, ad_type, expires_at } = ad;

      // ② 이미 처리된 만료 기록인지 확인
      const [[existing]] = await pool.query(
        `SELECT id FROM ad_expiry_pending_broadcasts
         WHERE user_id = ? AND ad_type = ? AND expired_at = ?`,
        [user_id, ad_type, expires_at]
      );

      if (existing) {
        console.log(`[광고 만료 체크] 이미 처리됨 - user_id: ${user_id}, ad_type: ${ad_type}`);
        continue;
      }

      // ③ 원래 소유자에게 즉시 알림 전송
      try {
        const tokens = await getFCMTokens('user', user_id);

        if (tokens.length > 0) {
          const hasAlarm = await checkAlarmSettings('user', user_id, 'push_alarm_enabled');

          if (hasAlarm) {
            // tokens 배열의 각 토큰에 대해 개별 전송
            for (const token of tokens) {
              await sendFCMNotification(
                token,
                '광고 기한이 종료 되었어요!',
                '재구매를 하여 나를 기업에게 소개해 보세요!',
                { type: 'ad_expired', ad_type }
              );
            }
            console.log(`[광고 만료 알림] 전송 성공 - user_id: ${user_id}, ad_type: ${ad_type}`);
          } else {
            console.log(`[광고 만료 알림] 알림 설정 꺼짐 - user_id: ${user_id}`);
          }
        } else {
          console.log(`[광고 만료 알림] FCM 토큰 없음 - user_id: ${user_id}`);
        }
      } catch (notifyErr) {
        console.error(`[광고 만료 알림] 전송 실패 - user_id: ${user_id}:`, notifyErr);
      }

      // ④ 1시간 후 브로드캐스트 예약 기록 생성
      await pool.query(`
        INSERT INTO ad_expiry_pending_broadcasts
          (user_id, ad_type, expired_at, broadcast_scheduled_at)
        VALUES (?, ?, ?, DATE_ADD(NOW(), INTERVAL 1 HOUR))
      `, [user_id, ad_type, expires_at]);

      console.log(`[광고 만료 체크] 브로드캐스트 예약됨 - user_id: ${user_id}, ad_type: ${ad_type}`);
    }

    // ⑤ 만료된 광고 삭제
    await pool.query(`DELETE FROM user_active_ads WHERE expires_at <= NOW()`);

  } catch (err) {
    console.error('[광고 만료 체크] 오류:', err);
  }
});

// ────────────────────────────────────────────────
// 2️⃣ 1시간 후 브로드캐스트 체크 (매 5분마다)
// ────────────────────────────────────────────────
cron.schedule('*/5 * * * *', async () => {
  console.log('[브로드캐스트 체크] 시작...');

  try {
    // ① 브로드캐스트 시간이 된 레코드 찾기
    const [pendingBroadcasts] = await pool.query(`
      SELECT id, user_id, ad_type, expired_at
      FROM ad_expiry_pending_broadcasts
      WHERE broadcast_scheduled_at <= NOW()
        AND broadcast_sent = FALSE
    `);

    if (pendingBroadcasts.length === 0) {
      console.log('[브로드캐스트 체크] 예정된 브로드캐스트 없음');
      return;
    }

    console.log(`[브로드캐스트 체크] ${pendingBroadcasts.length}개의 브로드캐스트 예정`);

    for (const record of pendingBroadcasts) {
      const { id, user_id, ad_type } = record;

      // ② 해당 광고 슬롯이 다른 유저에 의해 재구매되었는지 확인
      const [[currentAd]] = await pool.query(`
        SELECT user_id
        FROM user_active_ads
        WHERE ad_type = ? AND expires_at > NOW()
        LIMIT 1
      `, [ad_type]);

      if (currentAd) {
        // 다른 유저가 구매했으므로 브로드캐스트 스킵
        await pool.query(`
          UPDATE ad_expiry_pending_broadcasts
          SET broadcast_sent = TRUE, skipped = TRUE
          WHERE id = ?
        `, [id]);

        console.log(`[브로드캐스트 체크] 슬롯 재구매됨 - 브로드캐스트 스킵. ad_type: ${ad_type}`);
        continue;
      }

      // ③ 전체 유저에게 브로드캐스트
      try {
        // 유저 타입의 FCM 토큰 조회 (푸쉬 알람이 활성화된 사용자만)
        const [tokens] = await pool.query(`
          SELECT ft.token
          FROM fcm_tokens ft
          INNER JOIN users u ON CAST(u.id AS CHAR) = CAST(ft.target_id AS CHAR)
          LEFT JOIN alarm_settings als ON als.target_type = 'user' AND CAST(als.target_id AS CHAR) = CAST(ft.target_id AS CHAR)
          WHERE ft.target_type = ?
            AND ft.is_active = 1
            AND u.deleted_at IS NULL
            AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
        `, ['user']);

        const fcmTokens = tokens.map(row => row.token);

        if (fcmTokens.length === 0) {
          console.log(`[브로드캐스트] 전송할 FCM 토큰이 없음 - ad_type: ${ad_type}`);
        } else {
          // FCM 배치 전송
          let successCount = 0;
          let failCount = 0;
          const batchSize = 100;

          console.log(`[브로드캐스트 시작] ad_type: ${ad_type}, 토큰 수: ${fcmTokens.length}`);

          for (let i = 0; i < fcmTokens.length; i += batchSize) {
            const batch = fcmTokens.slice(i, i + batchSize);

            for (const token of batch) {
              try {
                const success = await sendFCMNotification(
                  token,
                  '개인 광고를 등록 할 수 있습니다!',
                  '지금 등록하셔서 나를 소개해 주세요!',
                  { type: 'ad_slot_available', ad_type }
                );
                if (success) successCount++;
                else failCount++;
              } catch (err) {
                failCount++;
              }
            }

            // 배치 간 짧은 대기
            if (i + batchSize < fcmTokens.length) {
              await new Promise(resolve => setTimeout(resolve, 100));
            }
          }

          console.log(`[브로드캐스트 완료] ad_type: ${ad_type}, 성공: ${successCount}, 실패: ${failCount}`);
        }

        await pool.query(`
          UPDATE ad_expiry_pending_broadcasts
          SET broadcast_sent = TRUE
          WHERE id = ?
        `, [id]);

      } catch (broadcastErr) {
        console.error(`[브로드캐스트] 전송 실패 - ad_type: ${ad_type}:`, broadcastErr);
      }
    }

  } catch (err) {
    console.error('[브로드캐스트 체크] 오류:', err);
  }
});

// ────────────────────────────────────────────────
// 3️⃣ 오래된 기록 정리 (매일 새벽 2시)
// ────────────────────────────────────────────────
cron.schedule('0 2 * * *', async () => {
  console.log('[광고 알림 기록 정리] 시작...');

  try {
    // 7일 이전 기록 삭제
    const [result] = await pool.query(`
      DELETE FROM ad_expiry_pending_broadcasts
      WHERE expired_at < DATE_SUB(NOW(), INTERVAL 7 DAY)
    `);

    console.log(`[광고 알림 기록 정리] ${result.affectedRows}개 레코드 삭제 완료`);
  } catch (err) {
    console.error('[광고 알림 기록 정리] 오류:', err);
  }
});

// ════════════════════════════════════════════════
// 기업 광고 만료 알림 시스템
// ════════════════════════════════════════════════

// ────────────────────────────────────────────────
// 4️⃣ 기업 광고 만료 체크 및 즉시 알림 (매 10분마다)
// ────────────────────────────────────────────────
cron.schedule('*/10 * * * *', async () => {
  console.log('[기업 광고 만료 체크] 시작...');

  try {
    // ① 방금 만료된 기업 광고 찾기 (지난 10분 이내에 만료된 것)
    const [expiredAds] = await pool.query(`
      SELECT corp_id, ad_type, expires_at
      FROM corp_active_ads
      WHERE expires_at > DATE_SUB(NOW(), INTERVAL 10 MINUTE)
        AND expires_at <= NOW()
    `);

    if (expiredAds.length === 0) {
      console.log('[기업 광고 만료 체크] 만료된 광고 없음');
      return;
    }

    console.log(`[기업 광고 만료 체크] ${expiredAds.length}개의 만료된 광고 발견`);

    for (const ad of expiredAds) {
      const { corp_id, ad_type, expires_at } = ad;

      // ② 이미 처리된 만료 기록인지 확인
      const [[existing]] = await pool.query(
        `SELECT id FROM corp_ad_expiry_pending_broadcasts
         WHERE corp_id = ? AND ad_type = ? AND expired_at = ?`,
        [corp_id, ad_type, expires_at]
      );

      if (existing) {
        console.log(`[기업 광고 만료 체크] 이미 처리됨 - corp_id: ${corp_id}, ad_type: ${ad_type}`);
        continue;
      }

      // ③ 원래 소유자(기업)에게 즉시 알림 전송
      try {
        const tokens = await getFCMTokens('corp', corp_id);

        if (tokens.length > 0) {
          const hasAlarm = await checkAlarmSettings('corp', corp_id, 'push_alarm_enabled');

          if (hasAlarm) {
            // tokens 배열의 각 토큰에 대해 개별 전송
            for (const token of tokens) {
              await sendFCMNotification(
                token,
                '광고 기한이 종료 되었어요!',
                '재구매를 하여 우리 기업을 구직자에게 소개해 보세요!',
                { type: 'ad_expired', ad_type }
              );
            }
            console.log(`[기업 광고 만료 알림] 전송 성공 - corp_id: ${corp_id}, ad_type: ${ad_type}`);
          } else {
            console.log(`[기업 광고 만료 알림] 알림 설정 꺼짐 - corp_id: ${corp_id}`);
          }
        } else {
          console.log(`[기업 광고 만료 알림] FCM 토큰 없음 - corp_id: ${corp_id}`);
        }
      } catch (notifyErr) {
        console.error(`[기업 광고 만료 알림] 전송 실패 - corp_id: ${corp_id}:`, notifyErr);
      }

      // ④ 1시간 후 브로드캐스트 예약 기록 생성
      await pool.query(`
        INSERT INTO corp_ad_expiry_pending_broadcasts
          (corp_id, ad_type, expired_at, broadcast_scheduled_at)
        VALUES (?, ?, ?, DATE_ADD(NOW(), INTERVAL 1 HOUR))
      `, [corp_id, ad_type, expires_at]);

      console.log(`[기업 광고 만료 체크] 브로드캐스트 예약됨 - corp_id: ${corp_id}, ad_type: ${ad_type}`);
    }

    // ⑤ 만료된 기업 광고 삭제
    await pool.query(`DELETE FROM corp_active_ads WHERE expires_at <= NOW()`);

  } catch (err) {
    console.error('[기업 광고 만료 체크] 오류:', err);
  }
});

// ────────────────────────────────────────────────
// 5️⃣ 기업 브로드캐스트 체크 (매 5분마다)
// ────────────────────────────────────────────────
cron.schedule('*/5 * * * *', async () => {
  console.log('[기업 브로드캐스트 체크] 시작...');

  try {
    // ① 브로드캐스트 시간이 된 레코드 찾기
    const [pendingBroadcasts] = await pool.query(`
      SELECT id, corp_id, ad_type, expired_at
      FROM corp_ad_expiry_pending_broadcasts
      WHERE broadcast_scheduled_at <= NOW()
        AND broadcast_sent = FALSE
    `);

    if (pendingBroadcasts.length === 0) {
      console.log('[기업 브로드캐스트 체크] 예정된 브로드캐스트 없음');
      return;
    }

    console.log(`[기업 브로드캐스트 체크] ${pendingBroadcasts.length}개의 브로드캐스트 예정`);

    for (const record of pendingBroadcasts) {
      const { id, corp_id, ad_type } = record;

      // ② 해당 광고 슬롯이 다른 기업에 의해 재구매되었는지 확인
      const [[currentAd]] = await pool.query(`
        SELECT corp_id
        FROM corp_active_ads
        WHERE ad_type = ? AND expires_at > NOW()
        LIMIT 1
      `, [ad_type]);

      if (currentAd) {
        // 다른 기업이 구매했으므로 브로드캐스트 스킵
        await pool.query(`
          UPDATE corp_ad_expiry_pending_broadcasts
          SET broadcast_sent = TRUE, skipped = TRUE
          WHERE id = ?
        `, [id]);

        console.log(`[기업 브로드캐스트 체크] 슬롯 재구매됨 - 브로드캐스트 스킵. ad_type: ${ad_type}`);
        continue;
      }

      // ③ 전체 기업에게 브로드캐스트
      try {
        // 기업 타입의 FCM 토큰 조회 (푸쉬 알람이 활성화된 기업만)
        const [tokens] = await pool.query(`
          SELECT ft.token
          FROM fcm_tokens ft
          INNER JOIN company c ON CAST(c.id AS CHAR) = CAST(ft.target_id AS CHAR)
          LEFT JOIN alarm_settings als ON als.target_type = 'corp' AND CAST(als.target_id AS CHAR) = CAST(ft.target_id AS CHAR)
          WHERE ft.target_type = ?
            AND ft.is_active = 1
            AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
        `, ['corp']);

        const fcmTokens = tokens.map(row => row.token);

        if (fcmTokens.length === 0) {
          console.log(`[기업 브로드캐스트] 전송할 FCM 토큰이 없음 - ad_type: ${ad_type}`);
        } else {
          // FCM 배치 전송
          let successCount = 0;
          let failCount = 0;
          const batchSize = 100;

          console.log(`[기업 브로드캐스트 시작] ad_type: ${ad_type}, 토큰 수: ${fcmTokens.length}`);

          for (let i = 0; i < fcmTokens.length; i += batchSize) {
            const batch = fcmTokens.slice(i, i + batchSize);

            for (const token of batch) {
              try {
                const success = await sendFCMNotification(
                  token,
                  '기업 광고를 등록 할 수 있습니다!',
                  '지금 등록하셔서 우리 기업을 소개해 주세요!',
                  { type: 'ad_slot_available', ad_type }
                );
                if (success) successCount++;
                else failCount++;
              } catch (err) {
                failCount++;
              }
            }

            // 배치 간 짧은 대기
            if (i + batchSize < fcmTokens.length) {
              await new Promise(resolve => setTimeout(resolve, 100));
            }
          }

          console.log(`[기업 브로드캐스트 완료] ad_type: ${ad_type}, 성공: ${successCount}, 실패: ${failCount}`);
        }

        await pool.query(`
          UPDATE corp_ad_expiry_pending_broadcasts
          SET broadcast_sent = TRUE
          WHERE id = ?
        `, [id]);

      } catch (broadcastErr) {
        console.error(`[기업 브로드캐스트] 전송 실패 - ad_type: ${ad_type}:`, broadcastErr);
      }
    }

  } catch (err) {
    console.error('[기업 브로드캐스트 체크] 오류:', err);
  }
});

// ────────────────────────────────────────────────
// 6️⃣ 기업 광고 기록 정리 (매일 새벽 2시)
// ────────────────────────────────────────────────
cron.schedule('0 2 * * *', async () => {
  console.log('[기업 광고 알림 기록 정리] 시작...');

  try {
    // 7일 이전 기록 삭제
    const [result] = await pool.query(`
      DELETE FROM corp_ad_expiry_pending_broadcasts
      WHERE expired_at < DATE_SUB(NOW(), INTERVAL 7 DAY)
    `);

    console.log(`[기업 광고 알림 기록 정리] ${result.affectedRows}개 레코드 삭제 완료`);
  } catch (err) {
    console.error('[기업 광고 알림 기록 정리] 오류:', err);
  }
});

console.log('[광고 만료 알림 시스템] 초기화 완료');
console.log('  ┌─ 유저 광고');
console.log('  │  - 만료 체크: 매 10분');
console.log('  │  - 브로드캐스트 체크: 매 5분');
console.log('  │  - 기록 정리: 매일 새벽 2시');
console.log('  └─ 기업 광고');
console.log('     - 만료 체크: 매 10분');
console.log('     - 브로드캐스트 체크: 매 5분');
console.log('     - 기록 정리: 매일 새벽 2시');
