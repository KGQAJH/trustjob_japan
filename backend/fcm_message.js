// fcm_message.js - FCM 메시지 관련 API
// 특정 유저/기업에게 개별 푸시 알림 전송
// POST /fcm/send - 알람 설정 확인 후 FCM 토큰으로 푸시 발송
const express = require('express');
const router = express.Router();
const db = require('./db');

const FCM_PROXY_URL = 'https://fcm-proxy-grm5ks25ga-du.a.run.app';

// ✅ POST /fcm/send - 새 테이블 구조 사용
router.post('/send', async (req, res) => {
  const { user_id, corp_id, title, body, data } = req.body;

  if (!title || !body) {
    return res.status(400).json({
      success: false,
      message: 'title과 body는 필수입니다.',
    });
  }

  if (!user_id && !corp_id) {
    return res.status(400).json({
      success: false,
      message: 'user_id 또는 corp_id 중 하나는 필수입니다.',
    });
  }

  try {
    // ✅ 새 테이블 구조로 FCM 토큰 조회
    const targetType = user_id ? 'user' : 'corp';
    const targetId = user_id || corp_id;
    
    const [rows] = await db.query(
      `SELECT token FROM fcm_tokens WHERE target_type = ? AND target_id = ? AND is_active = 1`,
      [targetType, targetId]
    );

    if (rows.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'FCM 토큰을 찾을 수 없습니다.',
      });
    }

    const fcm_token = rows[0].token;

    // Cloud Run 프록시 서버로 FCM 전송 요청
    const response = await fetch(`${FCM_PROXY_URL}/send-notification`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        token: fcm_token,
        title,
        body,
        data: data || {}
      })
    });

    const result = await response.json();

    if (!response.ok) {
      throw new Error(result.error || 'FCM 전송 실패');
    }

    console.log(`[FCM 전송] ${targetType} ID: ${targetId}, 제목: ${title}`);

    res.json({
      success: true,
      message: '푸시 알림이 전송되었습니다.',
      messageId: result.messageId
    });

  } catch (err) {
    console.error('[FCM 메시지 전송 오류]', err);
    res.status(500).json({
      success: false,
      message: '푸시 알림 전송에 실패했습니다.',
      error: err.message
    });
  }
});

// ✅ POST /fcm/send-by-token - 직접 토큰으로 전송 (테스트용)
router.post('/send-by-token', async (req, res) => {
  const { token, title, body, data } = req.body;

  if (!token || !title || !body) {
    return res.status(400).json({
      success: false,
      message: 'token, title, body는 필수입니다.',
    });
  }

  try {
    const response = await fetch(`${FCM_PROXY_URL}/send-notification`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        token,
        title,
        body,
        data: data || {}
      })
    });

    const result = await response.json();

    if (!response.ok) {
      throw new Error(result.error || 'FCM 전송 실패');
    }

    console.log(`[FCM 토큰전송] 제목: ${title}, 토큰: ${token.substring(0, 20)}...`);

    res.json({
      success: true,
      message: '푸시 알림이 전송되었습니다.',
      messageId: result.messageId
    });

  } catch (err) {
    console.error('[FCM 토큰전송 오류]', err);
    res.status(500).json({
      success: false,
      message: '푸시 알림 전송에 실패했습니다.',
      error: err.message
    });
  }
});

module.exports = router;