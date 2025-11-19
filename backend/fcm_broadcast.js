// fcm_broadcast.js - FCM 브로드캐스트 기능
// 전체 유저/기업에게 공지사항 푸시 알림 일괄 전송
// POST /fcm/broadcast - 대상 유형(user/corp/all) 선택하여 브로드캐스트
const express = require('express');
const router = express.Router();
const db = require('./db');
const { sendFCMNotification } = require('./fcm_utils');

const FCM_PROXY_URL = 'https://fcm-proxy-grm5ks25ga-du.a.run.app';

// ✅ POST /fcm/broadcast - 전체 공지 발송
router.post('/broadcast', async (req, res) => {
  const {
    target_type,    // 'all', 'user', 'corp'
    title,
    body,
    data,
    admin_id        // 관리자 ID (보안을 위해)
  } = req.body;

  // 필수 필드 검증
  if (!title || !body || !target_type) {
    return res.status(400).json({
      success: false,
      message: 'title, body, target_type은 필수입니다.',
    });
  }

  // 관리자 권한 검증 (필요시)
  if (!admin_id) {
    return res.status(401).json({
      success: false,
      message: '관리자 권한이 필요합니다.',
    });
  }

  try {
    let fcmTokens = [];
    let targetCount = 0;

    // 대상별 FCM 토큰 조회
    if (target_type === 'all') {
      // 전체 회원 (개인 + 기업) - 푸쉬 알람이 활성화된 사용자만
      const [tokens] = await db.query(`
        SELECT ft.token
        FROM fcm_tokens ft
        LEFT JOIN alarm_settings als ON (
          (ft.target_type = 'user' AND als.target_type = 'user' AND als.target_id = ft.target_id) OR
          (ft.target_type = 'corp' AND als.target_type = 'corp' AND als.target_id = ft.target_id)
        )
        LEFT JOIN users u ON (ft.target_type = 'user' AND u.id = ft.target_id)
        LEFT JOIN company c ON (ft.target_type = 'corp' AND c.id = ft.target_id)
        WHERE ft.is_active = 1
        AND (u.deleted_at IS NULL OR ft.target_type = 'corp')
        AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
      `);
      fcmTokens = tokens.map(row => row.token);

      // 전체 회원 수 조회
      const [userCount] = await db.query('SELECT COUNT(*) as count FROM users WHERE deleted_at IS NULL');
      const [corpCount] = await db.query('SELECT COUNT(*) as count FROM company');
      targetCount = userCount[0].count + corpCount[0].count;

    } else if (target_type === 'user') {
      // 개인 회원만 - 푸쉬 알람이 활성화된 사용자만
      const [tokens] = await db.query(`
        SELECT ft.token
        FROM fcm_tokens ft
        JOIN users u ON u.id = ft.target_id
        LEFT JOIN alarm_settings als ON als.target_type = 'user' AND als.target_id = ft.target_id
        WHERE ft.target_type = 'user' AND ft.is_active = 1 AND u.deleted_at IS NULL
        AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
      `);
      fcmTokens = tokens.map(row => row.token);

      const [userCount] = await db.query('SELECT COUNT(*) as count FROM users WHERE deleted_at IS NULL');
      targetCount = userCount[0].count;

    } else if (target_type === 'corp') {
      // 기업 회원만 - 푸쉬 알람이 활성화된 기업만
      const [tokens] = await db.query(`
        SELECT ft.token
        FROM fcm_tokens ft
        JOIN company c ON c.id = ft.target_id
        LEFT JOIN alarm_settings als ON als.target_type = 'corp' AND als.target_id = ft.target_id
        WHERE ft.target_type = 'corp' AND ft.is_active = 1
        AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
      `);
      fcmTokens = tokens.map(row => row.token);

      const [corpCount] = await db.query('SELECT COUNT(*) as count FROM company');
      targetCount = corpCount[0].count;

    } else {
      return res.status(400).json({
        success: false,
        message: 'target_type은 all, user, corp 중 하나여야 합니다.',
      });
    }

    if (fcmTokens.length === 0) {
      return res.status(404).json({
        success: false,
        message: '전송할 FCM 토큰이 없습니다.',
      });
    }

    // FCM 배치 전송
    let successCount = 0;
    let failCount = 0;
    const batchSize = 100; // 배치 단위

    console.log(`[전체 공지 시작] 대상: ${target_type}, 토큰 수: ${fcmTokens.length}, 전체 회원: ${targetCount}`);

    // 배치별로 FCM 전송
    for (let i = 0; i < fcmTokens.length; i += batchSize) {
      const batch = fcmTokens.slice(i, i + batchSize);

      // 배치 내 토큰들을 순차적으로 전송
      for (const token of batch) {
        try {
          const success = await sendFCMNotification(token, title, body, data || {});
          if (success) {
            successCount++;
          } else {
            failCount++;
          }
        } catch (err) {
          console.error(`[FCM 전송 실패] 토큰: ${token.substring(0, 20)}...`, err.message);
          failCount++;
        }
      }

      // 배치 간 짧은 대기 (API 제한 방지)
      if (i + batchSize < fcmTokens.length) {
        await new Promise(resolve => setTimeout(resolve, 100));
      }
    }

    // 공지 전송 로그 저장
    await db.query(`
      INSERT INTO broadcast_logs (
        admin_id, target_type, title, body,
        total_tokens, success_count, fail_count,
        created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, NOW())
    `, [admin_id, target_type, title, body, fcmTokens.length, successCount, failCount]);

    console.log(`[전체 공지 완료] 성공: ${successCount}, 실패: ${failCount}`);

    res.json({
      success: true,
      message: '전체 공지가 발송되었습니다.',
      result: {
        target_type,
        total_members: targetCount,
        total_tokens: fcmTokens.length,
        success_count: successCount,
        fail_count: failCount,
        success_rate: `${((successCount / fcmTokens.length) * 100).toFixed(1)}%`
      }
    });

  } catch (err) {
    console.error('[전체 공지 발송 오류]', err);
    res.status(500).json({
      success: false,
      message: '전체 공지 발송에 실패했습니다.',
      error: err.message
    });
  }
});

