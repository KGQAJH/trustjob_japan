// fcm_token.js - FCM 토큰 관리 API
// 앱에서 FCM 토큰 등록/삭제/조회 기능 제공
// 중복 토큰 방지 및 디바이스별 토큰 관리
const express = require('express');
const router = express.Router();
const db = require('./db');

// ✅ 로그아웃 시 FCM 토큰 비활성화 API
router.post('/unregister', async (req, res) => {
  const { target_type, target_id, token } = req.body;

  if (!target_type || !target_id) {
    return res.status(400).json({
      success: false,
      message: 'target_type, target_id는 필수입니다.'
    });
  }

  try {
    // 해당 계정의 모든 토큰 비활성화 (또는 특정 토큰만)
    if (token) {
      await db.query(`
        UPDATE fcm_tokens
        SET is_active = 0, updated_at = NOW()
        WHERE target_type = ? AND target_id = ? AND token = ?
      `, [target_type, target_id, token]);
    } else {
      await db.query(`
        UPDATE fcm_tokens
        SET is_active = 0, updated_at = NOW()
        WHERE target_type = ? AND target_id = ?
      `, [target_type, target_id]);
    }

    console.log(`[FCM 토큰 해제] ${target_type}:${target_id}`);

    res.json({
      success: true,
      message: 'FCM 토큰이 해제되었습니다.'
    });
  } catch (err) {
    console.error('[FCM 토큰 해제 오류]', err);
    res.status(500).json({
      success: false,
      message: '서버 오류'
    });
  }
});

router.post('/register', async (req, res) => {
  const { target_type, target_id, token, device_id } = req.body;

  if (!target_type || !target_id || !token) {
    return res.status(400).json({
      success: false,
      message: 'target_type, target_id, token은 필수입니다.'
    });
  }

  try {
    // ✅ 1. 동일한 토큰이 다른 계정에 등록되어 있으면 비활성화
    await db.query(`
      UPDATE fcm_tokens
      SET is_active = 0, updated_at = NOW()
      WHERE token = ? AND (target_type != ? OR target_id != ?)
    `, [token, target_type, target_id]);

    // ✅ 2. 현재 계정의 기존 토큰 확인
    const [existing] = await db.query(`
      SELECT id FROM fcm_tokens 
      WHERE target_type = ? AND target_id = ? AND device_id = ?
    `, [target_type, target_id, device_id || null]);

    if (existing.length > 0) {
      // 업데이트
      await db.query(`
        UPDATE fcm_tokens 
        SET token = ?, updated_at = NOW(), is_active = 1
        WHERE target_type = ? AND target_id = ? AND device_id = ?
      `, [token, target_type, target_id, device_id || null]);
      
      console.log(`[FCM 토큰 업데이트] ${target_type}:${target_id}`);
    } else {
      // 새로 삽입
      await db.query(`
        INSERT INTO fcm_tokens (target_type, target_id, token, device_id, is_active, created_at, updated_at)
        VALUES (?, ?, ?, ?, 1, NOW(), NOW())
      `, [target_type, target_id, token, device_id || null]);
      
      console.log(`[FCM 토큰 등록] ${target_type}:${target_id}`);
    }

    res.json({
      success: true,
      message: 'FCM 토큰이 등록되었습니다.'
    });
  } catch (err) {
    console.error('[FCM 토큰 등록 오류]', err);
    res.status(500).json({
      success: false,
      message: '서버 오류'
    });
  }
});

module.exports = router;