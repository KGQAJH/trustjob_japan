const cron = require('node-cron');
const express = require('express');
const router = express.Router();
const pool = require('./db');
const { sendFCMNotification } = require('./fcm_utils');

/**
 * 카드 리셋 알림 시스템 v3.0
 *
 * 1. 12시간마다 반복 알림 (앱을 안 열어도 계속 전송)
 * 2. 15일 미접속 사용자 리마인더
 */

// ════════════════════════════════════════════════
// API: 카드 로드 시간 기록
// ════════════════════════════════════════════════

/**
 * POST /card_load/record
 * 카드 로드 시 호출하여 시간 기록
 * Body: { target_type: 'user' | 'corp', target_id: number, is_manual_reset?: boolean }
 *
 * ✅ 동작 방식:
 *    - 카드 로드 시 last_load_time 및 last_notification_time 초기화
 *    - 12시간 경과 시 알림 전송, 이후 12시간마다 반복
 */
router.post('/record', async (req, res) => {
  const { target_type, target_id, is_manual_reset } = req.body;

  if (!target_type || !target_id) {
    return res.status(400).json({ success: false, message: 'target_type, target_id 필요' });
  }

  if (!['user', 'corp'].includes(target_type)) {
    return res.status(400).json({ success: false, message: 'target_type은 user 또는 corp' });
  }

  try {
    // ✅ 카드 로드 시 last_load_time 업데이트 + last_notification_time도 현재로 리셋
    // (앱을 열면 12시간 타이머 새로 시작)
    await pool.query(`
      INSERT INTO card_load_times (target_type, target_id, last_load_time, last_notification_time, notification_sent)
      VALUES (?, ?, NOW(), NOW(), 0)
      ON DUPLICATE KEY UPDATE
        last_load_time = NOW(),
        last_notification_time = NOW(),
        notification_sent = 0
    `, [target_type, target_id]);

    console.log(`[카드 로드] ${target_type}:${target_id} 시간 기록 (12시간 타이머 시작)`);
    return res.json({ success: true, recorded: true, message: '카드 로드 기록 완료' });

  } catch (err) {
    console.error('[카드 로드 기록] 오류:', err);
    return res.status(500).json({ success: false, message: '서버 오류' });
  }
});

/**
 * GET /card_load/status
 * 카드 리셋 상태 조회 (남은 시간 등)
 * Query: target_type, target_id
 */
