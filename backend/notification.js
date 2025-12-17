// routes/notification.js - FCM 연동된 알림 시스템
const express = require('express');
const router = express.Router();
const db = require('./db');
const { checkAlarmSettings, createAndSendNotification } = require('./fcm_utils');
const { sendNotification } = require('./utils/notify');
const dayjs = require('dayjs');
const utc = require('dayjs/plugin/utc');
const tz = require('dayjs/plugin/timezone');
dayjs.extend(utc);
dayjs.extend(tz);

// ✅ POST /notifications/send - 지원 알림 전송 API
router.post('/send', async (req, res) => {
  try {
    const { typeCode, targetType, targetId, senderType, senderId, variables, linkUrl } = req.body;
    
    console.log('🔔 [알림 전송 요청]', { typeCode, targetType, targetId, senderType, senderId, variables });
    
    // 필수 파라미터 검증
    if (!typeCode || !targetType || !targetId || !senderType || !senderId) {
      return res.status(400).json({
        success: false,
        message: '필수 파라미터가 누락되었습니다.'
      });
    }
    
    // sendNotification 함수 호출
    await sendNotification({
      typeCode,
      targetType,
      targetId,
      senderType,
      senderId,
      variables: variables || {},
      linkUrl
    });
    
    console.log('🔔 [알림 전송 성공]', { typeCode, targetType, targetId });
    
    res.json({
      success: true,
      message: '알림이 전송되었습니다.'
    });
    
  } catch (error) {
    console.error('🔔 [알림 전송 오류]', error);
    res.status(500).json({
      success: false,
      message: '알림 전송 중 오류가 발생했습니다.'
    });
  }
});

// ✅ PATCH /notifications/:id/read → 알림 읽음 처리 (기존 코드 유지)
router.patch('/notifications/:id/read', async (req, res) => {
  const { id } = req.params;

  try {
    const [result] = await db.query(`
      UPDATE notifications
      SET is_read = 1
      WHERE target_id = ?
    `, [id]);

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: '해당 알림 ID를 찾을 수 없습니다.'
      });
    }

    return res.json({
      success: true,
      message: '알림이 읽음 처리되었습니다.'
    });
  } catch (err) {
    console.error('[알림 읽음 처리 오류]', err);
    return res.status(500).json({
      success: false,
      message: '서버 오류로 알림 읽음 처리 실패'
    });
  }
});

