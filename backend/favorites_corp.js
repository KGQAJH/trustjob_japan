// favorites_corp.js
const express = require('express');
const router = express.Router();
const pool = require('./db');
const { sendNotification } = require('./utils/notify');

// ✅ 기업 찜 등록
router.post('/', async (req, res) => {
  try {
    const { user_id, corp_id } = req.body;
    if (!user_id || !corp_id) {
      return res.status(400).json({ error: 'user_id와 corp_id는 필수입니다.' });
    }

    // ✅ 중복 찜 확인
    const [existingFavorite] = await pool.query(
      'SELECT 1 FROM favorites_corp WHERE user_id = ? AND corp_id = ?',
      [user_id, corp_id]
    );

    const isNewFavorite = existingFavorite.length === 0;

    const sql = `INSERT INTO favorites_corp (user_id, corp_id)
                 VALUES (?, ?)
                 ON DUPLICATE KEY UPDATE created_at = CURRENT_TIMESTAMP`;
    const [result] = await pool.query(sql, [user_id, corp_id]);

    // ✅ 유저 이름
    const [[userRow]] = await pool.query(`SELECT name FROM users WHERE id = ?`, [user_id]);
    const userName = userRow?.name || '유저';

    // ✅ 기업 이름
    const [[corpRow]] = await pool.query(`SELECT business_name FROM company WHERE id = ?`, [corp_id]);
    const corpName = corpRow?.business_name || '기업';

    // ✅ 새로운 찜인 경우에만 알림 발송
    if (isNewFavorite) {
      await sendNotification({
        typeCode: 'corp_favorite',
        targetType: 'user',
        targetId: user_id,
        senderType: 'corp',
        senderId: corp_id,
        variables: { corp: corpName },
        linkUrl: `/user_profile?id=${user_id}`
      });
      console.log(`[기업 찜 알림 전송] 기업:${corp_id}(${corpName}) → 유저:${user_id}(${userName})`);
    }

    // ✅ 유저가 이미 지원했는지 확인
    const [alreadyApplied] = await pool.query(
      'SELECT 1 FROM favorites WHERE user_id = ? AND corp_id = ?',
      [user_id, corp_id]
    );

    if (alreadyApplied.length > 0) {
      // ✅ 채팅방 중복 여부 확인
      const [existingRoom] = await pool.query(
        `SELECT id FROM chat_rooms WHERE corp_id = ? AND user_id = ?`,
        [corp_id, user_id]
      );

      if (existingRoom.length === 0) {
        const [roomResult] = await pool.query(`
          INSERT INTO chat_rooms (corp_id, user_id, created_at)
          VALUES (?, ?, NOW())
        `, [corp_id, user_id]);

        const roomId = roomResult.insertId;

        // ✅ chat_room_status 초기화 (양쪽 모두 퇴장하지 않은 상태로)
        await pool.query(`
          INSERT INTO chat_room_status (room_id, user_type, user_id, is_online, has_exited, last_read_at)
          VALUES
          (?, 'user', ?, 0, 0, NOW()),
          (?, 'corp', ?, 0, 0, NOW())
        `, [roomId, user_id, roomId, corp_id]);

        // ✅ 공지 자동 연결
        await pool.query(`
          INSERT INTO chat_notice (chat_room_id, type_code, target_type)
          VALUES (?, 'all_time', 'all')
        `, [roomId]);

        console.log(`[채팅방 생성 및 공지 추가 완료] 기업:${corp_id}, 유저:${user_id}`);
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

        console.log(`[채팅방 재활성화] 기업:${corp_id}, 유저:${user_id}, roomId:${roomId}`);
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

    res.status(200).json({ message: '찜이 저장되었습니다.', favoriteId: result.insertId });
  } catch (error) {
    console.error('[POST /favorites_corp] Error occurred:', error);
    res.status(500).json({ error: '서버 내부 오류가 발생했습니다.' });
  }
});


// ✅ 찜 삭제 API + 채팅방 퇴장 처리
router.delete('/', async (req, res) => {
  try {
    const { user_id, corp_id } = req.body;
    if (!user_id || !corp_id) {
      return res.status(400).json({ error: 'user_id와 corp_id는 필수입니다.' });
    }

    const sql = 'DELETE FROM favorites_corp WHERE user_id = ? AND corp_id = ?';
    const [result] = await pool.query(sql, [user_id, corp_id]);

    // ✅ 채팅방 퇴장 처리 (유저가 찜 취소 시)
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

      // ✅ chat_rooms 테이블에 first_exit 기록 (최초 퇴장자 기록)
      await pool.query(`
        UPDATE chat_rooms
        SET first_exit_type = COALESCE(first_exit_type, 'user'),
            first_exit_at = COALESCE(first_exit_at, NOW())
        WHERE id = ?
      `, [roomId]);

      // ✅ exit 공지 삽입 (오류 발생 시 무시)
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

      console.log(`✅ [찜 취소] 유저 ${user_id} 채팅방 ${roomId} 퇴장 처리 완료`);
    }

    if (result.affectedRows > 0) {
      res.status(200).json({ message: '찜이 삭제되었습니다.' });
    } else {
      res.status(404).json({ message: '해당 찜 정보를 찾을 수 없습니다.' });
    }
  } catch (error) {
    console.error('[DELETE /favorites_corp] Error occurred:', error);
    res.status(500).json({ error: '서버 내부 오류가 발생했습니다.' });
  }
});

// 특정 사용자의 찜 목록 조회 API
router.get('/', async (req, res) => {
  try {
    const { user_id } = req.query;
    if (!user_id) {
      return res.status(400).json({ error: 'user_id가 필요합니다.' });
    }
    const sql = 'SELECT * FROM favorites_corp WHERE user_id = ?';
    const [rows] = await pool.query(sql, [user_id]);
    res.status(200).json({ favorites_corp: rows });
  } catch (error) {
    console.error('[GET /favorites_corp] Error occurred:', error);
    res.status(500).json({ error: '서버 내부 오류가 발생했습니다.' });
  }
});

// 특정 기업의 찜 목록 조회 API
router.get('/corp', async (req, res) => {
  try {
    const { corp_id } = req.query;
    if (!corp_id) {
      return res.status(400).json({ error: 'corp_id가 필요합니다.' });
    }

    const sql = `
      SELECT f.*, u.name AS user_name
      FROM favorites_corp f
      LEFT JOIN users u ON u.id = f.user_id
      WHERE f.corp_id = ?
    `;
    const [rows] = await pool.query(sql, [corp_id]);
    return res.status(200).json({ favorites_corp: rows });
  } catch (error) {
    console.error('[GET /favorites_corp/corp] Error occurred:', error);
    res.status(500).json({ error: '서버 내부 오류가 발생했습니다.' });
  }
});

// ✅ 유저가 받은 찜 개수 조회 API (기업이 유저를 찜한 수)
router.get('/count/user', async (req, res) => {
  try {
    const { user_id } = req.query;
    if (!user_id) {
      return res.status(400).json({ error: 'user_id가 필요합니다.' });
    }

    const sql = `SELECT COUNT(*) AS count FROM favorites_corp WHERE user_id = ?`;
    const [[row]] = await pool.query(sql, [user_id]);
    return res.status(200).json({ count: row.count || 0 });
  } catch (error) {
    console.error('[GET /favorites_corp/count/user] Error occurred:', error);
    res.status(500).json({ error: '서버 내부 오류가 발생했습니다.' });
  }
});

module.exports = router;
