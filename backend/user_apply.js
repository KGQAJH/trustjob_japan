// user_apply.js
const express = require('express');
const pool = require('./db');
const router = express.Router();
const { sendNotification } = require('./utils/notify');

// ✅ 지원 여부 확인
async function checkIfApplied(user_id, corp_id) {
  const [rows] = await pool.query(
    `SELECT COUNT(*) AS cnt FROM favorites WHERE user_id = ? AND corp_id = ?`,
    [user_id, corp_id]
  );
  return rows[0].cnt > 0;
}

// ✅ 지원 등록 API
router.post('/apply', async (req, res) => {
  try {
    const { user_id, corp_id } = req.body;
    if (!user_id || !corp_id) {
      return res.status(400).json({ success: false, message: 'user_id, corp_id는 필수입니다.' });
    }

    const alreadyApplied = await checkIfApplied(user_id, corp_id);
    if (alreadyApplied) {
      return res.status(409).json({ success: false, alreadyApplied: true, message: '이미 지원된 상태입니다.' });
    }

    // favorites 테이블에 지원 기록 추가
    const insertQuery = `INSERT INTO favorites (user_id, corp_id) VALUES (?, ?)`;
    const [result] = await pool.query(insertQuery, [user_id, corp_id]);

    // 유저 이름 조회
    const [[userRow]] = await pool.query(`SELECT name FROM users WHERE id = ?`, [user_id]);
    const userName = userRow?.name || '유저';

    // ✅ 기업에게 지원 알림 전송
    await sendNotification({
      typeCode: 'apply',
      targetType: 'corp',
      targetId: corp_id,
      senderType: 'user',
      senderId: user_id,
      variables: { user: userName },
      linkUrl: `/corp_profile?id=${corp_id}`
    });

    // ✅ 기업이 유저를 찜한 경우 → 양방향 채팅 알림 전송
    const [bookmarked] = await pool.query(
      'SELECT 1 FROM favorites_corp WHERE corp_id = ? AND user_id = ?',
      [corp_id, user_id]
    );

    if (bookmarked.length > 0) {
      // ✅ 기업 이름 조회
      const [[corpRow]] = await pool.query(`SELECT business_name FROM company WHERE id = ?`, [corp_id]);
      const corpName = corpRow?.business_name || '기업';

      // ✅ 채팅방 존재 여부 확인
      const [existingRoom] = await pool.query(
        `SELECT id FROM chat_rooms WHERE corp_id = ? AND user_id = ?`,
        [corp_id, user_id]
      );

      if (existingRoom.length === 0) {
        await pool.query(`
          INSERT INTO chat_rooms (corp_id, user_id, created_at)
          VALUES (?, ?, NOW())
        `, [corp_id, user_id]);

        console.log(`[채팅방 생성 완료] 유저:${user_id} → 기업:${corp_id}`);
      } else {
        console.log(`[채팅방 이미 존재] 유저:${user_id} → 기업:${corp_id}`);
      }

      // ✅ 유저에게 알림
      await sendNotification({
        typeCode: 'chat_start',
        targetType: 'user',
        targetId: user_id,
        senderType: 'corp',
        senderId: corp_id,
        variables: { corp: corpName },
        linkUrl: `/chat_detail?corp_id=${corp_id}&user_id=${user_id}`
      });

      // ✅ 기업에게 알림
      await sendNotification({
        typeCode: 'chat_start',
        targetType: 'corp',
        targetId: corp_id,
        senderType: 'user',
        senderId: user_id,
        variables: { user: userName },
        linkUrl: `/chat_detail?corp_id=${corp_id}&user_id=${user_id}`
      });
    }
    res.json({
      success: true,
      message: '지원 완료 + 알림 전송',
      data: { id: result.insertId, user_id, corp_id },
    });
  } catch (err) {
    console.error('❌ [ERROR] /user_apply/apply:', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// ✅ 지원 취소 API
router.delete('/apply', async (req, res) => {
  try {
    const { user_id, corp_id } = req.body;
    if (!user_id || !corp_id) {
      return res.status(400).json({ success: false, message: 'user_id, corp_id가 필요합니다.' });
    }

    const deleteQuery = `DELETE FROM favorites WHERE user_id = ? AND corp_id = ?`;
    const [result] = await pool.query(deleteQuery, [user_id, corp_id]);

    if (result.affectedRows > 0) {
      res.json({ success: true, message: '지원 취소 완료' });
    } else {
      res.status(404).json({ success: false, message: '지원 내역이 없습니다.' });
    }
  } catch (err) {
    console.error('❌ [ERROR] DELETE /user_apply/apply:', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// ✅ 지원 여부 확인 API
router.get('/check', async (req, res) => {
  try {
    const { user_id, corp_id } = req.query;
    if (!user_id || !corp_id) {
      return res.status(400).json({ success: false, message: 'user_id, corp_id가 필요합니다.' });
    }

    const applied = await checkIfApplied(user_id, corp_id);
    res.json({ success: true, applied });
  } catch (err) {
    console.error('❌ [ERROR] /user_apply/check:', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;
