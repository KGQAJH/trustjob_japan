const express = require('express');
const pool = require('./db');
const router = express.Router();
const { sendNotification } = require('./utils/notify');

// ✅ 지원 여부 확인 함수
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

    const insertQuery = `INSERT INTO favorites (user_id, corp_id) VALUES (?, ?)`;
    const [result] = await pool.query(insertQuery, [user_id, corp_id]);

    const [[userRow]] = await pool.query(`SELECT name FROM users WHERE id = ?`, [user_id]);
    const userName = userRow?.name || '유저';

    await sendNotification({
      typeCode: 'apply',
      targetType: 'corp',
      targetId: corp_id,
      senderType: 'user',
      senderId: user_id,
      variables: { user: userName },
      linkUrl: `/corp_profile?id=${corp_id}`
    });

    const [bookmarked] = await pool.query(
      'SELECT 1 FROM favorites_corp WHERE corp_id = ? AND user_id = ?',
      [corp_id, user_id]
    );

    if (bookmarked.length > 0) {
      const [[corpRow]] = await pool.query(`SELECT business_name FROM company WHERE id = ?`, [corp_id]);
      const corpName = corpRow?.business_name || '기업';

      const [existingRoom] = await pool.query(
        `SELECT id FROM chat_rooms WHERE corp_id = ? AND user_id = ?`,
        [corp_id, user_id]
      );

      if (existingRoom.length === 0) {
        const [newRoom] = await pool.query(`
          INSERT INTO chat_rooms (corp_id, user_id, created_at)
          VALUES (?, ?, NOW())
        `, [corp_id, user_id]);
        const roomId = newRoom.insertId;

        // ✅ chat_room_status 초기화 (양쪽 모두 퇴장하지 않은 상태로)
        await pool.query(`
          INSERT INTO chat_room_status (room_id, user_type, user_id, is_online, has_exited, last_read_at)
          VALUES
          (?, 'user', ?, 0, 0, NOW()),
          (?, 'corp', ?, 0, 0, NOW())
        `, [roomId, user_id, roomId, corp_id]);

        // ✅ 공지 자동 삽입
        await pool.query(`
          INSERT INTO chat_notice (chat_room_id, type_code, target_type)
          VALUES (?, 'all_time', 'all')
        `, [roomId]);

        console.log(`[채팅방 생성 및 공지 추가 완료] 유저:${user_id} → 기업:${corp_id}`);
      } else {
        // ✅ 기존 채팅방이 있으면 퇴장 상태 초기화하여 채팅 재개
        const roomId = existingRoom[0].id;

        // 양쪽 퇴장 상태 초기화
        await pool.query(`
          UPDATE chat_room_status
          SET has_exited = 0, exited_at = NULL
          WHERE room_id = ?
        `, [roomId]);

        // chat_rooms 테이블의 first_exit 정보도 초기화
        await pool.query(`
          UPDATE chat_rooms
          SET first_exit_type = NULL, first_exit_at = NULL
          WHERE id = ?
        `, [roomId]);

        // exit 공지 삭제 (채팅 재개 시 퇴장 공지 제거)
        await pool.query(`
          DELETE FROM chat_notice
          WHERE chat_room_id = ? AND type_code = 'exit'
        `, [roomId]);

        console.log(`[채팅방 재활성화] 유저:${user_id} → 기업:${corp_id}, roomId:${roomId}`);
      }

      await sendNotification({
        typeCode: 'chat_start',
        targetType: 'user',
        targetId: user_id,
        senderType: 'corp',
        senderId: corp_id,
        variables: { corp: corpName },
        linkUrl: `/chat_detail?corp_id=${corp_id}&user_id=${user_id}`
      });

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

// ✅ 지원 취소 API + chat_room_status 퇴장 처리 + 공지 등록
router.delete('/apply', async (req, res) => {
  try {
    const { user_id, corp_id } = req.body;
    if (!user_id || !corp_id) {
      return res.status(400).json({ success: false, message: 'user_id, corp_id가 필요합니다.' });
    }

    const [result] = await pool.query(
      `DELETE FROM favorites WHERE user_id = ? AND corp_id = ?`,
      [user_id, corp_id]
    );

    // ✅ 채팅방 ID 조회
    const [[room]] = await pool.query(
      `SELECT id FROM chat_rooms WHERE user_id = ? AND corp_id = ?`,
      [user_id, corp_id]
    );

    if (room) {
      const roomId = room.id;

      // ✅ chat_room_status 퇴장 처리
      await pool.query(`
        UPDATE chat_room_status
        SET has_exited = 1, exited_at = NOW()
        WHERE room_id = ? AND user_id = ?
      `, [roomId, user_id]);

      // ✅ chat_rooms 테이블에 first_exit 기록 (최초 퇴장자 기록 - 자동 삭제용)
      await pool.query(`
        UPDATE chat_rooms
        SET first_exit_type = COALESCE(first_exit_type, 'user'),
            first_exit_at = COALESCE(first_exit_at, NOW())
        WHERE id = ?
      `, [roomId]);

      // ✅ exit 공지 삽입 (중복 방지) - 오류 발생 시 무시
      try {
        const [exists] = await pool.query(
          `SELECT 1 FROM chat_notice WHERE chat_room_id = ? AND type_code = 'exit' AND target_type = 'user'`,
          [roomId]
        );

        if (!exists.length) {
          await pool.query(`
            INSERT INTO chat_notice (chat_room_id, type_code, target_type)
            VALUES (?, 'exit', 'user')
          `, [roomId]);
        }
      } catch (noticeErr) {
        console.log('⚠️ [chat_notice 삽입 실패 - 무시됨]', noticeErr.message);
      }

      console.log(`✅ [지원 취소] 유저 ${user_id} 채팅방 ${roomId} 퇴장 처리 완료`);
    }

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

// ✅ 기업이 받은 지원 개수 조회 API (유저가 기업에 지원한 수)
router.get('/count/corp', async (req, res) => {
  try {
    const { corp_id } = req.query;
    if (!corp_id) {
      return res.status(400).json({ success: false, message: 'corp_id가 필요합니다.' });
    }

    const sql = `SELECT COUNT(*) AS count FROM favorites WHERE corp_id = ?`;
    const [[row]] = await pool.query(sql, [corp_id]);
    res.json({ success: true, count: row.count || 0 });
  } catch (err) {
    console.error('❌ [ERROR] /user_apply/count/corp:', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;
