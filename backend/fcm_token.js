// routes/fcm_token.js
const express = require('express');
const router = express.Router();
const db = require('./db');


// ✅ POST /fcm/register - FCM 토큰 등록/업데이트
router.post('/register', async (req, res) => {
  const { user_id, corp_id, fcm_token, user_type } = req.body;

  if (!fcm_token || (!user_id && !corp_id)) {
    return res.status(400).json({
      success: false,
      message: 'fcm_token과 user_id 또는 corp_id 중 하나는 필수입니다.',
    });
  }

  if (user_id && corp_id) {
    return res.status(400).json({
      success: false,
      message: 'user_id와 corp_id는 동시에 입력할 수 없습니다.',
    });
  }

  try {
    const [result] = await db.query(
      `INSERT INTO fcm_tokens (user_id, corp_id, fcm_token)
       VALUES (?, ?, ?)
       ON DUPLICATE KEY UPDATE
         fcm_token = VALUES(fcm_token),
         updated_at = CURRENT_TIMESTAMP`,
      [user_id || null, corp_id || null, fcm_token]
    );

    console.log(`[FCM 등록] ${user_type} - ID: ${user_id || corp_id}, 토큰: ${fcm_token.substring(0, 20)}...`);

    res.json({
      success: true,
      message: 'FCM 토큰이 저장되었습니다.',
    });
  } catch (err) {
    console.error('[FCM 토큰 저장 오류]', err);
    res.status(500).json({
      success: false,
      message: '서버 오류로 인해 토큰 저장 실패',
    });
  }
});

// ✅ POST /fcm/update - FCM 토큰 업데이트 (토큰 갱신 시)
router.post('/update', async (req, res) => {
  const { user_id, corp_id, fcm_token } = req.body;

  if (!fcm_token || (!user_id && !corp_id)) {
    return res.status(400).json({
      success: false,
      message: 'fcm_token과 user_id 또는 corp_id 중 하나는 필수입니다.',
    });
  }

  try {
    const [result] = await db.query(
      `UPDATE fcm_tokens 
       SET fcm_token = ?, updated_at = CURRENT_TIMESTAMP
       WHERE user_id = ? OR corp_id = ?`,
      [fcm_token, user_id || null, corp_id || null]
    );

    if (result.affectedRows === 0) {
      // 업데이트할 레코드가 없으면 새로 등록
      await db.query(
        `INSERT INTO fcm_tokens (user_id, corp_id, fcm_token)
         VALUES (?, ?, ?)`,
        [user_id || null, corp_id || null, fcm_token]
      );
    }

    console.log(`[FCM 업데이트] ID: ${user_id || corp_id}, 토큰: ${fcm_token.substring(0, 20)}...`);

    res.json({
      success: true,
      message: 'FCM 토큰이 업데이트되었습니다.',
    });
  } catch (err) {
    console.error('[FCM 토큰 업데이트 오류]', err);
    res.status(500).json({
      success: false,
      message: '서버 오류로 인해 토큰 업데이트 실패',
    });
  }
});

// ✅ DELETE /fcm/unregister - FCM 토큰 삭제 (로그아웃 시)
router.delete('/unregister', async (req, res) => {
  const { user_id, corp_id } = req.body;

  if (!user_id && !corp_id) {
    return res.status(400).json({
      success: false,
      message: 'user_id 또는 corp_id 중 하나는 필수입니다.',
    });
  }

  try {
    const [result] = await db.query(
      `DELETE FROM fcm_tokens WHERE user_id = ? OR corp_id = ?`,
      [user_id || null, corp_id || null]
    );

    console.log(`[FCM 삭제] ID: ${user_id || corp_id}, 삭제된 레코드: ${result.affectedRows}개`);

    res.json({
      success: true,
      message: 'FCM 토큰이 삭제되었습니다.',
      deletedRows: result.affectedRows,
    });
  } catch (err) {
    console.error('[FCM 토큰 삭제 오류]', err);
    res.status(500).json({
      success: false,
      message: '서버 오류로 인해 토큰 삭제 실패',
    });
  }
});

// ✅ GET /fcm/token/:type/:id - 특정 사용자의 FCM 토큰 조회
router.get('/token/:type/:id', async (req, res) => {
  const { type, id } = req.params;

  if (!['user', 'corp'].includes(type)) {
    return res.status(400).json({
      success: false,
      message: 'type은 "user" 또는 "corp"만 가능합니다.',
    });
  }

  try {
    const column = type === 'user' ? 'user_id' : 'corp_id';
    const [rows] = await db.query(
      `SELECT fcm_token FROM fcm_tokens WHERE ${column} = ?`,
      [id]
    );

    if (rows.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'FCM 토큰을 찾을 수 없습니다.',
      });
    }

    res.json({
      success: true,
      fcm_token: rows[0].fcm_token,
    });
  } catch (err) {
    console.error('[FCM 토큰 조회 오류]', err);
    res.status(500).json({
      success: false,
      message: '서버 오류로 인해 토큰 조회 실패',
    });
  }
});

module.exports = router;