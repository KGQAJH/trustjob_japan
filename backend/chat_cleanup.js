const express = require('express');
const router = express.Router();
const db = require('./db');

// ✅ 자동 퇴장 & 만료 채팅방 완전 삭제 + 퇴장 공지 자동 등록
router.post('/auto-exit', async (req, res) => {
  try {
    // 1. user가 먼저 나가고 3일 경과 → 기업 자동 퇴장 처리
    const [userExitedRooms] = await db.query(`
      SELECT cr.id, cr.corp_id FROM chat_rooms cr
      WHERE cr.first_exit_type = 'user'
        AND cr.first_exit_at IS NOT NULL
        AND TIMESTAMPDIFF(DAY, cr.first_exit_at, NOW()) >= 3
        AND NOT EXISTS (
          SELECT 1 FROM chat_room_status s
          WHERE s.room_id = cr.id AND s.user_type = 'corp' AND s.has_exited = 1
        )
    `);

    for (const room of userExitedRooms) {
      // ✅ 기업도 자동 퇴장 처리
      await db.query(`
        UPDATE chat_room_status
        SET has_exited = 1, exited_at = NOW()
        WHERE room_id = ? AND user_type = 'corp'
      `, [room.id]);

      // ✅ 퇴장 공지 삽입
      await db.query(`
        INSERT IGNORE INTO chat_notice (chat_room_id, type_code, target_type)
        VALUES (?, 'exit', 'corp')
      `, [room.id]);
    }

    // 2. corp가 먼저 나가고 3일 경과 → 유저 자동 퇴장 처리
    const [corpExitedRooms] = await db.query(`
      SELECT cr.id, cr.user_id FROM chat_rooms cr
      WHERE cr.first_exit_type = 'corp'
        AND cr.first_exit_at IS NOT NULL
        AND TIMESTAMPDIFF(DAY, cr.first_exit_at, NOW()) >= 3
        AND NOT EXISTS (
          SELECT 1 FROM chat_room_status s
          WHERE s.room_id = cr.id AND s.user_type = 'user' AND s.has_exited = 1
        )
    `);

    for (const room of corpExitedRooms) {
      // ✅ 유저도 자동 퇴장 처리
      await db.query(`
        UPDATE chat_room_status
        SET has_exited = 1, exited_at = NOW()
        WHERE room_id = ? AND user_type = 'user'
      `, [room.id]);

      // ✅ 퇴장 공지 삽입
      await db.query(`
        INSERT IGNORE INTO chat_notice (chat_room_id, type_code, target_type)
        VALUES (?, 'exit', 'user')
      `, [room.id]);
    }

    // 3. 양쪽 모두 퇴장한지 7일 경과 → 전체 삭제 (기간 연장)
    const [roomsToDelete] = await db.query(`
      SELECT cr.id FROM chat_rooms cr
      WHERE cr.first_exit_at IS NOT NULL
        AND TIMESTAMPDIFF(DAY, cr.first_exit_at, NOW()) >= 7
        AND EXISTS (
          SELECT 1 FROM chat_room_status s1
          WHERE s1.room_id = cr.id AND s1.user_type = 'user' AND s1.has_exited = 1
        )
        AND EXISTS (
          SELECT 1 FROM chat_room_status s2
          WHERE s2.room_id = cr.id AND s2.user_type = 'corp' AND s2.has_exited = 1
        )
    `);

    const roomIds = roomsToDelete.map(r => r.id);
    if (roomIds.length > 0) {
      const idList = roomIds.join(',');

      // ✅ 순서 중요: 외래키 제약조건 때문에 자식 테이블부터 삭제
      await db.query(`DELETE FROM chat_messages WHERE room_id IN (${idList})`);
      await db.query(`DELETE FROM chat_notice WHERE chat_room_id IN (${idList})`);  
      await db.query(`DELETE FROM chat_room_status WHERE room_id IN (${idList})`);
      await db.query(`DELETE FROM chat_rooms WHERE id IN (${idList})`);

      console.log(`🗑️ ${roomIds.length}개 채팅방 완전 삭제 완료`);
    }

    const autoExitCount = userExitedRooms.length + corpExitedRooms.length;
    
    res.json({
      success: true,
      autoExitCount,
      deletedRooms: roomIds.length,
      message: `자동 퇴장 ${autoExitCount}개, 채팅방 삭제 ${roomIds.length}개 처리 완료`,
    });

    console.log(`✅ 정리 완료: 자동퇴장 ${autoExitCount}, 삭제 ${roomIds.length}`);
    
  } catch (err) {
    console.error('[chat_cleanup] 자동 삭제 오류:', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;