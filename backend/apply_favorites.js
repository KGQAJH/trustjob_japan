// favorites_combined.js
const express = require('express');
const pool = require('./db');
const { sendNotification } = require('./utils/notify');

const router = express.Router();

/* =========================
 * 공용 유틸
 * ========================= */
async function getUserName(user_id) {
  const [[row]] = await pool.query(`SELECT name FROM users WHERE id = ?`, [user_id]);
  return row?.name || '유저';
}

async function getCorpName(corp_id) {
  const [[row]] = await pool.query(`SELECT business_name FROM company WHERE id = ?`, [corp_id]);
  return row?.business_name || '기업';
}

async function hasUserApplied(user_id, corp_id) {
  const [rows] = await pool.query(
    `SELECT 1 FROM favorites WHERE user_id = ? AND corp_id = ? LIMIT 1`,
    [user_id, corp_id]
  );
  return rows.length > 0;
}

async function hasCorpFavorited(user_id, corp_id) {
  const [rows] = await pool.query(
    `SELECT 1 FROM favorites_corp WHERE user_id = ? AND corp_id = ? LIMIT 1`,
    [user_id, corp_id]
  );
  return rows.length > 0;
}

async function ensureChatIfBothFavorited(user_id, corp_id) {
  // 양쪽이 매칭(사용자 지원 + 기업 찜)일 때만 채팅방/공지/알림 처리
  const userApplied = await hasUserApplied(user_id, corp_id);
  const corpFavorited = await hasCorpFavorited(user_id, corp_id);
  if (!(userApplied && corpFavorited)) return;

  // 채팅방 중복 체크
  const [existingRoom] = await pool.query(
    `SELECT id FROM chat_rooms WHERE corp_id = ? AND user_id = ?`,
    [corp_id, user_id]
  );

  let roomId = existingRoom[0]?.id;

  if (!roomId) {
    const [roomResult] = await pool.query(
      `INSERT INTO chat_rooms (corp_id, user_id, created_at) VALUES (?, ?, NOW())`,
      [corp_id, user_id]
    );
    roomId = roomResult.insertId;

    // chat_room_status 초기화
    await pool.query(`
      INSERT INTO chat_room_status (room_id, user_type, user_id, is_online, has_exited, last_read_at)
      VALUES
      (?, 'user', ?, 0, 0, NOW()),
      (?, 'corp', ?, 0, 0, NOW())
    `, [roomId, user_id, roomId, corp_id]);

    // all_time 공지 등록
    await pool.query(
      `INSERT INTO chat_notice (chat_room_id, type_code, target_type) VALUES (?, 'all_time', 'all')`,
      [roomId]
    );

    console.log(`[채팅방 생성 및 공지 추가 완료] corp:${corp_id} ↔ user:${user_id}`);
  } else {
    // ✅ 기존 채팅방의 퇴장 상태를 리셋 (재활성화)
    await pool.query(`
      UPDATE chat_room_status
      SET has_exited = 0, last_read_at = NOW()
      WHERE room_id = ?
    `, [roomId]);
    console.log(`[채팅방 재활성화] corp:${corp_id} ↔ user:${user_id}, roomId:${roomId}`);
  }

  // 쌍방 알림
  const userName = await getUserName(user_id);
  const corpName = await getCorpName(corp_id);

  await sendNotification({
    typeCode: 'chat_start',
    targetType: 'user',
    targetId: user_id,
    senderType: 'corp',
    senderId: corp_id,
    variables: { corp: corpName },
    linkUrl: `/chat_detail?corp_id=${corp_id}&user_id=${user_id}`,
  });

  await sendNotification({
    typeCode: 'chat_start',
    targetType: 'corp',
    targetId: corp_id,
    senderType: 'user',
    senderId: user_id,
    variables: { user: userName },
    linkUrl: `/chat_detail?corp_id=${corp_id}&user_id=${user_id}`,
  });
}

/* =========================
 * 1) 사용자 지원 (favorites)
 * ========================= */

