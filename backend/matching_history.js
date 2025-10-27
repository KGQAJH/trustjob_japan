const express = require('express');
const router = express.Router();
const db = require('./db');

// ✅ 매칭 히스토리 조회 (유저용)
router.get('/user', async (req, res) => {
  const { userId } = req.query;

  if (!userId) {
    return res.status(400).json({ success: false, message: 'userId는 필수입니다.' });
  }

  try {
    // 지원한 게시물들의 매칭 상태 조회
    const [rows] = await db.query(`
      SELECT 
        ja.post_id as job_post_id,
        jp.title,
        jp.company_name,
        jp.location,
        jp.pay_amount as salary,
        jp.work_type,
        jp.created_at as job_created_at,
        ja.created_at as applied_at,
        ja.status as application_status,
        c.business_name as corp_name,
        c.id as corp_id,
        CASE 
          WHEN ja.status = 'accepted' THEN '진행중'
          WHEN ja.status = 'rejected' THEN '거절'
          WHEN ja.status = 'cancelled' THEN '취소'
          ELSE '지원'
        END as history_status,
        ja.updated_at as status_updated_at
      FROM job_apply ja
      JOIN job_post jp ON jp.id = ja.post_id
      JOIN company c ON c.id = jp.corp_id
      WHERE ja.user_id = ?
      ORDER BY 
        CASE WHEN ja.status = 'accepted' THEN 0 ELSE 1 END,
        ja.updated_at DESC
    `, [userId]);

    res.json({ success: true, history: rows });
  } catch (err) {
    console.error('[매칭 히스토리 조회 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// ✅ 매칭 히스토리 조회 (기업용)
router.get('/corp', async (req, res) => {
  const { corpId } = req.query;

  if (!corpId) {
    return res.status(400).json({ success: false, message: 'corpId는 필수입니다.' });
  }

  try {
    // 기업이 수락/거절한 지원들의 히스토리 조회
    const [rows] = await db.query(`
      SELECT 
        ja.post_id as job_post_id,
        jp.title,
        jp.company_name,
        jp.location,
        jp.pay_amount as salary,
        jp.work_type,
        jp.created_at as job_created_at,
        ja.created_at as applied_at,
        ja.status as application_status,
        u.name as user_name,
        u.id as user_id,
        CASE 
          WHEN ja.status = 'accepted' THEN '진행중'
          WHEN ja.status = 'rejected' THEN '거절'
          WHEN ja.status = 'cancelled' THEN '취소'
          ELSE '지원'
        END as history_status,
        ja.updated_at as status_updated_at
      FROM job_apply ja
      JOIN job_post jp ON jp.id = ja.post_id
      JOIN users u ON u.id = ja.user_id
      WHERE jp.corp_id = ?
      ORDER BY 
        CASE WHEN ja.status = 'accepted' THEN 0 ELSE 1 END,
        ja.updated_at DESC
    `, [corpId]);

    res.json({ success: true, history: rows });
  } catch (err) {
    console.error('[매칭 히스토리 조회 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// ✅ 매칭 취소 API
router.post('/cancel', async (req, res) => {
  const { userId, corpId, jobPostId, userType } = req.body;

  if (!userId || !corpId || !jobPostId || !userType) {
    return res.status(400).json({ success: false, message: '필수 파라미터가 누락되었습니다.' });
  }

  try {
    // 지원 상태를 취소로 변경
    await db.query(
      'UPDATE job_apply SET status = ?, updated_at = NOW() WHERE user_id = ? AND post_id = ?',
      ['cancelled', userId, jobPostId]
    );

    // 상대방에게 알림 전송
    const targetUserId = userType === 'user' ? corpId : userId;
    const targetType = userType === 'user' ? 'corp' : 'user';
    
    const notificationMessage = `아쉽게도.. ${userType === 'user' ? '기업' : '유저'}님과의 직잡이 원할하지않았어요.. 😓 직잡 취소에 동의하시나요?`;
    
    await db.query(
      `INSERT INTO notifications (type_code, target_type, target_id, sender_type, sender_id, message, job_post_id, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, NOW())`,
      ['job_cancel', targetType, targetUserId, userType, userType === 'user' ? userId : corpId, notificationMessage, jobPostId]
    );

    res.json({ success: true, message: '매칭이 취소되었습니다.' });
  } catch (err) {
    console.error('[매칭 취소 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

// ✅ 매칭 취소 동의 API
router.post('/cancel_agree', async (req, res) => {
  const { userId, corpId, jobPostId } = req.body;

  if (!userId || !corpId || !jobPostId) {
    return res.status(400).json({ success: false, message: '필수 파라미터가 누락되었습니다.' });
  }

  try {
    // 지원 상태를 취소로 확정
    await db.query(
      'UPDATE job_apply SET status = ?, updated_at = NOW() WHERE user_id = ? AND post_id = ?',
      ['cancelled', userId, jobPostId]
    );

    res.json({ success: true, message: '매칭 취소가 확정되었습니다.' });
  } catch (err) {
    console.error('[매칭 취소 동의 오류]', err);
    res.status(500).json({ success: false, message: '서버 오류' });
  }
});

module.exports = router;
