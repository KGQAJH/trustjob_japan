const cron = require('node-cron');
const express = require('express');
const router = express.Router();
const pool = require('./db');
const { sendFCMNotification } = require('./fcm_utils');

/**
 * 카드 리셋 알림 시스템 v2.0
 *
 * 개인별 카드 로드 시간 기준 12시간 후 푸시 알림 전송
 * - 카드 로드 시 last_load_time 저장
 * - 매 시간 스케줄러가 12시간 경과한 사용자에게만 알림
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
 *    - 일반 로드: 12시간 경과 시에만 푸시 알림 전송
 *    - 다시 뽑기 (is_manual_reset=true): 타이머 리셋하되 해당 주기 알림 건너뛰기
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
    const TWELVE_HOURS_IN_SECONDS = 12 * 60 * 60;

    // ✅ 다시 뽑기 (수동 리셋) - 타이머 리셋하되 알림은 건너뜀
    if (is_manual_reset) {
      await pool.query(`
        INSERT INTO card_load_times (target_type, target_id, last_load_time, notification_sent)
        VALUES (?, ?, NOW(), 1)
        ON DUPLICATE KEY UPDATE
          last_load_time = NOW(),
          notification_sent = 1
      `, [target_type, target_id]);

      console.log(`[카드 로드] ${target_type}:${target_id} 다시 뽑기 - 타이머 리셋 (알림 건너뜀)`);
      return res.json({ success: true, recorded: true, message: '다시 뽑기 - 알림 없이 새 주기 시작' });
    }

    // ✅ 일반 로드 - 기존 기록 확인
    const [[existing]] = await pool.query(`
      SELECT
        last_load_time,
        notification_sent,
        TIMESTAMPDIFF(SECOND, last_load_time, NOW()) as seconds_elapsed
      FROM card_load_times
      WHERE target_type = ? AND target_id = ?
    `, [target_type, target_id]);

    // 기록이 없거나, 12시간 경과했거나, 알림이 이미 전송된 경우에만 시간 업데이트
    if (!existing ||
        existing.seconds_elapsed >= TWELVE_HOURS_IN_SECONDS ||
        existing.notification_sent === 1) {

      await pool.query(`
        INSERT INTO card_load_times (target_type, target_id, last_load_time, notification_sent)
        VALUES (?, ?, NOW(), 0)
        ON DUPLICATE KEY UPDATE
          last_load_time = NOW(),
          notification_sent = 0
      `, [target_type, target_id]);

      console.log(`[카드 로드] ${target_type}:${target_id} 시간 기록 (새 주기 시작 - 12시간 후 알림 예정)`);
      return res.json({ success: true, recorded: true, message: '새 12시간 주기 시작' });
    } else {
      // 12시간 이내 재진입 - 기존 시간 유지
      const remainingSeconds = TWELVE_HOURS_IN_SECONDS - existing.seconds_elapsed;
      const remainingHours = Math.floor(remainingSeconds / 3600);
      const remainingMinutes = Math.floor((remainingSeconds % 3600) / 60);

      console.log(`[카드 로드] ${target_type}:${target_id} 기존 시간 유지 (남은 시간: ${remainingHours}시간 ${remainingMinutes}분)`);
      return res.json({
        success: true,
        recorded: false,
        message: '기존 시간 유지',
        remaining_seconds: remainingSeconds
      });
    }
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
        TIMESTAMPDIFF(SECOND, last_load_time, NOW()) as seconds_elapsed,
        (12 * 60 * 60) - TIMESTAMPDIFF(SECOND, last_load_time, NOW()) as seconds_remaining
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
// 스케줄러: 매 시간 12시간 경과자에게 알림
// ════════════════════════════════════════════════

/**
 * 매 시간 정각에 실행 (예: 1시, 2시, 3시...)
 * 12시간 경과 + 알림 미전송 사용자에게 푸시
 */
cron.schedule('0 * * * *', async () => {
  console.log('[카드 리셋 알림] 스케줄러 실행...');

  await sendCardResetNotifications('user');
  await sendCardResetNotifications('corp');
});

/**
 * 12시간 경과한 유저/기업에게 카드 리셋 알림 전송
 */
async function sendCardResetNotifications(targetType) {
  const label = targetType === 'user' ? '유저' : '기업';
  console.log(`[${label} 카드 리셋 알림] 시작...`);

  try {
    // 12시간 경과 + 알림 미전송 + 푸시 알림 활성화된 대상 조회
    const joinTable = targetType === 'user' ? 'users u' : 'company c';
    const joinCondition = targetType === 'user'
      ? 'ON CAST(u.id AS CHAR) = CAST(clt.target_id AS CHAR)'
      : 'ON CAST(c.id AS CHAR) = CAST(clt.target_id AS CHAR)';
    const deleteCondition = targetType === 'user' ? 'AND u.deleted_at IS NULL' : '';

    const [targets] = await pool.query(`
      SELECT DISTINCT
        clt.target_id,
        clt.last_load_time,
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
        AND clt.notification_sent = 0
        AND clt.last_load_time <= NOW() - INTERVAL 12 HOUR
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

    for (const target of targets) {
      try {
        const success = await sendFCMNotification(
          target.token,
          title,
          body,
          { type: 'card_reset', target_type: targetType }
        );

        if (success) {
          successCount++;
          // 알림 전송 성공 시 notification_sent = 1로 업데이트
          await pool.query(`
            UPDATE card_load_times
            SET notification_sent = 1
            WHERE target_type = ? AND target_id = ?
          `, [targetType, target.target_id]);
        } else {
          failCount++;
        }
      } catch (err) {
        failCount++;
        console.error(`[${label} 알림 실패] target_id=${target.target_id}:`, err.message);
      }
    }

    console.log(`[${label} 카드 리셋 알림] 완료 - 성공: ${successCount}, 실패: ${failCount}`);
  } catch (err) {
    console.error(`[${label} 카드 리셋 알림] 오류:`, err);
  }
}

// 수동 테스트용 함수 export
async function runManualCheck() {
  console.log('[수동 실행] 카드 리셋 알림 체크...');
  await sendCardResetNotifications('user');
  await sendCardResetNotifications('corp');
}

console.log('[카드 리셋 알림 시스템 v2.0] 초기화 완료');
console.log('  - 카드 로드 기록: POST /card_load/record');
console.log('  - 상태 조회: GET /card_load/status');
console.log('  - 스케줄러: 매 시간 정각 실행');

module.exports = router;
module.exports.runManualCheck = runManualCheck;
