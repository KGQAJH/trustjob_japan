const express = require('express');
const router = express.Router();
const db = require('./db');

// ✅ 자동 퇴장 & 만료 채팅방 완전 삭제 + 퇴장 공지 자동 등록
router.post('/auto-exit', async (req, res) => {
  try {
    // 1. user가 먼저 나가고 3일 경과 → 기업 퇴장 공지 삽입
    const [corpInsertTargets] = await db.query(`
      SELECT id FROM chat_rooms
      WHERE first_exit_type = 'user'
        AND first_exit_at IS NOT NULL
        AND TIMESTAMPDIFF(DAY, first_exit_at, NOW()) >= 3
        AND id NOT IN (
          SELECT chat_room_id FROM chat_notice WHERE type_code = 'exit' AND target_type = 'corp'
        )
    `);

    for (const row of corpInsertTargets) {
      await db.query(`
        INSERT INTO chat_notice (chat_room_id, type_code, target_type)
        VALUES (?, 'exit', 'corp')
      `, [row.id]);
    }

    // 2. corp가 먼저 나가고 3일 경과 → 유저 퇴장 공지 삽입
    const [userInsertTargets] = await db.query(`
      SELECT id FROM chat_rooms
      WHERE first_exit_type = 'corp'
        AND first_exit_at IS NOT NULL
        AND TIMESTAMPDIFF(DAY, first_exit_at, NOW()) >= 3
        AND id NOT IN (
          SELECT chat_room_id FROM chat_notice WHERE type_code = 'exit' AND target_type = 'user'
        )
    `);

    for (const row of userInsertTargets) {
      await db.query(`
        INSERT INTO chat_notice (chat_room_id, type_code, target_type)
        VALUES (?, 'exit', 'user')
      `, [row.id]);
    }

    // 3. 퇴장 공지 양쪽 모두 존재한지 3일 경과 → 전체 삭제
    const [roomsToDelete] = await db.query(`
      SELECT cr.id FROM chat_rooms cr
      WHERE cr.first_exit_at IS NOT NULL
        AND TIMESTAMPDIFF(DAY, cr.first_exit_at, NOW()) >= 3
        AND EXISTS (
          SELECT 1 FROM chat_notice cn
          WHERE cn.chat_room_id = cr.id AND cn.type_code = 'exit' AND cn.target_type = 'user'
        )
        AND EXISTS (
          SELECT 1 FROM chat_notice cn
          WHERE cn.chat_room_id = cr.id AND cn.type_code = 'exit' AND cn.target_type = 'corp'
        )
    `);

    const roomIds = roomsToDelete.map(r => r.id);
    if (roomIds.length > 0) {
      const idList = roomIds.join(',');

      await db.query(`DELETE FROM chat_messages WHERE room_id IN (${idList})`);
      await db.query(`DELETE FROM chat_room_status WHERE room_id IN (${idList})`);
      await db.query(`DELETE FROM chat_notice WHERE chat_room_id IN (${idList})`);
      await db.query(`DELETE FROM chat_rooms WHERE id IN (${idList})`);
    }

    res.json({
      success: true,
      autoExit: corpInsertTargets.length + userInsertTargets.length,
      deletedRooms: roomIds.length,
      addedNotices: corpInsertTargets.length + userInsertTargets.length,
      message: '퇴장 공지 및 채팅방 정리 완료',
    });
  } catch (err) {
    console.error('[chat_cleanup] 자동 삭제 오류:', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;
