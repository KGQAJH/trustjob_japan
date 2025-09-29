const express = require('express');
const router = express.Router();
const db = require('./db');
const bcrypt = require('bcrypt');
const { sendSms } = require('./config/sens');

// 아이디 찾기 (개인회원)
router.post('/find_id', async (req, res) => {
  try {
    const { name, phone, userType = 'user' } = req.body;

    if (!name || !phone) {
      return res.status(400).json({
        success: false,
        message: '이름과 휴대폰 번호를 모두 입력해주세요.'
      });
    }

    let query, params;

    if (userType === 'user') {
      // 개인회원 테이블에서 검색
      query = 'SELECT username FROM users WHERE name = ? AND phone = ? AND deleted_at IS NULL';
      params = [name, phone];
    } else {
      // 기업회원 테이블에서 검색 (대표자명으로 검색)
      query = 'SELECT username FROM company WHERE representative_name = ? AND companyphonenumber = ?';
      params = [name, phone];
    }

    const [results] = await db.query(query, params);

    if (results.length === 0) {
      return res.status(404).json({
        success: false,
        message: '입력하신 정보와 일치하는 계정을 찾을 수 없습니다.'
      });
    }

    const username = results[0].username;

    // 아이디 마스킹 처리 (보안)
    const maskedUsername = username.length > 3
      ? username.substring(0, 3) + '*'.repeat(username.length - 3)
      : username.substring(0, 1) + '*'.repeat(username.length - 1);

    res.json({
      success: true,
      username: maskedUsername,
      message: '아이디를 찾았습니다.'
    });

  } catch (error) {
    console.error('아이디 찾기 오류:', error);
    res.status(500).json({
      success: false,
      message: '서버 오류가 발생했습니다.'
    });
  }
});

// 비밀번호 재설정 (임시 비밀번호 발송)
router.post('/reset_password', async (req, res) => {
  try {
    const { username, phone, userType = 'user' } = req.body;

    if (!username || !phone) {
      return res.status(400).json({
        success: false,
        message: '아이디와 휴대폰 번호를 모두 입력해주세요.'
      });
    }

    let query, params, tableName;

    if (userType === 'user') {
      // 개인회원 테이블에서 검색
      query = 'SELECT id, username FROM users WHERE username = ? AND phone = ? AND deleted_at IS NULL';
      params = [username, phone];
      tableName = 'users';
    } else {
      // 기업회원 테이블에서 검색
      query = 'SELECT id, username FROM company WHERE username = ? AND companyphonenumber = ?';
      params = [username, phone];
      tableName = 'company';
    }

    const [results] = await db.query(query, params);

    if (results.length === 0) {
      return res.status(404).json({
        success: false,
        message: '입력하신 정보와 일치하는 계정을 찾을 수 없습니다.'
      });
    }

    const userId = results[0].id;

    // 임시 비밀번호 생성 (4자리 영문+숫자)
    const tempPassword = Math.random().toString(36).slice(2, 6);

    // 비밀번호 해시화
    const saltRounds = 10;
    const hashedPassword = await bcrypt.hash(tempPassword, saltRounds);

    // 데이터베이스에 임시 비밀번호 업데이트
    const updateQuery = `UPDATE ${tableName} SET password = ? WHERE id = ?`;
    await db.query(updateQuery, [hashedPassword, userId]);

    // SMS로 임시 비밀번호 발송
    const smsMessage = `[TrustJob] 임시 비밀번호: ${tempPassword}\n로그인 후 반드시 비밀번호를 변경해주세요.`;

    try {
      await sendSms(phone, smsMessage);

      res.json({
        success: true,
        message: '임시 비밀번호가 SMS로 발송되었습니다.'
      });
    } catch (smsError) {
      console.error('SMS 발송 실패:', smsError);

      // SMS 실패 시에도 성공으로 처리 (보안상 SMS 발송 실패를 노출하지 않음)
      res.json({
        success: true,
        message: '임시 비밀번호가 SMS로 발송되었습니다.'
      });
    }

  } catch (error) {
    console.error('비밀번호 재설정 오류:', error);
    res.status(500).json({
      success: false,
      message: '서버 오류가 발생했습니다.'
    });
  }
});

module.exports = router;