// 지원 등록
router.post('/apply', async (req, res) => {
  try {
    const { user_id, corp_id } = req.body;
    if (!user_id || !corp_id) {
      return res.status(400).json({ success: false, message: 'user_id, corp_id는 필수입니다.' });
    }

    // 중복 지원 체크
    const already = await hasUserApplied(user_id, corp_id);
    if (already) {
      return res.status(409).json({ success: false, alreadyApplied: true, message: '이미 지원된 상태입니다.' });
    }

    // favorites 등록
    const [result] = await pool.query(
      `INSERT INTO favorites (user_id, corp_id) VALUES (?, ?)`,
      [user_id, corp_id]
    );

    // 기업에 지원 알림
    const userName = await getUserName(user_id);
    await sendNotification({
      typeCode: 'apply',
      targetType: 'corp',
      targetId: corp_id,
      senderType: 'user',
      senderId: user_id,
      variables: { user: userName },
      linkUrl: `/corp_profile?id=${corp_id}`,
    });

    // 양방향 매칭 시 채팅방/공지/알림 (+ 기존 채팅방 재활성화)
    await ensureChatIfBothFavorited(user_id, corp_id);

    return res.json({
      success: true,
      message: '지원 완료 + 알림 전송',
      data: { id: result.insertId, user_id, corp_id },
    });
  } catch (err) {
    console.error('❌ [ERROR] POST /favorites/apply:', err);
    return res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// 지원 취소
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

    // 채팅방 퇴장 처리 및 exit 공지 (중복 방지)
    const [[room]] = await pool.query(
      `SELECT id FROM chat_rooms WHERE user_id = ? AND corp_id = ?`,
      [user_id, corp_id]
    );

    if (room) {
      const roomId = room.id;

      await pool.query(
        `UPDATE chat_room_status
         SET has_exited = 1, exited_at = NOW()
         WHERE room_id = ? AND user_id = ?`,
        [roomId, user_id]
      );

      const [exists] = await pool.query(
        `SELECT 1 FROM chat_notice
         WHERE chat_room_id = ? AND type_code = 'exit' AND target_type = 'user'`,
        [roomId]
      );

      if (!exists.length) {
        await pool.query(
          `INSERT INTO chat_notice (chat_room_id, type_code, target_type)
           VALUES (?, 'exit', 'user')`,
          [roomId]
        );
      }
    }

    if (result.affectedRows > 0) {
      return res.json({ success: true, message: '지원 취소 완료' });
    }
    return res.status(404).json({ success: false, message: '지원 내역이 없습니다.' });
  } catch (err) {
    console.error('❌ [ERROR] DELETE /favorites/apply:', err);
    return res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// 지원 여부 확인
router.get('/apply/check', async (req, res) => {
  try {
    const { user_id, corp_id } = req.query;
    if (!user_id || !corp_id) {
      return res.status(400).json({ success: false, message: 'user_id, corp_id가 필요합니다.' });
    }
    const applied = await hasUserApplied(user_id, corp_id);
    return res.json({ success: true, applied });
  } catch (err) {
    console.error('❌ [ERROR] GET /favorites/apply/check:', err);
    return res.status(500).json({ success: false, message: '서버 오류' });
  }
});

/* =========================
 * 2) 기업 찜 (favorites_corp)
 * ========================= */

// 찜 등록(업서트)
router.post('/corp-favorite', async (req, res) => {
  try {
    const { user_id, corp_id } = req.body;
    if (!user_id || !corp_id) {
      return res.status(400).json({ error: 'user_id와 corp_id는 필수입니다.' });
    }

    const [result] = await pool.query(
      `INSERT INTO favorites_corp (user_id, corp_id)
       VALUES (?, ?)
       ON DUPLICATE KEY UPDATE created_at = CURRENT_TIMESTAMP`,
      [user_id, corp_id]
    );

    // 양방향 매칭 시 채팅방/공지/알림
    await ensureChatIfBothFavorited(user_id, corp_id);

    return res.status(200).json({ message: '찜이 저장되었습니다.', favoriteId: result.insertId });
  } catch (error) {
    console.error('[POST /favorites/corp-favorite] Error:', error);
    return res.status(500).json({ error: '서버 내부 오류가 발생했습니다.' });
  }
});

// 찜 삭제
router.delete('/corp-favorite', async (req, res) => {
  try {
    const { user_id, corp_id } = req.body;
    if (!user_id || !corp_id) {
      return res.status(400).json({ error: 'user_id와 corp_id는 필수입니다.' });
    }

    const [result] = await pool.query(
      `DELETE FROM favorites_corp WHERE user_id = ? AND corp_id = ?`,
      [user_id, corp_id]
    );

    if (result.affectedRows > 0) {
      return res.status(200).json({ message: '찜이 삭제되었습니다.' });
    }
    return res.status(404).json({ message: '해당 찜 정보를 찾을 수 없습니다.' });
  } catch (error) {
    console.error('[DELETE /favorites/corp-favorite] Error:', error);
    return res.status(500).json({ error: '서버 내부 오류가 발생했습니다.' });
  }
});

// 특정 사용자의 찜 목록
router.get('/corp-favorite', async (req, res) => {
  try {
    const { user_id } = req.query;
    if (!user_id) {
      return res.status(400).json({ error: 'user_id가 필요합니다.' });
    }
    const [rows] = await pool.query(
      `SELECT * FROM favorites_corp WHERE user_id = ?`,
      [user_id]
    );
    return res.status(200).json({ favorites_corp: rows });
  } catch (error) {
    console.error('[GET /favorites/corp-favorite] Error:', error);
    return res.status(500).json({ error: '서버 내부 오류가 발생했습니다.' });
  }
});

// 특정 기업의 찜 목록(유저 이름 포함)
router.get('/corp-favorite/corp', async (req, res) => {
  try {
    const { corp_id } = req.query;
    if (!corp_id) {
      return res.status(400).json({ error: 'corp_id가 필요합니다.' });
    }

    const [rows] = await pool.query(
      `SELECT f.*, u.name AS user_name
       FROM favorites_corp f
       LEFT JOIN users u ON u.id = f.user_id
       WHERE f.corp_id = ?`,
      [corp_id]
    );
    return res.status(200).json({ favorites_corp: rows });
  } catch (error) {
    console.error('[GET /favorites/corp-favorite/corp] Error:', error);
    return res.status(500).json({ error: '서버 내부 오류가 발생했습니다.' });
  }
});

/* =========================
 * 3) 통합 조회: (user_id, corp_id) 페어
 * ========================= */

// 통합 페어(UNION) 조회: 두 테이블에서 (user_id, corp_id)만 모아보기
router.get('/pairs', async (req, res) => {
  try {
    const { user_id, corp_id } = req.query;

    const whereFav = [];
    const paramsFav = [];
    if (user_id) { whereFav.push('user_id = ?'); paramsFav.push(user_id); }
    if (corp_id) { whereFav.push('corp_id = ?'); paramsFav.push(corp_id); }

    const whereFc = [];
    const paramsFc = [];
    if (user_id) { whereFc.push('user_id = ?'); paramsFc.push(user_id); }
    if (corp_id) { whereFc.push('corp_id = ?'); paramsFc.push(corp_id); }

    let sqlFav = `SELECT user_id, corp_id, 'favorites' AS source FROM favorites`;
    if (whereFav.length) sqlFav += ` WHERE ${whereFav.join(' AND ')}`;

    let sqlFc = `SELECT user_id, corp_id, 'favorites_corp' AS source FROM favorites_corp`;
    if (whereFc.length) sqlFc += ` WHERE ${whereFc.join(' AND ')}`;

    const [rows] = await pool.query(`${sqlFav} UNION ALL ${sqlFc}`, [...paramsFav, ...paramsFc]);
    return res.json({ success: true, pairs: rows });
  } catch (err) {
    console.error('❌ [ERROR] GET /favorites/pairs:', err);
    return res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// 필요 시 분리 결과로도 제공 (선택)
router.get('/pairs/separate', async (req, res) => {
  try {
    const { user_id, corp_id } = req.query;

    const conds = [];
    const params = [];
    if (user_id) { conds.push('user_id = ?'); params.push(user_id); }
    if (corp_id) { conds.push('corp_id = ?'); params.push(corp_id); }
    const where = conds.length ? ` WHERE ${conds.join(' AND ')}` : '';

    const [fromFavorites] = await pool.query(
      `SELECT user_id, corp_id FROM favorites${where}`, params
    );
    const [fromFavoritesCorp] = await pool.query(
      `SELECT user_id, corp_id FROM favorites_corp${where}`, params
    );

    return res.json({
      success: true,
      from_favorites: fromFavorites,
      from_favorites_corp: fromFavoritesCorp,
    });
  } catch (err) {
    console.error('❌ [ERROR] GET /favorites/pairs/separate:', err);
    return res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;