// ✅ GET /fcm/broadcast/logs - 공지 발송 내역 조회
router.get('/broadcast/logs', async (req, res) => {
  const { page = 1, limit = 20 } = req.query;
  const offset = (page - 1) * limit;

  try {
    const [logs] = await db.query(`
      SELECT
        id, admin_id, target_type, title, body,
        total_tokens, success_count, fail_count,
        ROUND((success_count / total_tokens * 100), 1) as success_rate,
        created_at
      FROM broadcast_logs
      ORDER BY created_at DESC
      LIMIT ? OFFSET ?
    `, [parseInt(limit), parseInt(offset)]);

    const [countResult] = await db.query('SELECT COUNT(*) as total FROM broadcast_logs');
    const totalCount = countResult[0].total;

    res.json({
      success: true,
      data: {
        logs,
        pagination: {
          current_page: parseInt(page),
          total_pages: Math.ceil(totalCount / limit),
          total_count: totalCount,
          per_page: parseInt(limit)
        }
      }
    });

  } catch (err) {
    console.error('[공지 내역 조회 오류]', err);
    res.status(500).json({
      success: false,
      message: '공지 내역 조회에 실패했습니다.',
      error: err.message
    });
  }
});

// ✅ GET /fcm/broadcast/stats - 전송 대상 통계
router.get('/broadcast/stats', async (req, res) => {
  try {
    // 회원 수 통계
    const [userCount] = await db.query('SELECT COUNT(*) as count FROM users WHERE deleted_at IS NULL');
    const [corpCount] = await db.query('SELECT COUNT(*) as count FROM company');

    // FCM 토큰 통계 (푸쉬 알람 활성화된 사용자만)
    const [userTokens] = await db.query(`
      SELECT COUNT(*) as count FROM fcm_tokens ft
      JOIN users u ON u.id = ft.target_id
      LEFT JOIN alarm_settings als ON als.target_type = 'user' AND als.target_id = ft.target_id
      WHERE ft.target_type = 'user' AND ft.is_active = 1 AND u.deleted_at IS NULL
      AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
    `);

    const [corpTokens] = await db.query(`
      SELECT COUNT(*) as count FROM fcm_tokens ft
      JOIN company c ON c.id = ft.target_id
      LEFT JOIN alarm_settings als ON als.target_type = 'corp' AND als.target_id = ft.target_id
      WHERE ft.target_type = 'corp' AND ft.is_active = 1
      AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
    `);

    const [totalTokens] = await db.query(`
      SELECT COUNT(*) as count FROM fcm_tokens ft
      LEFT JOIN alarm_settings als ON (
        (ft.target_type = 'user' AND als.target_type = 'user' AND als.target_id = ft.target_id) OR
        (ft.target_type = 'corp' AND als.target_type = 'corp' AND als.target_id = ft.target_id)
      )
      LEFT JOIN users u ON (ft.target_type = 'user' AND u.id = ft.target_id)
      WHERE ft.is_active = 1
      AND (u.deleted_at IS NULL OR ft.target_type = 'corp')
      AND (als.push_alarm_enabled = 1 OR als.push_alarm_enabled IS NULL)
    `);

    res.json({
      success: true,
      data: {
        members: {
          total: userCount[0].count + corpCount[0].count,
          users: userCount[0].count,
          companies: corpCount[0].count
        },
        fcm_tokens: {
          total: totalTokens[0].count,
          users: userTokens[0].count,
          companies: corpTokens[0].count,
          coverage: {
            users: userCount[0].count > 0 ? `${((userTokens[0].count / userCount[0].count) * 100).toFixed(1)}%` : '0%',
            companies: corpCount[0].count > 0 ? `${((corpTokens[0].count / corpCount[0].count) * 100).toFixed(1)}%` : '0%',
            total: (userCount[0].count + corpCount[0].count) > 0 ?
              `${((totalTokens[0].count / (userCount[0].count + corpCount[0].count)) * 100).toFixed(1)}%` : '0%'
          }
        }
      }
    });

  } catch (err) {
    console.error('[전송 대상 통계 오류]', err);
    res.status(500).json({
      success: false,
      message: '통계 조회에 실패했습니다.',
      error: err.message
    });
  }
});

