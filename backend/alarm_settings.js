// routes/alarm_settings.js
const express = require('express');
const router = express.Router();
const db = require('./db');

// 알람 설정 확인 함수
async function checkAlarmSettings(targetType, targetId, alarmType) {
  try {
    const [rows] = await db.query(`
      SELECT ${alarmType} FROM alarm_settings 
      WHERE target_type = ? AND target_id = ?
    `, [targetType, targetId]);

    return rows.length > 0 ? rows[0][alarmType] : true;
  } catch (err) {
    console.error('[알람 설정 확인 오류]', err);
    return true;
  }
}

// 알람 설정 조회
router.get('/', async (req, res) => {
  const { user_id, corp_id } = req.query;

  if (!user_id && !corp_id) {
    return res.status(400).json({
      success: false,
      message: 'user_id 또는 corp_id는 필수입니다.'
    });
  }

  // corp_id가 'null' 문자열이면 거부
  if (corp_id === 'null' || corp_id === null || corp_id === '') {
    console.log(`❌ [알람 설정 조회] 잘못된 corp_id: ${corp_id}`);
    return res.status(400).json({
      success: false,
      message: '유효하지 않은 corp_id입니다.'
    });
  }

  const targetType = user_id ? 'user' : 'corp';
  const targetId = user_id || corp_id;

  try {
    console.log(`🔍 [알람 설정 조회] ${targetType}:${targetId}`);

    const [rows] = await db.query(`
      SELECT * FROM alarm_settings
      WHERE target_type = ? AND target_id = ?
    `, [targetType, targetId]);

    console.log(`🔍 [DB 조회 결과] ${rows.length}개 설정 발견:`, rows.length > 0 ? rows[0] : '없음');

    let settings;

    if (rows.length > 0) {
      // 기존 설정이 있으면 그대로 반환
      settings = rows[0];
    } else {
      // 설정이 없으면 기본값으로 새로 생성 (race condition 방지를 위해 ON DUPLICATE KEY UPDATE 사용)
      const defaultSettings = {
        chat_alarm_enabled: true,
        push_alarm_enabled: true,
        notification_alarm_enabled: true
      };

      // DB에 기본값 저장 (중복 시 기존 값 유지)
      await db.query(`
        INSERT INTO alarm_settings
        (target_type, target_id, chat_alarm_enabled, push_alarm_enabled, notification_alarm_enabled, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, NOW(), NOW())
        ON DUPLICATE KEY UPDATE updated_at = updated_at
      `, [
        targetType,
        targetId,
        defaultSettings.chat_alarm_enabled,
        defaultSettings.push_alarm_enabled,
        defaultSettings.notification_alarm_enabled
      ]);

      // 삽입 후 다시 조회하여 실제 값 반환
      const [newRows] = await db.query(`
        SELECT * FROM alarm_settings
        WHERE target_type = ? AND target_id = ?
      `, [targetType, targetId]);

      settings = newRows.length > 0 ? newRows[0] : defaultSettings;
    }
    res.json({ success: true, settings });
  } catch (err) {
    console.error('[알람 설정 조회 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// 알람 설정 저장/업데이트
router.post('/update', async (req, res) => {
  const { 
    user_id, 
    corp_id, 
    chat_alarm_enabled, 
    push_alarm_enabled, 
    notification_alarm_enabled 
  } = req.body;

  if (!user_id && !corp_id) {
    return res.status(400).json({
      success: false,
      message: 'user_id 또는 corp_id는 필수입니다.'
    });
  }

  // corp_id가 'null' 문자열이면 거부
  if (corp_id === 'null' || corp_id === null || corp_id === '') {
    console.log(`❌ [알람 설정 업데이트] 잘못된 corp_id: ${corp_id}`);
    return res.status(400).json({
      success: false,
      message: '유효하지 않은 corp_id입니다.'
    });
  }

  const targetType = user_id ? 'user' : 'corp';
  const targetId = user_id || corp_id;

  console.log(`🔍 [알람 설정 업데이트] ${targetType}:${targetId}`);
  console.log(`🔍 [업데이트 값] chat=${chat_alarm_enabled}, push=${push_alarm_enabled}, notification=${notification_alarm_enabled}`);

  try {
    const [existing] = await db.query(`
      SELECT id FROM alarm_settings
      WHERE target_type = ? AND target_id = ?
    `, [targetType, targetId]);

    if (existing.length > 0) {
      console.log(`✅ [알람 설정] 기존 설정 업데이트`);
      await db.query(`
        UPDATE alarm_settings
        SET chat_alarm_enabled = ?,
            push_alarm_enabled = ?,
            notification_alarm_enabled = ?,
            updated_at = NOW()
        WHERE target_type = ? AND target_id = ?
      `, [
        chat_alarm_enabled,
        push_alarm_enabled,
        notification_alarm_enabled,
        targetType,
        targetId
      ]);
    } else {
      console.log(`✅ [알람 설정] 새 설정 생성`);
      await db.query(`
        INSERT INTO alarm_settings
        (target_type, target_id, chat_alarm_enabled, push_alarm_enabled, notification_alarm_enabled, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, NOW(), NOW())
      `, [
        targetType,
        targetId,
        chat_alarm_enabled,
        push_alarm_enabled,
        notification_alarm_enabled
      ]);
    }

    res.json({ 
      success: true, 
      message: '알람 설정이 저장되었습니다.' 
    });
  } catch (err) {
    console.error('[알람 설정 저장 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;