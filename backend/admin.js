// admin.js - 관리자 페이지 라우터
const express = require('express');
const router = express.Router();
const db = require('./db');
const path = require('path');
const multer = require('multer');
const fs = require('fs').promises;
const { sendBroadcastNotification } = require('./utils/send_push');

// Multer 설정 (광고 이미지 업로드용)
const storage = multer.diskStorage({
  destination: async (req, file, cb) => {
    const uploadDir = path.join(__dirname, '../assets/ads/big');
    try {
      await fs.mkdir(uploadDir, { recursive: true });
    } catch (err) {
      console.error('디렉토리 생성 실패:', err);
    }
    cb(null, uploadDir);
  },
  filename: (req, file, cb) => {
    const ext = path.extname(file.originalname);
    const filename = `ad_${Date.now()}${ext}`;
    cb(null, filename);
  }
});

const upload = multer({
  storage,
  limits: { fileSize: 10 * 1024 * 1024 }, // 10MB
  fileFilter: (req, file, cb) => {
    const allowedTypes = /jpeg|jpg|png|gif|svg/;
    const extname = allowedTypes.test(path.extname(file.originalname).toLowerCase());
    const mimetype = allowedTypes.test(file.mimetype);

    if (extname && mimetype) {
      cb(null, true);
    } else {
      cb(new Error('이미지 파일만 업로드 가능합니다.'));
    }
  }
});

// ========================================
// 1. 대시보드 홈페이지
// ========================================
router.get('/', (req, res) => {
  res.sendFile(path.join(__dirname, 'public/admin/index.html'));
});

// ========================================
// 2. 통계 API
// ========================================

/**
 * GET /admin/stats - 전체 통계 조회
 */
router.get('/stats', async (req, res) => {
  try {
    // 총 유저 수
    const [userCount] = await db.query('SELECT COUNT(*) as count FROM users');

    // 총 기업 수
    const [companyCount] = await db.query('SELECT COUNT(*) as count FROM company');

    // 오늘 가입한 유저 수
    const [todayUsers] = await db.query(
      `SELECT COUNT(*) as count FROM users
       WHERE DATE(created_at) = CURDATE()`
    );

    // 오늘 가입한 기업 수
    const [todayCompanies] = await db.query(
      `SELECT COUNT(*) as count FROM company
       WHERE DATE(created_at) = CURDATE()`
    );

    // 진행 중인 매칭 수
    const [activeMatches] = await db.query(
      `SELECT COUNT(*) as count FROM etjob_match_info
       WHERE detail_type NOT IN ('cancel', 'timeout', 'rejected')`
    );

    // 오늘 생성된 채팅방 수
    const [todayChats] = await db.query(
      `SELECT COUNT(*) as count FROM chat_rooms
       WHERE DATE(created_at) = CURDATE()`
    );

    res.json({
      totalUsers: userCount[0].count,
      totalCompanies: companyCount[0].count,
      todayUsers: todayUsers[0].count,
      todayCompanies: todayCompanies[0].count,
      activeMatches: activeMatches[0].count,
      todayChats: todayChats[0].count
    });
  } catch (error) {
    console.error('[ADMIN] 통계 조회 실패:', error);
    res.status(500).json({ error: '통계 조회 실패', message: error.message });
  }
});

/**
 * GET /admin/online - 동시접속자 수 (Socket.io)
 */
router.get('/online', (req, res) => {
  try {
    // app.js에서 io 객체를 전역으로 설정했다고 가정
    const io = req.app.get('io');

    if (!io) {
      return res.json({ online: 0, message: 'Socket.io not initialized' });
    }

    // 연결된 소켓 수 확인
    const sockets = io.sockets.sockets;
    const onlineCount = sockets.size;

    res.json({
      online: onlineCount,
      timestamp: new Date().toISOString()
    });
  } catch (error) {
    console.error('[ADMIN] 접속자 수 조회 실패:', error);
    res.status(500).json({ error: '접속자 수 조회 실패', message: error.message });
  }
});

// ========================================
// 3. 푸시 알림 전송
// ========================================

/**
 * POST /admin/push - 전체 푸시 알림 전송
 * Body: { title, body, type }
 */
router.post('/push', async (req, res) => {
  const { title, body, type = 'all' } = req.body;

  if (!title || !body) {
    return res.status(400).json({ error: '제목과 내용을 입력하세요.' });
  }

  try {
    let tokens = [];

    // FCM 토큰 조회
    if (type === 'all' || type === 'users') {
      const [userTokens] = await db.query(
        `SELECT fcm_token FROM users WHERE fcm_token IS NOT NULL AND fcm_token != ''`
      );
      tokens = tokens.concat(userTokens.map(row => row.fcm_token));
    }

    if (type === 'all' || type === 'companies') {
      const [companyTokens] = await db.query(
        `SELECT fcm_token FROM company WHERE fcm_token IS NOT NULL AND fcm_token != ''`
      );
      tokens = tokens.concat(companyTokens.map(row => row.fcm_token));
    }

    if (tokens.length === 0) {
      return res.status(404).json({ error: '전송할 토큰이 없습니다.' });
    }

    // 중복 제거
    tokens = [...new Set(tokens)];

    console.log(`[ADMIN] 푸시 전송 시작: ${tokens.length}개 토큰`);

    // FCM 전송 (배치 처리)
    const batchSize = 500; // FCM은 한 번에 500개까지
    let successCount = 0;
    let failCount = 0;

    for (let i = 0; i < tokens.length; i += batchSize) {
      const batch = tokens.slice(i, i + batchSize);

      try {
        await sendBroadcastNotification({
          title,
          body,
          tokens: batch,
          data: {
            type: 'admin_broadcast',
            timestamp: new Date().toISOString()
          }
        });
        successCount += batch.length;
      } catch (err) {
        console.error(`[ADMIN] 배치 ${i}-${i + batchSize} 전송 실패:`, err);
        failCount += batch.length;
      }
    }

    res.json({
      success: true,
      message: '푸시 알림 전송 완료',
      totalTokens: tokens.length,
      successCount,
      failCount
    });
  } catch (error) {
    console.error('[ADMIN] 푸시 전송 실패:', error);
    res.status(500).json({ error: '푸시 전송 실패', message: error.message });
  }
});