// ✅ 모든 알림 읽음 처리 (기존 코드 유지)
router.patch('/read_all', async (req, res) => {
  const { user_id, corp_id } = req.body;

  const targetType = user_id ? 'user' : 'corp';
  const targetId = user_id || corp_id;
  console.log('[read_all 요청]', { user_id, corp_id });

  if (!targetId) {
    return res.status(400).json({ success: false, message: 'user_id 또는 corp_id는 필수입니다.' });
  }

  try {
    const [result] = await db.query(`
      UPDATE notifications
      SET is_read = 1
      WHERE target_type = ? AND target_id = ? AND is_read = 0
    `, [targetType, targetId]);

    console.log('[read_all] targetType:', targetType, 'targetId:', targetId);
    console.log('[read_all] affected:', result.affectedRows);

    res.json({
      success: true,
      updated_count: result.affectedRows
    });
  } catch (err) {
    console.error('[전체 알림 읽음 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// ✅ 알림 목록 조회 API (알람 설정 체크 추가하되 기존 응답 형태 유지)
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
    // ✅ 7일 이상 된 알림 자동 삭제 (KST 기준)
    try {
      const sevenDaysAgo = dayjs().tz('Asia/Seoul').subtract(7, 'day').format('YYYY-MM-DD HH:mm:ss');
      const [deleteResult] = await db.query(`
        DELETE FROM notifications
        WHERE target_type = ? AND target_id = ? AND created_at < ?
      `, [targetType, targetId, sevenDaysAgo]);

      if (deleteResult.affectedRows > 0) {
        console.log(`[알림 자동 삭제] ${targetType}:${targetId} - ${deleteResult.affectedRows}개 삭제 (7일 이상 경과)`);
      }
    } catch (deleteErr) {
      console.error('[알림 자동 삭제 오류]', deleteErr);
      // 삭제 실패해도 조회는 계속 진행
    }

    // 실제 DB에서 알림 조회 (job_post_id 및 채팅방 정보 포함)
    let rows;
    try {
      const [result] = await db.query(`
        SELECT *, job_post_id, chat_room_id, chat_user_id, chat_corp_id
        FROM notifications
        WHERE target_type = ? AND target_id = ?
        ORDER BY created_at DESC
      `, [targetType, targetId]);
      rows = result;
    } catch (err) {
      // job_post_id 또는 채팅방 정보 컬럼이 없는 경우 기존 방식으로 조회
      if (err.code === 'ER_BAD_FIELD_ERROR' && (err.sqlMessage.includes('job_post_id') || err.sqlMessage.includes('chat_room_id'))) {
        console.log('[알림 조회] job_post_id 또는 채팅방 정보 컬럼이 없어서 기존 방식으로 조회');
        const [result] = await db.query(`
          SELECT *
          FROM notifications
          WHERE target_type = ? AND target_id = ?
          ORDER BY created_at DESC
        `, [targetType, targetId]);
        rows = result;
      } else {
        throw err;
      }
    }

    // ✅ 알람 설정 확인 (테이블이 없어도 오류 안나도록)
    let notificationAlarmEnabled = true;
    try {
      notificationAlarmEnabled = await checkAlarmSettings(targetType, targetId, 'notification_alarm_enabled');
    } catch (err) {
      console.log('[알람 설정 테이블 없음] 기본값 사용');
    }
    
    // 알람이 꺼져있으면 빈 배열 반환 (기존 클라이언트 호환성 유지)
    if (!notificationAlarmEnabled) {
      return res.json({ 
        success: true, 
        notifications: []
      });
    }

    // ✅ 기존 응답 형태 그대로 유지
    res.json({ success: true, notifications: rows });
  } catch (err) {
    console.error('[알림 목록 조회 오류]', err);
    res.status(500).json({
      success: false,
      message: '서버 오류'
    });
  }
});

// ✅ 읽지 않은 알림 수 조회 (기존 코드에 알람 설정 체크만 추가)
router.get('/notifications/unread_count', async (req, res) => {
  const { user_id, corp_id } = req.query;

  if (!user_id && !corp_id) {
    return res.status(400).json({ success: false, message: 'user_id 또는 corp_id는 필수입니다.' });
  }

  const targetType = user_id ? 'user' : 'corp';
  const targetId = user_id || corp_id;

  try {
    // ✅ 알람 설정 확인 (테이블이 없어도 오류 안나도록)
    let notificationAlarmEnabled = true;
    try {
      notificationAlarmEnabled = await checkAlarmSettings(targetType, targetId, 'notification_alarm_enabled');
    } catch (err) {
      console.log('[알람 설정 테이블 없음] 기본값 사용');
    }
    
    // 알람이 꺼져있으면 0 반환
    if (!notificationAlarmEnabled) {
      return res.json({
        success: true,
        unread_count: 0
      });
    }

    const [[row]] = await db.query(`
      SELECT COUNT(*) AS count
      FROM notifications
      WHERE target_type = ? AND target_id = ? AND is_read = 0
    `, [targetType, targetId]);

    res.json({
      success: true,
      unread_count: row.count
    });
  } catch (err) {
    console.error('[알림 수 조회 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// 🔥 새로운 알림 생성 API (DB 저장 + FCM 포함)
router.post('/create', async (req, res) => {
  const { target_type, target_id, type_code, sender_id, message, link_url, fcm_title, sender_type } = req.body;

  if (!target_type || !target_id || !type_code || !message) {
    return res.status(400).json({
      success: false,
      message: 'target_type, target_id, type_code, message는 필수입니다.'
    });
  }

  try {
    // sender_type이 없으면 sender_id로 추론 (기존 호환성)
    const inferredSenderType = sender_type || (target_type === 'user' ? 'corp' : 'user');
    
    const nowKST = dayjs().tz('Asia/Seoul').format('YYYY-MM-DD HH:mm:ss');
    
    // 1. DB에 알림 저장 (중복 체크)
    let notificationId = null;
    try {
      // 중복 체크 (같은 타입, 같은 대상, 같은 발신자, 같은 메시지)
      const [[existing]] = await db.query(`
        SELECT id FROM notifications
        WHERE target_type = ? AND target_id = ?
          AND sender_type = ? AND sender_id = ?
          AND type_code = ? AND message = ?
        ORDER BY created_at DESC LIMIT 1
      `, [target_type, target_id, inferredSenderType, sender_id, type_code, message]);
      
      if (!existing) {
        // job_post_id 추출 (link_url에서)
        let jobPostId = null;
        if (link_url) {
          const match = link_url.match(/postId=(\d+)/);
          if (match) {
            jobPostId = parseInt(match[1]);
          }
        }
        
        const [insertResult] = await db.query(`
          INSERT INTO notifications 
          (target_type, target_id, sender_type, sender_id, type_code, message, link_url, job_post_id, created_at)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        `, [target_type, target_id, inferredSenderType, sender_id, type_code, message, link_url, jobPostId, nowKST]);
        
        notificationId = insertResult.insertId;
        console.log(`✅ [알림 DB 저장 완료] id: ${notificationId}, ${type_code} → ${target_type}:${target_id}`);
      } else {
        notificationId = existing.id;
        console.log(`⏭️ [알림 중복 스킵] 이미 존재하는 알림: ${existing.id}`);
      }
    } catch (dbErr) {
      console.error('[알림 DB 저장 오류]', dbErr);
      // DB 저장 실패해도 FCM은 전송 시도
    }

    // 2. FCM 전송 (createAndSendNotification 사용)
    const fcmResult = await createAndSendNotification(
      target_type, 
      target_id, 
      type_code, 
      sender_id, 
      message, 
      link_url, 
      fcm_title
    );

    res.json({
      success: true,
      notification_id: notificationId,
      fcm_sent: fcmResult.fcmSent || false,
      message: '알림이 생성되었습니다.'
    });
  } catch (err) {
    console.error('[알림 생성 API 오류]', err);
    res.status(500).json({
      success: false,
      message: '서버 오류'
    });
  }
});

// ✅ 기존 호환성을 위한 createNotification 함수 (FCM 포함으로 업그레이드)
async function createNotification(targetType, targetId, typeCode, senderId, message, linkUrl = null) {
  try {
    const result = await createAndSendNotification(
      targetType, 
      targetId, 
      typeCode, 
      senderId, 
      message, 
      linkUrl
    );

    console.log(`[알림 생성 완료] ${targetType}:${targetId} - ${typeCode}, FCM: ${result.fcmSent}`);
    return result.success;
  } catch (err) {
    console.error('[알림 생성 오류]', err);
    return false;
  }
}

// ✅ 거절 처리 API (job_card 시스템)
router.post('/reject', async (req, res) => {
  try {
    const { current_user_id, current_user_type, sender_id, sender_type, job_post_id } = req.body;
    
    console.log('🔔 [거절 처리 요청 시작]');
    console.log('🔔 [거절 처리 요청 데이터]', { current_user_id, current_user_type, sender_id, sender_type, job_post_id });
    
    if (!current_user_id || !current_user_type || !sender_id || !sender_type) {
      console.log('🔔 [거절 처리 오류] 필수 파라미터 누락');
      return res.status(400).json({
        success: false,
        message: '필수 파라미터가 누락되었습니다.'
      });
    }

    // job_apply 테이블에서 지원 상태를 'rejected'로 변경
    console.log('🔔 [거절 처리] job_apply 상태 업데이트 시작');
    console.log('🔔 [거절 처리] current_user_type:', current_user_type, 'sender_type:', sender_type);
    
    if (current_user_type === 'user' && sender_type === 'corp') {
      // 사용자가 기업의 지원을 거절 (job_post 작성자가 사용자인 경우)
      console.log('🔔 [거절 처리] 사용자가 기업 지원 거절');
      console.log('🔔 [거절 처리] UPDATE job_apply SET status = "rejected" WHERE post_id = ? AND user_id = ?', [job_post_id, sender_id]);
      
      const [updateResult] = await db.query(
        'UPDATE job_apply SET status = ? WHERE post_id = ? AND user_id = ?',
        ['rejected', job_post_id, sender_id]
      );
      console.log('🔔 [거절 처리] job_apply 업데이트 결과:', updateResult);
    } else if (current_user_type === 'corp' && sender_type === 'user') {
      // 기업이 사용자의 지원을 거절 (job_post 작성자가 기업인 경우)
      console.log('🔔 [거절 처리] 기업이 사용자 지원 거절');
      console.log('🔔 [거절 처리] UPDATE job_apply SET status = "rejected" WHERE post_id = ? AND user_id = ?', [job_post_id, sender_id]);
      
      const [updateResult] = await db.query(
        'UPDATE job_apply SET status = ? WHERE post_id = ? AND user_id = ?',
        ['rejected', job_post_id, sender_id]
      );
      console.log('🔔 [거절 처리] job_apply 업데이트 결과:', updateResult);
    }

    // 거절 시 기존 지원 알림 삭제
    console.log('🔔 [거절 처리] 기존 지원 알림 삭제 시작');
    try {
      const [deleteResult] = await db.query(`
        DELETE FROM notifications 
        WHERE target_type = ? AND target_id = ? 
          AND sender_type = ? AND sender_id = ? 
          AND type_code = 'job_apply'
      `, [current_user_type, current_user_id, sender_type, sender_id]);
      
      console.log('🔔 [거절 처리] 기존 알림 삭제 결과:', deleteResult.affectedRows, '개 삭제');
    } catch (deleteError) {
      console.error('🔔 [거절 처리] 기존 알림 삭제 실패:', deleteError);
      // 삭제 실패해도 거절은 성공으로 처리
    }

    // 거절 알림 전송
    console.log('🔔 [거절 처리] 거절 알림 전송 시작');
    try {
      await sendNotification({
        typeCode: 'job_reject',
        targetType: sender_type,
        targetId: sender_id,
        senderType: current_user_type,
        senderId: current_user_id,
        variables: {},
      });
      console.log('🔔 [거절 처리] 거절 알림 전송 완료');
    } catch (notificationError) {
      console.error('🔔 [거절 처리] 거절 알림 전송 실패:', notificationError);
      // 알림 실패해도 거절은 성공으로 처리
    }

    console.log('🔔 [거절 처리 완료]', { current_user_id, sender_id, job_post_id });
    
    res.json({
      success: true,
      message: '거절 처리되었습니다.'
    });
    
  } catch (error) {
    console.error('🔔 [거절 처리 오류]', error);
    console.error('🔔 [거절 처리 오류] stackTrace:', error.stack);
    res.status(500).json({
      success: false,
      message: '거절 처리 중 오류가 발생했습니다.',
      error: error.message
    });
  }
});

// ✅ 수락 처리 API (job_card 시스템)
router.post('/accept', async (req, res) => {
  try {
    const { current_user_id, current_user_type, sender_id, sender_type, job_post_id } = req.body;
    
    console.log('🔔 [수락 처리 요청 시작]');
    console.log('🔔 [수락 처리 요청 데이터]', { current_user_id, current_user_type, sender_id, sender_type, job_post_id });
    
    if (!current_user_id || !current_user_type || !sender_id || !sender_type) {
      console.log('🔔 [수락 처리 오류] 필수 파라미터 누락');
      return res.status(400).json({
        success: false,
        message: '필수 파라미터가 누락되었습니다.'
      });
    }

    // ✅ 이미 수락된 지원자가 있는지 확인
    const [existingAccepted] = await db.query(
      'SELECT id, user_id FROM job_apply WHERE post_id = ? AND status = ?',
      [job_post_id, 'accepted']
    );

    if (existingAccepted.length > 0) {
      console.log('🔔 [수락 처리 오류] 이미 수락된 지원자가 있음:', existingAccepted[0]);
      return res.status(400).json({
        success: false,
        message: '이미 요청이 완료되었습니다.',
        already_accepted: true
      });
    }

    let chatRoomId = null;
    let message = '수락 처리되었습니다.';
    let chatUserId = null;
    let chatCorpId = null;

    // job_apply 테이블에서 지원 상태를 'accepted'로 변경
    console.log('🔔 [수락 처리] job_apply 상태 업데이트 시작');
    console.log('🔔 [수락 처리] UPDATE job_apply SET status = "accepted" WHERE post_id = ? AND user_id = ?', [job_post_id, sender_id]);

    const [updateResult] = await db.query(
      'UPDATE job_apply SET status = ? WHERE post_id = ? AND user_id = ?',
      ['accepted', job_post_id, sender_id]
    );
    
    console.log('🔔 [수락 처리] job_apply 업데이트 결과:', updateResult);

    // job_post 작성자 정보 조회
    console.log('🔔 [수락 처리] job_post 정보 조회 시작');
    console.log('🔔 [수락 처리] SELECT author_user_id, author_corp_id FROM job_post WHERE id = ?', [job_post_id]);
    
    const [postRows] = await db.query(
      'SELECT author_user_id, author_corp_id FROM job_post WHERE id = ?',
      [job_post_id]
    );
    
    console.log('🔔 [수락 처리] job_post 조회 결과:', postRows);

    if (postRows.length > 0) {
      const post = postRows[0];
      console.log('🔔 [수락 처리] job_post 정보:', post);

      // 채팅방 생성 (job_post 작성자와 지원자 간)
      if (post.author_user_id && post.author_corp_id) {
        // 작성자가 사용자인 경우
        chatUserId = post.author_user_id;
        chatCorpId = sender_id; // 지원자는 기업
      } else if (post.author_corp_id && post.author_user_id) {
        // 작성자가 기업인 경우
        chatCorpId = post.author_corp_id;
        chatUserId = sender_id; // 지원자는 사용자
      } else if (post.author_user_id) {
        // 작성자가 사용자인 경우
        chatUserId = post.author_user_id;
        chatCorpId = sender_id;
      } else if (post.author_corp_id) {
        // 작성자가 기업인 경우
        chatCorpId = post.author_corp_id;
        chatUserId = sender_id;
      }

      if (chatUserId && chatCorpId) {
        console.log('🔔 [수락 처리] 채팅방 생성 시작 - chatUserId:', chatUserId, 'chatCorpId:', chatCorpId);
        
        // 기존 채팅방 확인
        console.log('🔔 [수락 처리] 기존 채팅방 확인');
        const [existingRoom] = await db.query(
          'SELECT id FROM chat_rooms WHERE corp_id = ? AND user_id = ?',
          [chatCorpId, chatUserId]
        );
        
        console.log('🔔 [수락 처리] 기존 채팅방 조회 결과:', existingRoom);

        if (existingRoom.length === 0) {
          console.log('🔔 [수락 처리] 새 채팅방 생성');
          // 새 채팅방 생성
          const nowKST = dayjs().tz('Asia/Seoul').format('YYYY-MM-DD HH:mm:ss');
          const [roomResult] = await db.query(
            'INSERT INTO chat_rooms (corp_id, user_id, created_at) VALUES (?, ?, ?)',
            [chatCorpId, chatUserId, nowKST]
          );
          chatRoomId = roomResult.insertId;
          console.log('🔔 [수락 처리] 채팅방 생성 완료 - chatRoomId:', chatRoomId);

          // 채팅방 상태 초기화
          console.log('🔔 [수락 처리] 채팅방 상태 초기화');
          await db.query(`
            INSERT INTO chat_room_status (room_id, user_type, user_id, is_online, has_exited, last_read_at)
            VALUES
            (?, 'user', ?, 0, 0, ?),
            (?, 'corp', ?, 0, 0, ?)
          `, [chatRoomId, chatUserId, nowKST, chatRoomId, chatCorpId, nowKST]);
          console.log('🔔 [수락 처리] 채팅방 상태 초기화 완료');

          // 기본 공지사항 추가 (all_time)
          console.log('🔔 [수락 처리] 기본 공지사항 추가');
          try {
            // all_time 공지사항 추가
            await db.query(`
              INSERT INTO chat_notice (chat_room_id, type_code, target_type, created_at)
              VALUES (?, 'all_time', 'all', ?)
            `, [chatRoomId, nowKST]);
            console.log('🔔 [수락 처리] all_time 공지사항 추가 완료');
          } catch (noticeError) {
            console.error('🔔 [수락 처리] 공지사항 추가 실패:', noticeError);
            // 공지사항 실패해도 채팅방 생성은 성공으로 처리
          }

          message = '매칭이 완료되었습니다! 채팅방이 생성되었습니다.';
        } else {
          chatRoomId = existingRoom[0].id;
          console.log('🔔 [수락 처리] 기존 채팅방 사용 - chatRoomId:', chatRoomId);

          // ✅ 기존 채팅방의 퇴장 상태를 리셋 (재활성화)
          const nowKST = dayjs().tz('Asia/Seoul').format('YYYY-MM-DD HH:mm:ss');
          const [resetResult] = await db.query(`
            UPDATE chat_room_status
            SET has_exited = 0, last_read_at = ?
            WHERE room_id = ?
          `, [nowKST, chatRoomId]);
          console.log('🔔 [수락 처리] 채팅방 퇴장 상태 리셋 완료 - affected:', resetResult.affectedRows);

          message = '채팅방이 재활성화되었습니다.';
        }
      } else {
        console.log('🔔 [수락 처리] 채팅방 생성 불가 - chatUserId:', chatUserId, 'chatCorpId:', chatCorpId);
      }
    }

    // 수락 알림 전송
    console.log('🔔 [수락 처리] 알림 전송 시작');
    try {
      // 게시물 제목 조회
      console.log('🔔 [수락 처리] 게시물 제목 조회 - job_post_id:', job_post_id);
      const [postTitleRows] = await db.query(
        'SELECT title FROM job_post WHERE id = ?',
        [job_post_id]
      );
      const postTitle = postTitleRows.length > 0 ? postTitleRows[0].title : '게시물';
      console.log('🔔 [수락 처리] 게시물 제목:', postTitle);
      
      // 발신자 이름 조회 (마스킹 처리)
      let senderName = '';
      if (current_user_type === 'user') {
        const [userRows] = await db.query('SELECT name FROM users WHERE id = ?', [current_user_id]);
        if (userRows.length > 0) {
          const name = userRows[0].name;
          // 첫 글자만 표시하고 나머지는 * 처리
          senderName = name.length > 0 ? name[0] + '**' : name;
        }
      } else if (current_user_type === 'corp') {
        const [corpRows] = await db.query('SELECT business_name FROM company WHERE id = ?', [current_user_id]);
        if (corpRows.length > 0) {
          senderName = corpRows[0].business_name; // 기업명은 마스킹 없음
        }
      }
      
      // 수락 알림 메시지 생성
      const acceptMessage = `[${postTitle}] 작업을 ${senderName}님과 함께 하게되었어요! 😎`;
      
      // 채팅방 링크 생성 (chatUserId, chatCorpId는 위에서 정의됨)
      let chatLink = '';
      if (chatUserId && chatCorpId) {
        chatLink = `/chat_detail?corp_id=${chatCorpId}&user_id=${chatUserId}`;
      }
      
      // 채팅방 ID를 variables에 포함
      const notificationVariables = { 
        postTitle, 
        senderName,
        chatRoomId: chatRoomId || null,
        chatUserId: chatUserId || null,
        chatCorpId: chatCorpId || null
      };
      
      // 수락한 사람에게 알림 전송
      await sendNotification({
        typeCode: 'job_accept',
        targetType: sender_type,
        targetId: sender_id,
        senderType: current_user_type,
        senderId: current_user_id,
        variables: notificationVariables,
        linkUrl: chatLink
      });
      
      // 상대방에게도 알림 전송
      const oppositeNotificationVariables = { 
        postTitle, 
        senderName: current_user_type === 'user' ? 
          (await db.query('SELECT name FROM users WHERE id = ?', [current_user_id]))[0][0]?.name || '사용자' :
          (await db.query('SELECT business_name FROM company WHERE id = ?', [current_user_id]))[0][0]?.business_name || '기업',
        chatRoomId: chatRoomId || null,
        chatUserId: chatUserId || null,
        chatCorpId: chatCorpId || null
      };
      
      // 상대방 이름 마스킹 처리
      if (sender_type === 'user') {
        const userName = oppositeNotificationVariables.senderName;
        // 첫 글자만 표시하고 나머지는 ** 처리
        oppositeNotificationVariables.senderName = userName.length > 0 ? userName[0] + '**' : userName;
      }
      
      await sendNotification({
        typeCode: 'job_accept',
        targetType: current_user_type,
        targetId: current_user_id,
        senderType: sender_type,
        senderId: sender_id,
        variables: oppositeNotificationVariables,
        linkUrl: chatLink
      });
      
      console.log('🔔 [수락 처리] 양방향 알림 전송 완료');
    } catch (notificationError) {
      console.error('🔔 [수락 처리] 알림 전송 실패:', notificationError);
      // 알림 실패해도 수락은 성공으로 처리
    }

    console.log('🔔 [수락 처리 완료]', { current_user_id, sender_id, job_post_id, chatRoomId, chatUserId, chatCorpId });

    res.json({
      success: true,
      message: message,
      chat_room_id: chatRoomId,
      chat_user_id: chatUserId,
      chat_corp_id: chatCorpId
    });
    
  } catch (error) {
    console.error('🔔 [수락 처리 오류]', error);
    console.error('🔔 [수락 처리 오류] stackTrace:', error.stack);
    res.status(500).json({
      success: false,
      message: '수락 처리 중 오류가 발생했습니다.',
      error: error.message
    });
  }
});

// ✅ 기존 코드 호환성을 위해 export
module.exports = router;
module.exports.createNotification = createNotification;