router.get('/status', async (req, res) => {
  const { target_type, target_id } = req.query;

  if (!target_type || !target_id) {
    return res.status(400).json({ success: false, message: 'target_type, target_id 필요' });
  }

  try {
    const [[row]] = await pool.query(`
      SELECT
        last_load_time,
        last_notification_time,
        TIMESTAMPDIFF(SECOND, last_load_time, NOW()) as seconds_elapsed,
        (12 * 60 * 60) - TIMESTAMPDIFF(SECOND, last_notification_time, NOW()) as seconds_remaining
      FROM card_load_times
      WHERE target_type = ? AND target_id = ?
    `, [target_type, target_id]);

    if (!row) {
      return res.json({ success: true, data: null });
    }

    return res.json({
      success: true,
      data: {
        last_load_time: row.last_load_time,
        last_notification_time: row.last_notification_time,
        seconds_elapsed: row.seconds_elapsed,
        seconds_remaining: Math.max(0, row.seconds_remaining),
        is_reset_available: row.seconds_remaining <= 0
      }
    });
  } catch (err) {
    console.error('[카드 상태 조회] 오류:', err);
    return res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// ════════════════════════════════════════════════
// 스케줄러 1: 매 시간 12시간 경과자에게 반복 알림
// ════════════════════════════════════════════════

/**
 * 매 시간 정각에 실행
 * 마지막 알림 전송 후 12시간 경과 시 다시 전송 (무한 반복)
 */
cron.schedule('0 * * * *', async () => {
  console.log('[카드 리셋 알림] 스케줄러 실행...');

  await sendCardResetNotifications('user');
  await sendCardResetNotifications('corp');
});

/**
 * 12시간 경과한 유저/기업에게 카드 리셋 알림 전송 (반복)
 * - last_notification_time 기준으로 12시간 경과 시 전송
 * - 전송 후 last_notification_time 업데이트 (다음 12시간 후 다시 전송)
 */
async function sendCardResetNotifications(targetType) {
  const label = targetType === 'user' ? '유저' : '기업';
  console.log(`[${label} 카드 리셋 알림] 시작...`);

  try {
    // 마지막 알림 후 12시간 경과 + FCM 토큰 활성화 + 푸시 알림 활성화된 대상 조회
    const joinTable = targetType === 'user' ? 'users u' : 'company c';
    const joinCondition = targetType === 'user'
      ? 'ON CAST(u.id AS CHAR) = CAST(clt.target_id AS CHAR)'
      : 'ON CAST(c.id AS CHAR) = CAST(clt.target_id AS CHAR)';
    const deleteCondition = targetType === 'user' ? 'AND u.deleted_at IS NULL' : '';

    const [targets] = await pool.query(`
      SELECT DISTINCT
        clt.target_id,
        clt.last_load_time,
        clt.last_notification_time,
        ft.token
      FROM card_load_times clt
      INNER JOIN fcm_tokens ft
        ON ft.target_type = ?
        AND CAST(ft.target_id AS CHAR) = CAST(clt.target_id AS CHAR)
        AND ft.is_active = 1
      INNER JOIN ${joinTable} ${joinCondition} ${deleteCondition}
      LEFT JOIN alarm_settings als
        ON als.target_type = ?
        AND CAST(als.target_id AS CHAR) = CAST(clt.target_id AS CHAR)
      WHERE clt.target_type = ?
        AND (
          clt.last_notification_time IS NULL
          OR clt.last_notification_time <= NOW() - INTERVAL 12 HOUR
        )
        AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
    `, [targetType, targetType, targetType]);

    console.log(`[${label} 카드 리셋 알림] 대상: ${targets.length}명`);

    if (targets.length === 0) {
      return;
    }

    let successCount = 0;
    let failCount = 0;

    // 알림 메시지 설정
    const title = targetType === 'user'
      ? '새로운 매칭 카드가 도착했어요!'
      : '새로운 인재 카드가 도착했어요!';
    const body = targetType === 'user'
      ? '오늘의 추천 기업을 확인해보세요.'
      : '오늘의 추천 인재를 확인해보세요.';

    // 중복 방지를 위해 target_id별로 그룹화
    const targetMap = new Map();
    for (const target of targets) {
      if (!targetMap.has(target.target_id)) {
        targetMap.set(target.target_id, []);
      }
      targetMap.get(target.target_id).push(target.token);
    }

    for (const [targetId, tokens] of targetMap) {
      try {
        let sent = false;
        for (const token of tokens) {
          const result = await sendFCMNotification(
            token,
            title,
            body,
            { type: 'card_reset', target_type: targetType }
          );

          if (result && result.success) {
            sent = true;
          }
        }

        if (sent) {
          successCount++;
          // ✅ 알림 전송 성공 시 last_notification_time 업데이트 (다음 12시간 후 다시 전송)
          await pool.query(`
            UPDATE card_load_times
            SET last_notification_time = NOW()
            WHERE target_type = ? AND target_id = ?
          `, [targetType, targetId]);
        } else {
          failCount++;
        }
      } catch (err) {
        failCount++;
        console.error(`[${label} 알림 실패] target_id=${targetId}:`, err.message);
      }
    }

    console.log(`[${label} 카드 리셋 알림] 완료 - 성공: ${successCount}, 실패: ${failCount}`);
  } catch (err) {
    console.error(`[${label} 카드 리셋 알림] 오류:`, err);
  }
}

// ════════════════════════════════════════════════
// 스케줄러 2: 매일 오전 10시 - 15일 미접속 리마인더
// ════════════════════════════════════════════════

/**
 * 매일 오전 10시에 실행 (한국 시간)
 * 15일 이상 미접속 사용자에게 리마인드 알림
 */
cron.schedule('0 10 * * *', async () => {
  console.log('[15일 미접속 리마인더] 스케줄러 실행...');

  await sendInactiveUserReminder('user');
  await sendInactiveUserReminder('corp');
}, {
  timezone: 'Asia/Seoul'
});

/**
 * 15일 이상 미접속 사용자에게 리마인드 알림 전송
 * - 마지막 카드 로드 후 15일 경과
 * - 리마인더는 7일에 1회만 전송 (스팸 방지)
 */
async function sendInactiveUserReminder(targetType) {
  const label = targetType === 'user' ? '유저' : '기업';
  console.log(`[${label} 미접속 리마인더] 시작...`);

  try {
    const joinTable = targetType === 'user' ? 'users u' : 'company c';
    const joinCondition = targetType === 'user'
      ? 'ON CAST(u.id AS CHAR) = CAST(clt.target_id AS CHAR)'
      : 'ON CAST(c.id AS CHAR) = CAST(clt.target_id AS CHAR)';
    const deleteCondition = targetType === 'user' ? 'AND u.deleted_at IS NULL' : '';

    // 15일 이상 미접속 + 7일 내 리마인더 미전송 사용자 조회
    const [targets] = await pool.query(`
      SELECT DISTINCT
        clt.target_id,
        clt.last_load_time,
        clt.last_reminder_time,
        DATEDIFF(NOW(), clt.last_load_time) as days_inactive,
        ft.token
      FROM card_load_times clt
      INNER JOIN fcm_tokens ft
        ON ft.target_type = ?
        AND CAST(ft.target_id AS CHAR) = CAST(clt.target_id AS CHAR)
        AND ft.is_active = 1
      INNER JOIN ${joinTable} ${joinCondition} ${deleteCondition}
      LEFT JOIN alarm_settings als
        ON als.target_type = ?
        AND CAST(als.target_id AS CHAR) = CAST(clt.target_id AS CHAR)
      WHERE clt.target_type = ?
        AND clt.last_load_time <= NOW() - INTERVAL 15 DAY
        AND (
          clt.last_reminder_time IS NULL
          OR clt.last_reminder_time <= NOW() - INTERVAL 7 DAY
        )
        AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
    `, [targetType, targetType, targetType]);

    console.log(`[${label} 미접속 리마인더] 대상: ${targets.length}명`);

    if (targets.length === 0) {
      return;
    }

    let successCount = 0;
    let failCount = 0;

    // 리마인더 메시지 설정
    const title = '사잇이 기다리고 있어요!';
    const body = targetType === 'user'
      ? '새로운 채용 기회가 많이 쌓였어요. 지금 확인해보세요!'
      : '새로운 인재들이 기다리고 있어요. 지금 확인해보세요!';

    // 중복 방지를 위해 target_id별로 그룹화
    const targetMap = new Map();
    for (const target of targets) {
      if (!targetMap.has(target.target_id)) {
        targetMap.set(target.target_id, { tokens: [], days: target.days_inactive });
      }
      targetMap.get(target.target_id).tokens.push(target.token);
    }

    for (const [targetId, data] of targetMap) {
      try {
        let sent = false;
        for (const token of data.tokens) {
          const result = await sendFCMNotification(
            token,
            title,
            body,
            { type: 'inactive_reminder', target_type: targetType, days_inactive: String(data.days) }
          );

          if (result && result.success) {
            sent = true;
          }
        }

        if (sent) {
          successCount++;
          // ✅ 리마인더 전송 성공 시 last_reminder_time 업데이트 (7일 후 다시 전송 가능)
          await pool.query(`
            UPDATE card_load_times
            SET last_reminder_time = NOW()
            WHERE target_type = ? AND target_id = ?
          `, [targetType, targetId]);
        } else {
          failCount++;
        }
      } catch (err) {
        failCount++;
        console.error(`[${label} 리마인더 실패] target_id=${targetId}:`, err.message);
      }
    }

    console.log(`[${label} 미접속 리마인더] 완료 - 성공: ${successCount}, 실패: ${failCount}`);
  } catch (err) {
    console.error(`[${label} 미접속 리마인더] 오류:`, err);
  }
}

// ════════════════════════════════════════════════
// 수동 테스트용 함수
// ════════════════════════════════════════════════

async function runManualCheck() {
  console.log('[수동 실행] 카드 리셋 알림 체크...');
  await sendCardResetNotifications('user');
  await sendCardResetNotifications('corp');
}

async function runManualReminder() {
  console.log('[수동 실행] 15일 미접속 리마인더 체크...');
  await sendInactiveUserReminder('user');
  await sendInactiveUserReminder('corp');
}

console.log('[카드 리셋 알림 시스템 v3.0] 초기화 완료');
console.log('  - 카드 로드 기록: POST /card_load/record');
console.log('  - 상태 조회: GET /card_load/status');
console.log('  - 12시간 반복 알림: 매 시간 정각 실행');
console.log('  - 15일 미접속 리마인더: 매일 오전 10시 실행');

module.exports = router;
module.exports.runManualCheck = runManualCheck;
module.exports.runManualReminder = runManualReminder;