// ========================================
// 4. 광고 이미지 관리
// ========================================

/**
 * GET /admin/ads - 광고 이미지 목록 조회
 */
router.get('/ads', async (req, res) => {
  try {
    const adsDir = path.join(__dirname, '../assets/ads/big');

    // 디렉토리 확인
    try {
      await fs.access(adsDir);
    } catch {
      await fs.mkdir(adsDir, { recursive: true });
      return res.json({ ads: [] });
    }

    const files = await fs.readdir(adsDir);
    const imageFiles = files.filter(file => /\.(jpg|jpeg|png|gif|svg)$/i.test(file));

    const ads = imageFiles.map(file => ({
      filename: file,
      url: `/assets/ads/big/${file}`,
      path: path.join(adsDir, file)
    }));

    res.json({ ads });
  } catch (error) {
    console.error('[ADMIN] 광고 목록 조회 실패:', error);
    res.status(500).json({ error: '광고 목록 조회 실패', message: error.message });
  }
});

/**
 * POST /admin/ads/upload - 광고 이미지 업로드
 */
router.post('/ads/upload', upload.single('image'), async (req, res) => {
  try {
    if (!req.file) {
      return res.status(400).json({ error: '이미지 파일을 선택하세요.' });
    }

    console.log('[ADMIN] 광고 이미지 업로드:', req.file.filename);

    res.json({
      success: true,
      message: '이미지 업로드 성공',
      filename: req.file.filename,
      url: `/assets/ads/big/${req.file.filename}`,
      size: req.file.size
    });
  } catch (error) {
    console.error('[ADMIN] 광고 이미지 업로드 실패:', error);
    res.status(500).json({ error: '업로드 실패', message: error.message });
  }
});

/**
 * DELETE /admin/ads/:filename - 광고 이미지 삭제
 */
router.delete('/ads/:filename', async (req, res) => {
  try {
    const { filename } = req.params;
    const filePath = path.join(__dirname, '../assets/ads/big', filename);

    // 파일 존재 확인
    await fs.access(filePath);

    // 파일 삭제
    await fs.unlink(filePath);

    console.log('[ADMIN] 광고 이미지 삭제:', filename);

    res.json({
      success: true,
      message: '이미지 삭제 완료',
      filename
    });
  } catch (error) {
    console.error('[ADMIN] 광고 이미지 삭제 실패:', error);
    res.status(404).json({ error: '파일을 찾을 수 없습니다.', message: error.message });
  }
});

// ========================================
// 5. 유저/기업 관리
// ========================================

/**
 * GET /admin/users - 최근 가입 유저 목록
 */
router.get('/users', async (req, res) => {
  try {
    const limit = parseInt(req.query.limit) || 20;
    const offset = parseInt(req.query.offset) || 0;

    const [users] = await db.query(
      `SELECT id, name, phone, email, created_at, profile_hidden
       FROM users
       ORDER BY created_at DESC
       LIMIT ? OFFSET ?`,
      [limit, offset]
    );

    res.json({ users });
  } catch (error) {
    console.error('[ADMIN] 유저 목록 조회 실패:', error);
    res.status(500).json({ error: '유저 목록 조회 실패', message: error.message });
  }
});

/**
 * GET /admin/companies - 최근 가입 기업 목록
 */
router.get('/companies', async (req, res) => {
  try {
    const limit = parseInt(req.query.limit) || 20;
    const offset = parseInt(req.query.offset) || 0;

    const [companies] = await db.query(
      `SELECT id, corpName, corpPhone, corpEmail, created_at, profile_hidden
       FROM company
       ORDER BY created_at DESC
       LIMIT ? OFFSET ?`,
      [limit, offset]
    );

    res.json({ companies });
  } catch (error) {
    console.error('[ADMIN] 기업 목록 조회 실패:', error);
    res.status(500).json({ error: '기업 목록 조회 실패', message: error.message });
  }
});

// ========================================
// 6. 로그 조회
// ========================================

/**
 * GET /admin/logs - 최근 에러 로그 조회 (선택사항)
 */
router.get('/logs', async (req, res) => {
  try {
    const logType = req.query.type || 'error';
    const lines = parseInt(req.query.lines) || 100;

    // PM2 로그 경로
    const logPath = logType === 'error'
      ? '/Users/jh/.pm2/logs/trustjob-backend-error.log'
      : '/Users/jh/.pm2/logs/trustjob-backend-out.log';

    const { exec } = require('child_process');
    exec(`tail -n ${lines} ${logPath}`, (error, stdout, stderr) => {
      if (error) {
        return res.status(500).json({ error: '로그 조회 실패', message: error.message });
      }

      res.json({
        logType,
        lines: stdout.split('\n').filter(line => line.trim())
      });
    });
  } catch (error) {
    console.error('[ADMIN] 로그 조회 실패:', error);
    res.status(500).json({ error: '로그 조회 실패', message: error.message });
  }
});

module.exports = router;
