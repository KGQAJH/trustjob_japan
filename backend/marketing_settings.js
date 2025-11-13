// marketing_settings.js - 광고성 정보 알림 설정 업데이트 API
const express = require('express');
const router = express.Router();
const db = require('./db');

// 광고성 정보 알림 설정 업데이트
// POST /marketing-settings/update
router.post('/update', async (req, res) => {
  try {
    const { user_id, corp_id, marketing_terms } = req.body;

    console.log('🔍 마케팅 설정 업데이트 요청:', {
      user_id,
      corp_id,
      marketing_terms,
    });

    // marketing_terms 값을 1 또는 0으로 변환
    const marketingValue = marketing_terms ? 1 : 0;

    let result;
    if (user_id) {
      // 개인 회원 업데이트
      [result] = await db.query(
        'UPDATE users SET marketing_terms = ? WHERE id = ?',
        [marketingValue, user_id]
      );
      console.log(`✅ 개인 회원 마케팅 설정 업데이트 완료: user_id=${user_id}, marketing_terms=${marketingValue}`);
    } else if (corp_id) {
      // 기업 회원 업데이트
      [result] = await db.query(
        'UPDATE company SET marketing_terms = ? WHERE id = ?',
        [marketingValue, corp_id]
      );
      console.log(`✅ 기업 회원 마케팅 설정 업데이트 완료: corp_id=${corp_id}, marketing_terms=${marketingValue}`);
    } else {
      return res.status(400).json({
        success: false,
        message: 'user_id 또는 corp_id가 필요합니다',
      });
    }

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: '사용자를 찾을 수 없습니다',
      });
    }

    res.json({
      success: true,
      message: '마케팅 설정이 업데이트되었습니다',
    });
  } catch (error) {
    console.error('❌ 마케팅 설정 업데이트 실패:', error);
    res.status(500).json({
      success: false,
      message: '마케팅 설정 업데이트에 실패했습니다',
      error: error.message,
    });
  }
});

module.exports = router;