// ✅ POST /fcm/force-update - 강제 업데이트 푸시 발송
router.post('/force-update', async (req, res) => {
  const {
    minimum_version,  // 최소 요구 버전 (예: "1.5.2+9")
    admin_id          // 관리자 ID (보안을 위해)
  } = req.body;

  // 필수 필드 검증
  if (!minimum_version) {
    return res.status(400).json({
      success: false,
      message: 'minimum_version은 필수입니다.',
    });
  }

  // 관리자 권한 검증 (필요시)
  if (!admin_id) {
    return res.status(401).json({
      success: false,
      message: '관리자 권한이 필요합니다.',
    });
  }

  try {
    // 전체 회원 (개인 + 기업)의 FCM 토큰 조회
    const [tokens] = await db.query(`
      SELECT ft.token
      FROM fcm_tokens ft
      LEFT JOIN users u ON (ft.target_type = 'user' AND u.id = ft.target_id)
      WHERE ft.is_active = 1
      AND (u.deleted_at IS NULL OR ft.target_type = 'corp')
    `);

    const fcmTokens = tokens.map(row => row.token);

    if (fcmTokens.length === 0) {
      return res.status(404).json({
        success: false,
        message: '전송할 FCM 토큰이 없습니다.',
      });
    }

    // FCM 배치 전송
    let successCount = 0;
    let failCount = 0;
    const batchSize = 100; // 배치 단위

    const title = '앱 업데이트 필요';
    const body = '새로운 버전이 출시되었습니다. 최신 버전으로 업데이트해 주세요.';
    const data = {
      type: 'FORCE_UPDATE',
      minimum_version: String(minimum_version)
    };

    console.log(`[강제 업데이트 푸시 시작] 최소 버전: ${minimum_version}, 토큰 수: ${fcmTokens.length}`);

    // 배치별로 FCM 전송
    for (let i = 0; i < fcmTokens.length; i += batchSize) {
      const batch = fcmTokens.slice(i, i + batchSize);

      // 배치 내 토큰들을 순차적으로 전송
      for (const token of batch) {
        try {
          const success = await sendFCMNotification(token, title, body, data);
          if (success) {
            successCount++;
          } else {
            failCount++;
          }
        } catch (err) {
          console.error(`[FCM 전송 실패] 토큰: ${token.substring(0, 20)}...`, err.message);
          failCount++;
        }
      }

      // 배치 간 짧은 대기 (API 제한 방지)
      if (i + batchSize < fcmTokens.length) {
        await new Promise(resolve => setTimeout(resolve, 100));
      }
    }

    // 강제 업데이트 로그 저장
    await db.query(`
      INSERT INTO broadcast_logs (
        admin_id, target_type, title, body,
        total_tokens, success_count, fail_count,
        created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, NOW())
    `, [admin_id, 'force_update', title, body, fcmTokens.length, successCount, failCount]);

    console.log(`[강제 업데이트 푸시 완료] 성공: ${successCount}, 실패: ${failCount}`);

    res.json({
      success: true,
      message: '강제 업데이트 푸시가 발송되었습니다.',
      result: {
        minimum_version,
        total_tokens: fcmTokens.length,
        success_count: successCount,
        fail_count: failCount,
        success_rate: `${((successCount / fcmTokens.length) * 100).toFixed(1)}%`
      }
    });

  } catch (err) {
    console.error('[강제 업데이트 푸시 오류]', err);
    res.status(500).json({
      success: false,
      message: '강제 업데이트 푸시 발송에 실패했습니다.',
      error: err.message
    });
  }
});

module.exports = router;