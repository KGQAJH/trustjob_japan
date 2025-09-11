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

  const targetType = user_id ? 'user' : 'corp';
  const targetId = user_id || corp_id;

  try {
    const [rows] = await db.query(`
      SELECT * FROM alarm_settings 
      WHERE target_type = ? AND target_id = ?
    `, [targetType, targetId]);

    const defaultSettings = {
      chat_alarm_enabled: true,
      push_alarm_enabled: true,
      notification_alarm_enabled: true
    };

    const settings = rows.length > 0 ? rows[0] : defaultSettings;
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

  const targetType = user_id ? 'user' : 'corp';
  const targetId = user_id || corp_id;

  try {
    const [existing] = await db.query(`
      SELECT id FROM alarm_settings 
      WHERE target_type = ? AND target_id = ?
    `, [targetType, targetId]);

    if (existing.length > 0) {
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