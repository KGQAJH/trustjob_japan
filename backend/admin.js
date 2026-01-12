// admin.js - 관리자 페이지 라우터 (개선 버전)
// FCM Proxy를 통한 푸시 알림 전송 (Firebase SDK 불필요)
// fcm_utils.js의 sendMultipleFCMNotifications를 사용하여 공지사항 발송
const express = require('express');
const router = express.Router();
const db = require('./db');
const path = require('path');
const multer = require('multer');
const fs = require('fs').promises;
const os = require('os');
const { sendMultipleFCMNotifications } = require('./fcm_utils');
const AWS = require('aws-sdk');
const sharp = require('sharp');

// ✅ JSON body parser 추가 (admin 라우터가 app.js의 body parser 이전에 마운트되므로)
router.use(express.json({ limit: '10mb' }));
router.use(express.urlencoded({ extended: true, limit: '10mb' }));

// AWS S3 설정
const s3 = new AWS.S3({
  accessKeyId: process.env.AWS_ACCESS_KEY_ID,
  secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY,
  region: process.env.AWS_REGION || 'ap-northeast-2'
});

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
// 2. 통계 API (개선됨)
// ========================================

/**
 * GET /admin/stats - 전체 통계 조회
 */
router.get('/stats', async (req, res) => {
  try {
    // 기본 통계
    const [userCount] = await db.query('SELECT COUNT(*) as count FROM users WHERE deleted_at IS NULL');
    const [companyCount] = await db.query('SELECT COUNT(*) as count FROM company');

    const [todayUsers] = await db.query(
      `SELECT COUNT(*) as count FROM users
       WHERE DATE(created_at) = CURDATE() AND deleted_at IS NULL`
    );

    const [todayCompanies] = await db.query(
      `SELECT COUNT(*) as count FROM company
       WHERE DATE(created_at) = CURDATE()`
    );

    const [activeMatches] = await db.query(
      `SELECT COUNT(*) as count FROM etjob_match_info
       WHERE detail_type NOT IN ('cancel', 'timeout', 'rejected')`
    );

    const [todayChats] = await db.query(
      `SELECT COUNT(*) as count FROM chat_rooms
       WHERE DATE(created_at) = CURDATE()`
    );

    // ✅ FCM 통계 추가
    const [fcmUserTokens] = await db.query(
      `SELECT COUNT(*) as count FROM fcm_tokens
       WHERE target_type = 'user' AND is_active = 1`
    );

    const [fcmCorpTokens] = await db.query(
      `SELECT COUNT(*) as count FROM fcm_tokens
       WHERE target_type = 'corp' AND is_active = 1`
    );

    // ✅ 오늘 알림 발송 수
    const [todayNotifications] = await db.query(
      `SELECT COUNT(*) as count FROM notifications
       WHERE DATE(created_at) = CURDATE()`
    );

    res.json({
      totalUsers: userCount[0].count,
      totalCompanies: companyCount[0].count,
      todayUsers: todayUsers[0].count,
      todayCompanies: todayCompanies[0].count,
      activeMatches: activeMatches[0].count,
      todayChats: todayChats[0].count,
      fcmUserTokens: fcmUserTokens[0].count,
      fcmCorpTokens: fcmCorpTokens[0].count,
      fcmTotalTokens: fcmUserTokens[0].count + fcmCorpTokens[0].count,
      todayNotifications: todayNotifications[0].count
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
    const io = req.app.get('io');

    if (!io) {
      return res.json({ online: 0, message: 'Socket.io not initialized' });
    }

    const sockets = io.sockets.sockets;
    const onlineCount = sockets.size;

    // ✅ 유저 타입별 통계 (globalUser가 설정된 소켓만 카운트)
    let userCount = 0;
    let corpCount = 0;
    const uniqueUsers = new Set();
    const uniqueCorps = new Set();

    sockets.forEach((socket) => {
      const data = socket.data;
      if (data?.globalUser) {
        if (data.userType === 'user' && data.userId) {
          uniqueUsers.add(data.userId);
          userCount++;
        } else if (data.userType === 'corp' && data.corpId) {
          uniqueCorps.add(data.corpId);
          corpCount++;
        }
      }
    });

    res.json({
      online: onlineCount,
      details: {
        total: onlineCount,
        globalConnections: userCount + corpCount,
        users: uniqueUsers.size,
        corps: uniqueCorps.size,
        chatConnections: onlineCount - (userCount + corpCount)
      },
      timestamp: new Date().toISOString()
    });
  } catch (error) {
    console.error('[ADMIN] 접속자 수 조회 실패:', error);
    res.status(500).json({ error: '접속자 수 조회 실패', message: error.message });
  }
});

// ✅ 대시보드 통계 API들
/**
 * GET /admin/weekly-stats - 일주일치 가입자 수와 결제 금액
 */
router.get('/weekly-stats', async (req, res) => {
  try {
    // 오늘을 제외한 지난 6일의 날짜 배열 생성
    const dates = [];
    for (let i = 6; i >= 1; i--) {
      const date = new Date();
      date.setDate(date.getDate() - i);
      dates.push(date.toISOString().split('T')[0]);
    }

    // 일별 유저 가입 수
    const [userSignups] = await db.query(
      `SELECT DATE_FORMAT(created_at, '%Y-%m-%d') as date, COUNT(*) as count
       FROM users
       WHERE deleted_at IS NULL
       AND DATE(created_at) >= DATE_SUB(CURDATE(), INTERVAL 6 DAY)
       AND DATE(created_at) < CURDATE()
       GROUP BY DATE(created_at)
       ORDER BY date`
    );

    // 일별 기업 가입 수
    const [companySignups] = await db.query(
      `SELECT DATE_FORMAT(created_at, '%Y-%m-%d') as date, COUNT(*) as count
       FROM company
       WHERE DATE(created_at) >= DATE_SUB(CURDATE(), INTERVAL 6 DAY)
       AND DATE(created_at) < CURDATE()
       GROUP BY DATE(created_at)
       ORDER BY date`
    );

    // 일별 유저 결제 금액 (product_id에서 가격 추출: coin_2000 또는 seed_2000 -> 2000원)
    const [userPayments] = await db.query(
      `SELECT DATE_FORMAT(purchased_at, '%Y-%m-%d') as date,
              SUM(CAST(REPLACE(REPLACE(product_id, 'coin_', ''), 'seed_', '') AS UNSIGNED)) as amount
       FROM user_consumable_purchases
       WHERE DATE(purchased_at) >= DATE_SUB(CURDATE(), INTERVAL 6 DAY)
       AND DATE(purchased_at) < CURDATE()
       GROUP BY DATE(purchased_at)
       ORDER BY date`
    );

    // 일별 기업 결제 금액 (product_id에서 가격 추출: coin_2000 또는 seed_2000 -> 2000원)
    const [companyPayments] = await db.query(
      `SELECT DATE_FORMAT(purchased_at, '%Y-%m-%d') as date,
              SUM(CAST(REPLACE(REPLACE(product_id, 'coin_', ''), 'seed_', '') AS UNSIGNED)) as amount
       FROM corp_consumable_purchases
       WHERE DATE(purchased_at) >= DATE_SUB(CURDATE(), INTERVAL 6 DAY)
       AND DATE(purchased_at) < CURDATE()
       GROUP BY DATE(purchased_at)
       ORDER BY date`
    );

    // 데이터를 날짜별로 매핑
    const signupData = dates.map(date => {
      const userCount = userSignups.find(s => s.date === date)?.count || 0;
      const companyCount = companySignups.find(s => s.date === date)?.count || 0;
      return {
        date,
        users: parseInt(userCount) || 0,
        companies: parseInt(companyCount) || 0,
        total: (parseInt(userCount) || 0) + (parseInt(companyCount) || 0)
      };
    });

    const paymentData = dates.map(date => {
      const userAmount = userPayments.find(p => p.date === date)?.amount || 0;
      const companyAmount = companyPayments.find(p => p.date === date)?.amount || 0;
      return {
        date,
        users: parseInt(userAmount) || 0,
        companies: parseInt(companyAmount) || 0,
        total: (parseInt(userAmount) || 0) + (parseInt(companyAmount) || 0)
      };
    });

    // 월별 통계 추가
    // 지난달 (전체)
    const [[lastMonthUserSignups]] = await db.query(
      `SELECT COUNT(*) as count
       FROM users
       WHERE deleted_at IS NULL
       AND DATE_FORMAT(created_at, '%Y-%m') = DATE_FORMAT(DATE_SUB(CURDATE(), INTERVAL 1 MONTH), '%Y-%m')`
    );

    const [[lastMonthCompanySignups]] = await db.query(
      `SELECT COUNT(*) as count
       FROM company
       WHERE DATE_FORMAT(created_at, '%Y-%m') = DATE_FORMAT(DATE_SUB(CURDATE(), INTERVAL 1 MONTH), '%Y-%m')`
    );

    const [[lastMonthUserPayments]] = await db.query(
      `SELECT SUM(CAST(REPLACE(REPLACE(product_id, 'coin_', ''), 'seed_', '') AS UNSIGNED)) as amount
       FROM user_consumable_purchases
       WHERE DATE_FORMAT(purchased_at, '%Y-%m') = DATE_FORMAT(DATE_SUB(CURDATE(), INTERVAL 1 MONTH), '%Y-%m')`
    );

    const [[lastMonthCompanyPayments]] = await db.query(
      `SELECT SUM(CAST(REPLACE(REPLACE(product_id, 'coin_', ''), 'seed_', '') AS UNSIGNED)) as amount
       FROM corp_consumable_purchases
       WHERE DATE_FORMAT(purchased_at, '%Y-%m') = DATE_FORMAT(DATE_SUB(CURDATE(), INTERVAL 1 MONTH), '%Y-%m')`
    );

    // 이번달 (현재까지)
    const [[thisMonthUserSignups]] = await db.query(
      `SELECT COUNT(*) as count
       FROM users
       WHERE deleted_at IS NULL
       AND DATE_FORMAT(created_at, '%Y-%m') = DATE_FORMAT(CURDATE(), '%Y-%m')`
    );

    const [[thisMonthCompanySignups]] = await db.query(
      `SELECT COUNT(*) as count
       FROM company
       WHERE DATE_FORMAT(created_at, '%Y-%m') = DATE_FORMAT(CURDATE(), '%Y-%m')`
    );

    const [[thisMonthUserPayments]] = await db.query(
      `SELECT SUM(CAST(REPLACE(REPLACE(product_id, 'coin_', ''), 'seed_', '') AS UNSIGNED)) as amount
       FROM user_consumable_purchases
       WHERE DATE_FORMAT(purchased_at, '%Y-%m') = DATE_FORMAT(CURDATE(), '%Y-%m')`
    );

    const [[thisMonthCompanyPayments]] = await db.query(
      `SELECT SUM(CAST(REPLACE(REPLACE(product_id, 'coin_', ''), 'seed_', '') AS UNSIGNED)) as amount
       FROM corp_consumable_purchases
       WHERE DATE_FORMAT(purchased_at, '%Y-%m') = DATE_FORMAT(CURDATE(), '%Y-%m')`
    );

    res.json({
      success: true,
      signups: signupData,
      payments: paymentData,
      monthly: {
        lastMonth: {
          signups: {
            users: parseInt(lastMonthUserSignups?.count) || 0,
            companies: parseInt(lastMonthCompanySignups?.count) || 0,
            total: (parseInt(lastMonthUserSignups?.count) || 0) + (parseInt(lastMonthCompanySignups?.count) || 0)
          },
          payments: {
            users: parseInt(lastMonthUserPayments?.amount) || 0,
            companies: parseInt(lastMonthCompanyPayments?.amount) || 0,
            total: (parseInt(lastMonthUserPayments?.amount) || 0) + (parseInt(lastMonthCompanyPayments?.amount) || 0)
          }
        },
        thisMonth: {
          signups: {
            users: parseInt(thisMonthUserSignups?.count) || 0,
            companies: parseInt(thisMonthCompanySignups?.count) || 0,
            total: (parseInt(thisMonthUserSignups?.count) || 0) + (parseInt(thisMonthCompanySignups?.count) || 0)
          },
          payments: {
            users: parseInt(thisMonthUserPayments?.amount) || 0,
            companies: parseInt(thisMonthCompanyPayments?.amount) || 0,
            total: (parseInt(thisMonthUserPayments?.amount) || 0) + (parseInt(thisMonthCompanyPayments?.amount) || 0)
          }
        }
      }
    });
  } catch (error) {
    console.error('[ADMIN] 주간 통계 조회 실패:', error);
    res.status(500).json({ error: '주간 통계 조회 실패', message: error.message });
  }
});

/**
 * GET /admin/daily-active-users - 일주일치 DAU(Daily Active Users) 통계
 */
router.get('/daily-active-users', async (req, res) => {
  try {
    // 오늘을 제외한 지난 6일의 날짜 배열 생성
    const dates = [];
    for (let i = 6; i >= 1; i--) {
      const date = new Date();
      date.setDate(date.getDate() - i);
      dates.push(date.toISOString().split('T')[0]);
    }

    // 일별 유저 DAU
    const [userDAU] = await db.query(
      `SELECT access_date as date, COUNT(DISTINCT user_id) as count
       FROM daily_active_users
       WHERE user_type = 'user'
       AND access_date >= DATE_SUB(CURDATE(), INTERVAL 6 DAY)
       AND access_date < CURDATE()
       GROUP BY access_date
       ORDER BY access_date`
    );

    // 일별 기업 DAU
    const [corpDAU] = await db.query(
      `SELECT access_date as date, COUNT(DISTINCT corp_id) as count
       FROM daily_active_users
       WHERE user_type = 'corp'
       AND access_date >= DATE_SUB(CURDATE(), INTERVAL 6 DAY)
       AND access_date < CURDATE()
       GROUP BY access_date
       ORDER BY access_date`
    );

    // 오늘의 DAU (실시간)
    const [[todayUserDAU]] = await db.query(
      `SELECT COUNT(DISTINCT user_id) as count
       FROM daily_active_users
       WHERE user_type = 'user' AND access_date = CURDATE()`
    );

    const [[todayCorpDAU]] = await db.query(
      `SELECT COUNT(DISTINCT corp_id) as count
       FROM daily_active_users
       WHERE user_type = 'corp' AND access_date = CURDATE()`
    );

    // 데이터를 날짜별로 매핑
    const dauData = dates.map(date => {
      const userCount = userDAU.find(d => d.date === date)?.count || 0;
      const corpCount = corpDAU.find(d => d.date === date)?.count || 0;
      return {
        date,
        users: parseInt(userCount) || 0,
        companies: parseInt(corpCount) || 0,
        total: (parseInt(userCount) || 0) + (parseInt(corpCount) || 0)
      };
    });

    // 월별 DAU (지난달 전체, 이번달 현재까지)
    const [[lastMonthUserDAU]] = await db.query(
      `SELECT COUNT(DISTINCT user_id) as count
       FROM daily_active_users
       WHERE user_type = 'user'
       AND DATE_FORMAT(access_date, '%Y-%m') = DATE_FORMAT(DATE_SUB(CURDATE(), INTERVAL 1 MONTH), '%Y-%m')`
    );

    const [[lastMonthCorpDAU]] = await db.query(
      `SELECT COUNT(DISTINCT corp_id) as count
       FROM daily_active_users
       WHERE user_type = 'corp'
       AND DATE_FORMAT(access_date, '%Y-%m') = DATE_FORMAT(DATE_SUB(CURDATE(), INTERVAL 1 MONTH), '%Y-%m')`
    );

    const [[thisMonthUserDAU]] = await db.query(
      `SELECT COUNT(DISTINCT user_id) as count
       FROM daily_active_users
       WHERE user_type = 'user'
       AND DATE_FORMAT(access_date, '%Y-%m') = DATE_FORMAT(CURDATE(), '%Y-%m')`
    );

    const [[thisMonthCorpDAU]] = await db.query(
      `SELECT COUNT(DISTINCT corp_id) as count
       FROM daily_active_users
       WHERE user_type = 'corp'
       AND DATE_FORMAT(access_date, '%Y-%m') = DATE_FORMAT(CURDATE(), '%Y-%m')`
    );

    res.json({
      success: true,
      dau: dauData,
      today: {
        users: parseInt(todayUserDAU?.count) || 0,
        companies: parseInt(todayCorpDAU?.count) || 0,
        total: (parseInt(todayUserDAU?.count) || 0) + (parseInt(todayCorpDAU?.count) || 0)
      },
      monthly: {
        lastMonth: {
          users: parseInt(lastMonthUserDAU?.count) || 0,
          companies: parseInt(lastMonthCorpDAU?.count) || 0,
          total: (parseInt(lastMonthUserDAU?.count) || 0) + (parseInt(lastMonthCorpDAU?.count) || 0)
        },
        thisMonth: {
          users: parseInt(thisMonthUserDAU?.count) || 0,
          companies: parseInt(thisMonthCorpDAU?.count) || 0,
          total: (parseInt(thisMonthUserDAU?.count) || 0) + (parseInt(thisMonthCorpDAU?.count) || 0)
        }
      }
    });
  } catch (error) {
    console.error('[ADMIN] DAU 통계 조회 실패:', error);
    res.status(500).json({ error: 'DAU 통계 조회 실패', message: error.message });
  }
});

/**
 * GET /admin/active-ads - 현재 활성화된 광고와 남은 시간
 */
router.get('/active-ads', async (req, res) => {
  try {
    // 유저 활성 광고
    const [userAds] = await db.query(
      `SELECT
        uaa.user_id,
        u.name as user_name,
        uaa.ad_type,
        uaa.expires_at,
        TIMESTAMPDIFF(SECOND, NOW(), uaa.expires_at) as seconds_left
       FROM user_active_ads uaa
       LEFT JOIN users u ON uaa.user_id = u.id
       WHERE uaa.expires_at > NOW()
       ORDER BY uaa.expires_at ASC`
    );

    // 기업 활성 광고
    const [corpAds] = await db.query(
      `SELECT
        caa.corp_id,
        c.business_name as corp_name,
        caa.ad_type,
        caa.expires_at,
        TIMESTAMPDIFF(SECOND, NOW(), caa.expires_at) as seconds_left
       FROM corp_active_ads caa
       LEFT JOIN company c ON caa.corp_id = c.id
       WHERE caa.expires_at > NOW()
       ORDER BY caa.expires_at ASC`
    );

    // 광고 타입별 통계
    const userAdsByType = {};
    const corpAdsByType = {};

    userAds.forEach(ad => {
      if (!userAdsByType[ad.ad_type]) {
        userAdsByType[ad.ad_type] = [];
      }
      userAdsByType[ad.ad_type].push({
        userId: ad.user_id,
        userName: ad.user_name,
        expiresAt: ad.expires_at,
        secondsLeft: ad.seconds_left,
        timeLeft: formatTimeLeft(ad.seconds_left)
      });
    });

    corpAds.forEach(ad => {
      if (!corpAdsByType[ad.ad_type]) {
        corpAdsByType[ad.ad_type] = [];
      }
      corpAdsByType[ad.ad_type].push({
        corpId: ad.corp_id,
        corpName: ad.corp_name,
        expiresAt: ad.expires_at,
        secondsLeft: ad.seconds_left,
        timeLeft: formatTimeLeft(ad.seconds_left)
      });
    });

    res.json({
      success: true,
      userAds: {
        total: userAds.length,
        byType: userAdsByType
      },
      corpAds: {
        total: corpAds.length,
        byType: corpAdsByType
      }
    });
  } catch (error) {
    console.error('[ADMIN] 활성 광고 조회 실패:', error);
    res.status(500).json({ error: '활성 광고 조회 실패', message: error.message });
  }
});

/**
 * GET /admin/active-cards - 현재 활성화된 유저/기업 카드 수
 */
router.get('/active-cards', async (req, res) => {
  try {
    // 활성 유저 카드 (삭제되지 않고, 프로필이 완성된 유저)
    const [[userCards]] = await db.query(
      `SELECT COUNT(*) as count
       FROM users u
       WHERE u.deleted_at IS NULL
       AND EXISTS (
         SELECT 1 FROM user_education ue WHERE ue.user_id = u.id
       )`
    );

    // 활성 기업 카드 (프로필이 완성된 기업)
    const [[corpCards]] = await db.query(
      `SELECT COUNT(*) as count
       FROM company c
       WHERE EXISTS (
         SELECT 1 FROM corp_information ci WHERE ci.corp_id = c.id
       )`
    );

    res.json({
      success: true,
      userCards: parseInt(userCards.count || 0),
      corpCards: parseInt(corpCards.count || 0),
      totalCards: parseInt(userCards.count || 0) + parseInt(corpCards.count || 0)
    });
  } catch (error) {
    console.error('[ADMIN] 활성 카드 조회 실패:', error);
    res.status(500).json({ error: '활성 카드 조회 실패', message: error.message });
  }
});

// 시간 포맷 헬퍼 함수
function formatTimeLeft(seconds) {
  if (seconds <= 0) return '만료됨';

  const days = Math.floor(seconds / (24 * 3600));
  const hours = Math.floor((seconds % (24 * 3600)) / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);

  if (days > 0) {
    return `${days}일 ${hours}시간`;
  } else if (hours > 0) {
    return `${hours}시간 ${minutes}분`;
  } else {
    return `${minutes}분`;
  }
}

// ========================================
// 3. 푸시 알림 전송 (개선됨)
// ========================================

/**
 * POST /admin/push - 전체 푸시 알림 전송 (새 fcm_tokens 테이블 사용)
 * Body: { title, body, type, userIds?, companyIds? }
 * type: 'all' | 'users' | 'companies' | 'selected_users' | 'selected_companies'
 * ✅ 광고성 정보 알림(marketing_terms)이 OFF인 유저에게는 푸시를 보내지 않음 (전체/유저만/기업만)
 * ✅ 선택된 유저/기업에게는 마케팅 동의 여부와 관계없이 푸시 전송 가능
 */
router.post('/push', async (req, res) => {
  const { title, body, type = 'all', userIds, companyIds } = req.body;

  if (!title || !body) {
    return res.status(400).json({ error: '제목과 내용을 입력하세요.' });
  }

  try {
    let tokens = [];
    let skippedCount = 0; // 광고성 알림 OFF로 스킵된 유저 수

    // ✅ 선택된 유저에게 푸시 전송 (마케팅 동의 여부 무관)
    if (type === 'selected_users') {
      if (!userIds || !Array.isArray(userIds) || userIds.length === 0) {
        return res.status(400).json({ error: '유저를 선택하세요.' });
      }

      const placeholders = userIds.map(() => '?').join(',');
      const [userTokens] = await db.query(
        `SELECT DISTINCT ft.token
         FROM fcm_tokens ft
         JOIN users u ON u.id = ft.target_id
         WHERE ft.target_type = 'user'
         AND ft.is_active = 1
         AND u.deleted_at IS NULL
         AND ft.target_id IN (${placeholders})`,
        userIds
      );
      tokens = userTokens.map(row => row.token);

      console.log(`[ADMIN] 선택된 유저 ${userIds.length}명에게 푸시 전송: 토큰 ${tokens.length}개`);

    // ✅ 선택된 기업에게 푸시 전송 (마케팅 동의 여부 무관)
    } else if (type === 'selected_companies') {
      if (!companyIds || !Array.isArray(companyIds) || companyIds.length === 0) {
        return res.status(400).json({ error: '기업을 선택하세요.' });
      }

      const placeholders = companyIds.map(() => '?').join(',');
      const [companyTokens] = await db.query(
        `SELECT DISTINCT ft.token
         FROM fcm_tokens ft
         WHERE ft.target_type = 'corp'
         AND ft.is_active = 1
         AND ft.target_id IN (${placeholders})`,
        companyIds
      );
      tokens = companyTokens.map(row => row.token);

      console.log(`[ADMIN] 선택된 기업 ${companyIds.length}개에 푸시 전송: 토큰 ${tokens.length}개`);

    // ✅ 광고성 정보 알림(marketing_terms)이 ON인 유저만 조회
    } else if (type === 'all') {
      // 유저: marketing_terms = 1인 경우만
      const [userTokens] = await db.query(
        `SELECT DISTINCT ft.token
         FROM fcm_tokens ft
         JOIN users u ON ft.target_type = 'user' AND u.id = ft.target_id
         WHERE ft.is_active = 1
         AND u.deleted_at IS NULL
         AND u.marketing_terms = 1`
      );

      // 기업: marketing_terms = 1인 경우만
      const [corpTokens] = await db.query(
        `SELECT DISTINCT ft.token
         FROM fcm_tokens ft
         JOIN company c ON ft.target_type = 'corp' AND c.id = ft.target_id
         WHERE ft.is_active = 1
         AND c.marketing_terms = 1`
      );

      tokens = [...userTokens.map(row => row.token), ...corpTokens.map(row => row.token)];

      // 스킵된 유저 수 계산
      const [[totalUsers]] = await db.query(
        `SELECT COUNT(DISTINCT ft.target_id) as count FROM fcm_tokens ft
         JOIN users u ON ft.target_type = 'user' AND u.id = ft.target_id
         WHERE ft.is_active = 1 AND u.deleted_at IS NULL`
      );
      const [[totalCorps]] = await db.query(
        `SELECT COUNT(DISTINCT ft.target_id) as count FROM fcm_tokens ft
         JOIN company c ON ft.target_type = 'corp' AND c.id = ft.target_id
         WHERE ft.is_active = 1`
      );
      skippedCount = (totalUsers.count + totalCorps.count) - (userTokens.length + corpTokens.length);

    } else if (type === 'users') {
      // ✅ 유저: marketing_terms = 1인 경우만
      const [userTokens] = await db.query(
        `SELECT DISTINCT ft.token
         FROM fcm_tokens ft
         JOIN users u ON u.id = ft.target_id
         WHERE ft.target_type = 'user'
         AND ft.is_active = 1
         AND u.deleted_at IS NULL
         AND u.marketing_terms = 1`
      );
      tokens = userTokens.map(row => row.token);

      // 스킵된 유저 수 계산
      const [[totalUsers]] = await db.query(
        `SELECT COUNT(DISTINCT ft.target_id) as count FROM fcm_tokens ft
         JOIN users u ON ft.target_type = 'user' AND u.id = ft.target_id
         WHERE ft.is_active = 1 AND u.deleted_at IS NULL`
      );
      skippedCount = totalUsers.count - userTokens.length;

    } else if (type === 'companies') {
      // ✅ 기업: marketing_terms = 1인 경우만
      const [companyTokens] = await db.query(
        `SELECT DISTINCT ft.token
         FROM fcm_tokens ft
         JOIN company c ON c.id = ft.target_id
         WHERE ft.target_type = 'corp'
         AND ft.is_active = 1
         AND c.marketing_terms = 1`
      );
      tokens = companyTokens.map(row => row.token);

      // 스킵된 기업 수 계산
      const [[totalCorps]] = await db.query(
        `SELECT COUNT(DISTINCT ft.target_id) as count FROM fcm_tokens ft
         JOIN company c ON ft.target_type = 'corp' AND c.id = ft.target_id
         WHERE ft.is_active = 1`
      );
      skippedCount = totalCorps.count - companyTokens.length;
    }

    // 선택된 유저/기업이 아닌 경우에만 토큰 체크
    if (tokens.length === 0 && type !== 'selected_users' && type !== 'selected_companies') {
      return res.status(404).json({
        error: '전송할 토큰이 없습니다.',
        skippedByMarketing: skippedCount,
        message: skippedCount > 0 ? `${skippedCount}명이 광고성 정보 알림을 OFF했습니다.` : null
      });
    }

    // 중복 제거
    tokens = [...new Set(tokens)];

    // FCM 전송 (✅ 자동 정리 활성화)
    let successCount = 0;
    let failCount = 0;
    let expiredTokens = [];

    // 토큰이 있을 때만 FCM 전송
    if (tokens.length > 0) {
      console.log(`[ADMIN] 푸시 전송 시작: ${tokens.length}개 토큰 (광고성 알림 OFF로 ${skippedCount}명 제외)`);

      try {
        const result = await sendMultipleFCMNotifications(
          tokens,
          title,
          body,
          {
            type: 'admin_broadcast',
            timestamp: new Date().toISOString()
          },
          true // ✅ 만료된 토큰 자동 비활성화 활성화
        );

        successCount = result.successCount;
        failCount = result.failCount;
        expiredTokens = result.expiredTokens;

        console.log(`[ADMIN] 푸시 전송 완료: 성공 ${successCount}개, 실패 ${failCount}개`);

        if (expiredTokens.length > 0) {
          console.log(`[ADMIN] 만료된 토큰 ${expiredTokens.length}개 자동 비활성화됨`);
        }
      } catch (err) {
        console.error(`[ADMIN] 푸시 전송 실패:`, err);
        failCount = tokens.length;
      }
    } else {
      console.log(`[ADMIN] FCM 토큰 없음 - 앱 내 알림만 저장`);
    }

    // ✅ 선택된 유저/기업에게 앱 내 알림도 저장 (토큰 유무와 관계없이)
    let inAppNotificationCount = 0;
    const nowKST = new Date().toISOString().slice(0, 19).replace('T', ' ');

    if (type === 'selected_users' && userIds && userIds.length > 0) {
      for (const userId of userIds) {
        try {
          await db.query(`
            INSERT INTO notifications
            (target_type, target_id, sender_type, sender_id, type_code, message, created_at)
            VALUES ('user', ?, 'admin', 0, 'admin_broadcast', ?, ?)
          `, [userId, `${title}\n${body}`, nowKST]);
          inAppNotificationCount++;
        } catch (err) {
          console.error(`[ADMIN] 앱 내 알림 저장 실패 (user ${userId}):`, err.message);
        }
      }
      console.log(`[ADMIN] 앱 내 알림 저장 완료: ${inAppNotificationCount}명`);
    }

    if (type === 'selected_companies' && companyIds && companyIds.length > 0) {
      for (const corpId of companyIds) {
        try {
          await db.query(`
            INSERT INTO notifications
            (target_type, target_id, sender_type, sender_id, type_code, message, created_at)
            VALUES ('corp', ?, 'admin', 0, 'admin_broadcast', ?, ?)
          `, [corpId, `${title}\n${body}`, nowKST]);
          inAppNotificationCount++;
        } catch (err) {
          console.error(`[ADMIN] 앱 내 알림 저장 실패 (corp ${corpId}):`, err.message);
        }
      }
      console.log(`[ADMIN] 앱 내 알림 저장 완료: ${inAppNotificationCount}개 기업`);
    }

    res.json({
      success: true,
      message: '푸시 알림 전송 완료',
      totalTokens: tokens.length,
      successCount,
      failCount,
      inAppNotificationCount, // ✅ 앱 내 알림 저장 수
      skippedByMarketing: skippedCount // ✅ 광고성 알림 OFF로 스킵된 유저 수
    });
  } catch (error) {
    console.error('[ADMIN] 푸시 전송 실패:', error);
    res.status(500).json({ error: '푸시 전송 실패', message: error.message });
  }
});

/**
 * GET /admin/push/search-users - 푸시 전송용 유저 검색
 * Query: search (username, userid, name으로 검색)
 */
router.get('/push/search-users', async (req, res) => {
  const { search } = req.query;

  if (!search || search.trim().length < 1) {
    return res.status(400).json({ error: '검색어를 입력하세요' });
  }

  try {
    const searchTerm = `%${search.trim()}%`;
    const [users] = await db.query(
      `SELECT id, name, username, phone, marketing_terms
       FROM users
       WHERE deleted_at IS NULL
       AND (name LIKE ? OR username LIKE ? OR id LIKE ?)
       ORDER BY id DESC
       LIMIT 50`,
      [searchTerm, searchTerm, searchTerm]
    );

    res.json({ users });
  } catch (error) {
    console.error('[ADMIN] 유저 검색 실패:', error);
    res.status(500).json({ error: '유저 검색 실패', message: error.message });
  }
});

/**
 * GET /admin/push/search-companies - 푸시 전송용 기업 검색
 * Query: search (username, corpid, company_name으로 검색)
 */
router.get('/push/search-companies', async (req, res) => {
  const { search } = req.query;

  if (!search || search.trim().length < 1) {
    return res.status(400).json({ error: '검색어를 입력하세요' });
  }

  try {
    const searchTerm = `%${search.trim()}%`;
    const searchId = parseInt(search.trim(), 10);
    const [companies] = await db.query(
      `SELECT id, business_name AS company_name, username, companyphonenumber AS phone, marketing_terms
       FROM company
       WHERE business_name LIKE ? OR username LIKE ? OR companyphonenumber LIKE ? OR id = ?
       ORDER BY id DESC
       LIMIT 50`,
      [searchTerm, searchTerm, searchTerm, isNaN(searchId) ? -1 : searchId]
    );

    res.json({ companies });
  } catch (error) {
    console.error('[ADMIN] 기업 검색 실패:', error);
    res.status(500).json({ error: '기업 검색 실패', message: error.message });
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

    await fs.access(filePath);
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
      `SELECT id, name, phone, created_at, profile_hidden
       FROM users
       WHERE deleted_at IS NULL
       ORDER BY created_at DESC
       LIMIT ? OFFSET ?`,
      [limit, offset]
    );

    res.json(users); // ✅ users 배열 직접 반환 (HTML에서 res.data로 접근)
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
      `SELECT id, business_name, created_at, profile_hidden
       FROM company
       ORDER BY created_at DESC
       LIMIT ? OFFSET ?`,
      [limit, offset]
    );

    res.json(companies); // ✅ companies 배열 직접 반환 (HTML에서 res.data로 접근)
  } catch (error) {
    console.error('[ADMIN] 기업 목록 조회 실패:', error);
    res.status(500).json({ error: '기업 목록 조회 실패', message: error.message });
  }
});

// ========================================
// 5-1. 유저/기업 테이블 관리 (새로 추가)
// ========================================

/**
 * GET /admin/user-tables - 유저 관련 테이블 목록
 */
router.get('/user-tables', (req, res) => {
  const userTables = [
    { value: 'users', label: '유저 (기본 정보)', description: '유저 기본 정보 및 프로필' },
    { value: 'user_career', label: '유저 경력', description: '유저의 경력 사항' },
    { value: 'user_education', label: '유저 학력', description: '유저의 학력 사항' },
    { value: 'user_files', label: '유저 파일', description: '유저가 업로드한 파일' },
    { value: 'user_keywords', label: '유저 키워드', description: '유저 관련 키워드' },
    { value: 'user_active_ads', label: '유저 활성 광고', description: '유저의 활성화된 광고' },
    { value: 'user_active_features', label: '유저 활성 기능', description: '유저의 활성화된 기능' },
    { value: 'user_coin_use_logs', label: '유저 씨앗 사용 로그', description: '유저의 씨앗 사용 내역' },
    { value: 'user_consumable_purchases', label: '유저 구매 내역', description: '유저의 소비재 구매 내역' },
    { value: 'favorites', label: '유저 찜하기', description: '유저가 찜한 기업' },
    { value: 'job_apply', label: '지원 내역', description: '유저의 채용 지원 내역' },
    { value: 'uploaded_images', label: '업로드 이미지', description: '유저가 업로드한 이미지' },
    { value: 'uploaded_shortforms', label: '숏폼 영상 (유저)', description: '유저가 업로드한 숏폼 영상' },
    { value: 'fcm_tokens', label: 'FCM 토큰 (유저)', description: '유저의 푸시 알림 토큰' }
  ];
  res.json({ tables: userTables });
});

/**
 * GET /admin/company-tables - 기업 관련 테이블 목록
 */
router.get('/company-tables', (req, res) => {
  const companyTables = [
    { value: 'company', label: '기업 (기본 정보)', description: '기업 기본 정보 및 프로필' },
    { value: 'corp_information', label: '기업 상세 정보', description: '기업의 상세 정보' },
    { value: 'corp_intro', label: '기업 소개', description: '기업 소개 정보' },
    { value: 'corp_target', label: '기업 타겟 조건', description: '기업의 채용 타겟 조건' },
    { value: 'corp_keywords', label: '기업 키워드', description: '기업 관련 키워드' },
    { value: 'corp_active_ads', label: '기업 활성 광고', description: '기업의 활성화된 광고' },
    { value: 'corp_active_features', label: '기업 활성 기능', description: '기업의 활성화된 기능' },
    { value: 'corp_coin_use_logs', label: '기업 씨앗 사용 로그', description: '기업의 씨앗 사용 내역' },
    { value: 'corp_consumable_purchases', label: '기업 구매 내역', description: '기업의 소비재 구매 내역' },
    { value: 'favorites_corp', label: '기업 찜하기', description: '기업이 찜한 유저' },
    { value: 'job_posts', label: '채용 공고', description: '기업의 채용 공고' },
    { value: 'uploaded_images_corp', label: '업로드 이미지 (기업)', description: '기업이 업로드한 이미지' },
    { value: 'uploaded_shortforms', label: '숏폼 영상', description: '기업의 숏폼 영상' }
  ];
  res.json({ tables: companyTables });
});

/**
 * GET /admin/table-data/:tableName - 특정 테이블의 데이터 조회
 */
router.get('/table-data/:tableName', async (req, res) => {
  try {
    const { tableName } = req.params;
    const limit = parseInt(req.query.limit) || 50;
    const offset = parseInt(req.query.offset) || 0;
    const search = req.query.search || '';
    const searchColumn = req.query.searchColumn || '';

    // 화이트리스트로 허용된 테이블만 조회 가능
    const allowedTables = [
      'users', 'user_career', 'user_education', 'user_files', 'user_keywords',
      'user_active_ads', 'user_active_features', 'user_coin_use_logs',
      'user_consumable_purchases', 'favorites', 'job_apply', 'uploaded_images',
      'company', 'corp_information', 'corp_intro', 'corp_target', 'corp_keywords',
      'corp_active_ads', 'corp_active_features', 'corp_coin_use_logs',
      'corp_consumable_purchases', 'favorites_corp', 'job_posts',
      'uploaded_images_corp', 'uploaded_shortforms', 'fcm_tokens',
      'chat_rooms', 'notifications', 'alarm_settings'
    ];

    if (!allowedTables.includes(tableName)) {
      return res.status(403).json({ error: '허용되지 않은 테이블입니다.' });
    }

    // 테이블 컬럼 정보 조회
    const [columns] = await db.query(
      `SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE, COLUMN_KEY, EXTRA
       FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ?
       ORDER BY ORDINAL_POSITION`,
      [tableName]
    );

    // 검색 조건 구성
    let whereClause = '';
    let queryParams = [tableName];

    if (search && searchColumn) {
      // 특정 컬럼에서 검색
      const validColumn = columns.find(c => c.COLUMN_NAME === searchColumn);
      if (validColumn) {
        whereClause = ` WHERE ?? LIKE ?`;
        queryParams.push(searchColumn, `%${search}%`);
      }
    } else if (search) {
      // 모든 텍스트 컬럼에서 검색
      const textColumns = columns.filter(c =>
        ['varchar', 'text', 'char', 'longtext', 'mediumtext'].includes(c.DATA_TYPE)
      );
      if (textColumns.length > 0) {
        const conditions = textColumns.map(c => `?? LIKE ?`).join(' OR ');
        whereClause = ` WHERE (${conditions})`;
        textColumns.forEach(c => {
          queryParams.push(c.COLUMN_NAME, `%${search}%`);
        });
      }
    }

    // 테이블 데이터 조회
    const [rows] = await db.query(
      `SELECT * FROM ??${whereClause} LIMIT ? OFFSET ?`,
      [...queryParams, limit, offset]
    );

    // 총 레코드 수 조회
    const countParams = search ? queryParams : [tableName];
    const [[{ total }]] = await db.query(
      `SELECT COUNT(*) as total FROM ??${whereClause}`,
      countParams
    );

    res.json({
      tableName,
      columns: columns.map(col => ({
        name: col.COLUMN_NAME,
        type: col.DATA_TYPE,
        nullable: col.IS_NULLABLE === 'YES',
        key: col.COLUMN_KEY,
        extra: col.EXTRA
      })),
      rows,
      total,
      limit,
      offset,
      search,
      searchColumn
    });
  } catch (error) {
    console.error('[ADMIN] 테이블 데이터 조회 실패:', error);
    res.status(500).json({ error: '테이블 데이터 조회 실패', message: error.message });
  }
});

// ========================================
// 6. 로그 조회 (개선됨)
// ========================================

/**
 * GET /admin/logs - 최근 에러 로그 조회
 */
router.get('/logs', async (req, res) => {
  try {
    const logType = req.query.type || 'error';
    const lines = parseInt(req.query.lines) || 100;

    // ✅ 운영체제별로 로그 경로 자동 감지
    const homeDir = os.homedir();
    const pm2LogDir = path.join(homeDir, '.pm2', 'logs');

    // 프로세스 이름 감지 (trustjob-backend 또는 trustjob-server)
    const processNames = ['trustjob-server', 'trustjob-backend'];
    let logPath = null;

    for (const procName of processNames) {
      const testPath = logType === 'error'
        ? path.join(pm2LogDir, `${procName}-error.log`)
        : path.join(pm2LogDir, `${procName}-out.log`);

      try {
        await fs.access(testPath);
        logPath = testPath;
        break;
      } catch (err) {
        continue;
      }
    }

    if (!logPath) {
      return res.status(404).json({
        error: '로그 파일을 찾을 수 없습니다.',
        searchedPaths: processNames.map(n =>
          path.join(pm2LogDir, `${n}-${logType}.log`)
        )
      });
    }

    const { exec } = require('child_process');
    exec(`tail -n ${lines} "${logPath}"`, (error, stdout, stderr) => {
      if (error) {
        return res.status(500).json({ error: '로그 조회 실패', message: error.message });
      }

      res.json({
        logType,
        logPath,
        lines: stdout.split('\n').filter(line => line.trim())
      });
    });
  } catch (error) {
    console.error('[ADMIN] 로그 조회 실패:', error);
    res.status(500).json({ error: '로그 조회 실패', message: error.message });
  }
});

// ========================================
// 7. FCM 브로드캐스트 내역 (추가)
// ========================================

/**
 * GET /admin/broadcast-logs - 브로드캐스트 발송 내역
 */
router.get('/broadcast-logs', async (req, res) => {
  try {
    const limit = parseInt(req.query.limit) || 20;

    const [logs] = await db.query(`
      SELECT
        id, admin_id, target_type, title, body,
        total_tokens, success_count, fail_count,
        ROUND((success_count / total_tokens * 100), 1) as success_rate,
        created_at
      FROM broadcast_logs
      ORDER BY created_at DESC
      LIMIT ?
    `, [limit]);

    res.json({
      success: true,
      logs
    });
  } catch (error) {
    // 테이블이 없을 수 있음
    console.log('[ADMIN] 브로드캐스트 로그 테이블 없음 (정상)');
    res.json({ success: true, logs: [] });
  }
});

// ========================================
// 파일 다운로드
// ========================================

/**
 * GET /admin/download-file/:tableName/:id - 파일 URL 조회 및 다운로드 (Presigned URL)
 */
router.get('/download-file/:tableName/:id', async (req, res) => {
  try {
    const { tableName, id } = req.params;

    // 허용된 파일 테이블만
    const allowedFileTables = {
      'uploaded_shortforms': { column: 'compressed_s3_url', idColumn: 'id', bucket: 'trustjob-user-image' },
      'uploaded_images': { column: 'compressed_s3_url', idColumn: 'id', bucket: 'trustjob-user-image' },
      'uploaded_images_corp': { column: 'compressed_s3_url', idColumn: 'id', bucket: 'trustjob-company-image' },
      'uploaded_images_question': { column: 'compressed_s3_url', idColumn: 'id', bucket: 'trustjob-user-image' },
      'user_files': { column: 'original_s3_url', idColumn: 'id', bucket: 'trustjob-user-file' }
    };

    if (!allowedFileTables[tableName]) {
      return res.status(403).json({ error: '허용되지 않은 테이블입니다.' });
    }

    const { column, idColumn, bucket } = allowedFileTables[tableName];

    // 파일 URL 조회
    const [[file]] = await db.query(
      `SELECT ${column} as file_url FROM ${tableName} WHERE ${idColumn} = ? LIMIT 1`,
      [id]
    );

    if (!file || !file.file_url) {
      return res.status(404).json({ error: '파일을 찾을 수 없습니다.' });
    }

    // S3 URL에서 Key 추출
    if (file.file_url.startsWith('http://') || file.file_url.startsWith('https://')) {
      try {
        const url = new URL(file.file_url);
        const key = decodeURIComponent(url.pathname.substring(1)); // 맨 앞의 '/' 제거

        // Presigned URL 생성 (1시간 유효)
        const presignedUrl = s3.getSignedUrl('getObject', {
          Bucket: bucket,
          Key: key,
          Expires: 3600 // 1시간
        });

        return res.redirect(presignedUrl);
      } catch (error) {
        console.error('[ADMIN] Presigned URL 생성 실패:', error);
        return res.status(500).json({ error: 'Presigned URL 생성 실패', message: error.message });
      }
    } else {
      // 상대 경로인 경우 URL 반환
      return res.json({ success: true, fileUrl: file.file_url });
    }
  } catch (error) {
    console.error('[ADMIN] 파일 다운로드 실패:', error);
    res.status(500).json({ error: '파일 다운로드 실패', message: error.message });
  }
});

// ========================================
// 문의하기 게시판
// ========================================

/**
 * GET /admin/questions - 문의 목록 조회 (이미지 포함)
 */
router.get('/questions', async (req, res) => {
  try {
    const limit = parseInt(req.query.limit) || 50;
    const offset = parseInt(req.query.offset) || 0;

    // 문의 목록 조회 (이메일, 문의유형도 함께 가져오기)
    const [questions] = await db.query(`
      SELECT
        q.id,
        q.user_id,
        q.corp_id,
        q.message,
        q.email,
        q.inquiry_type,
        q.status,
        q.created_at,
        u.name as user_name,
        c.business_name as corp_name
      FROM questions q
      LEFT JOIN users u ON q.user_id = u.id
      LEFT JOIN company c ON q.corp_id = c.id
      ORDER BY q.created_at DESC
      LIMIT ? OFFSET ?
    `, [limit, offset]);

    // 각 문의에 대한 이미지 조회
    for (const question of questions) {
      const [images] = await db.query(`
        SELECT id, compressed_s3_url, upload_date
        FROM uploaded_images_question
        WHERE question_id = ?
        ORDER BY upload_date ASC
      `, [question.id]);

      // 각 이미지에 presigned URL 생성
      for (const img of images) {
        if (img.compressed_s3_url && (img.compressed_s3_url.startsWith('http://') || img.compressed_s3_url.startsWith('https://'))) {
          try {
            const url = new URL(img.compressed_s3_url);
            const key = decodeURIComponent(url.pathname.substring(1));

            // presigned URL 생성 (1시간 유효)
            img.presigned_url = s3.getSignedUrl('getObject', {
              Bucket: 'trustjob-user-image',
              Key: key,
              Expires: 3600
            });
          } catch (error) {
            console.error('[ADMIN] Presigned URL 생성 실패:', error);
            img.presigned_url = img.compressed_s3_url;
          }
        } else {
          img.presigned_url = img.compressed_s3_url;
        }
      }

      question.images = images;
    }

    // 전체 개수 조회
    const [[{ total }]] = await db.query('SELECT COUNT(*) as total FROM questions');

    res.json({
      success: true,
      questions,
      total,
      limit,
      offset
    });
  } catch (error) {
    console.error('[ADMIN] 문의 목록 조회 실패:', error);
    res.status(500).json({ error: '문의 목록 조회 실패', message: error.message });
  }
});

/**
 * DELETE /admin/questions/:id - 문의 삭제
 */
router.delete('/questions/:id', async (req, res) => {
  try {
    const { id } = req.params;

    // 먼저 관련 이미지 삭제
    await db.query('DELETE FROM uploaded_images_question WHERE question_id = ?', [id]);

    // 문의 삭제
    await db.query('DELETE FROM questions WHERE id = ?', [id]);

    res.json({ success: true, message: '문의가 삭제되었습니다.' });
  } catch (error) {
    console.error('[ADMIN] 문의 삭제 실패:', error);
    res.status(500).json({ error: '문의 삭제 실패', message: error.message });
  }
});

/**
 * PUT /admin/questions/:id/status - 문의 상태 업데이트
 */
router.put('/questions/:id/status', async (req, res) => {
  try {
    const { id } = req.params;
    const { status } = req.body;

    // status 값 검증
    const validStatuses = ['pending', 'completed'];
    if (!validStatuses.includes(status)) {
      return res.status(400).json({ error: '유효하지 않은 상태값입니다.' });
    }

    // 문의 상태 업데이트
    await db.query('UPDATE questions SET status = ? WHERE id = ?', [status, id]);

    res.json({ success: true, status, message: '상태가 업데이트되었습니다.' });
  } catch (error) {
    console.error('[ADMIN] 문의 상태 업데이트 실패:', error);
    res.status(500).json({ error: '문의 상태 업데이트 실패', message: error.message });
  }
});

// ========================================
// 9. Big Ads 컴포넌트별 광고 관리 (post_ads 테이블 기반)
// ========================================

/**
 * GET /admin/big-ads - 컴포넌트별 광고 목록 조회
 * ?target=big_ads|big_ads2|big_ads3 (필수)
 */
router.get('/big-ads', async (req, res) => {
  try {
    const target = req.query.target;

    if (!['big_ads', 'big_ads2', 'big_ads3'].includes(target)) {
      return res.status(400).json({ error: 'target 파라미터가 필요합니다 (big_ads, big_ads2, big_ads3)' });
    }

    const [ads] = await db.query(
      `SELECT
        id, ads_type, target_component, image_url, title, summary,
        title_color, title_font_size, summary_color, summary_font_size,
        font_bg_color, font_bg_opacity, shadow,
        start_at, end_at, act_type, action, created_at, updated_at
      FROM post_ads
      WHERE ads_type = 'big' AND (target_component = ? OR target_component = 'all')
      ORDER BY created_at DESC
      LIMIT 50`,
      [target]
    );

    res.json({ success: true, ads, count: ads.length });
  } catch (error) {
    console.error('[ADMIN] big-ads 목록 조회 실패:', error);
    res.status(500).json({ error: '광고 목록 조회 실패', message: error.message });
  }
});

/**
 * POST /admin/big-ads/create - 새 광고 생성 (이미지 업로드 + DB 저장)
 */
const uploadBigAd = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 10 * 1024 * 1024 }, // 10MB
  fileFilter: (req, file, cb) => {
    const allowedTypes = /jpeg|jpg|png|gif|webp/;
    const extname = allowedTypes.test(path.extname(file.originalname).toLowerCase());
    const mimetype = allowedTypes.test(file.mimetype);
    if (extname && mimetype) {
      cb(null, true);
    } else {
      cb(new Error('이미지 파일만 업로드 가능합니다.'));
    }
  }
});

router.post('/big-ads/create', (req, res, next) => {
  uploadBigAd.single('image')(req, res, (err) => {
    if (err) {
      console.error('[ADMIN] Multer 에러:', err.message);
      if (err.code === 'LIMIT_FILE_SIZE') {
        return res.status(400).json({ error: '파일 크기가 너무 큽니다 (최대 10MB)' });
      }
      return res.status(400).json({ error: err.message || '파일 업로드 실패' });
    }
    next();
  });
}, async (req, res) => {
  try {
    console.log('[ADMIN] big-ads/create 요청 받음');
    console.log('[ADMIN] req.file:', req.file ? `${req.file.originalname} (${req.file.size} bytes)` : 'null');
    console.log('[ADMIN] req.body:', req.body);

    if (!req.file) {
      return res.status(400).json({ error: '이미지 파일을 선택하세요.' });
    }

    const {
      target_component,
      title,
      summary,
      title_color = '#FFFFFF',
      title_font_size = 18,
      summary_color = '#FFFFFF',
      summary_font_size = 14,
      font_bg_color = '#000000',
      font_bg_opacity = 0.2,
      shadow = 1,
      start_at,
      end_at,
      act_type,
      action
    } = req.body;

    // 필수 파라미터 검증
    if (!target_component || !['big_ads', 'big_ads2', 'big_ads3', 'all'].includes(target_component)) {
      return res.status(400).json({ error: 'target_component가 필요합니다 (big_ads, big_ads2, big_ads3, all)' });
    }
    // title은 선택사항 (빈 문자열 허용)
    if (!start_at || !end_at) {
      return res.status(400).json({ error: 'start_at, end_at이 필요합니다' });
    }

    // 한국 시간(KST)을 UTC로 변환
    // 입력된 시간은 datetime-local에서 오므로 브라우저의 로컬 시간(한국)입니다.
    // 예: "2025-11-04T14:00" (한국 시간 14시) -> UTC로 변환하여 DB에 저장
    const kstToUtc = (kstDatetimeString) => {
      // 입력: "2025-11-04T14:00" 형식
      // KST(UTC+9) 시간으로 해석하고 UTC로 변환
      const date = new Date(kstDatetimeString + '+09:00');
      // MySQL DATETIME 형식으로 반환: "YYYY-MM-DD HH:MM:SS"
      return date.toISOString().slice(0, 19).replace('T', ' ');
    };

    const start_at_utc = kstToUtc(start_at);
    const end_at_utc = kstToUtc(end_at);

    console.log('[ADMIN] 시간 변환: KST -> UTC');
    console.log('[ADMIN] start_at (입력):', start_at, '-> (UTC):', start_at_utc);
    console.log('[ADMIN] end_at (입력):', end_at, '-> (UTC):', end_at_utc);

    // 이미지를 740x340으로 리사이징 (2x retina for 370x170 display)
    // 종횡비 2.176:1 - Flutter 표시 크기와 정확히 일치
    console.log('[ADMIN] 이미지 리사이징 시작 (740x340, 2x retina)');
    const resizedBuffer = await sharp(req.file.buffer)
      .resize(740, 340, {
        fit: 'cover',
        position: 'center'
      })
      .jpeg({ quality: 85 })
      .toBuffer();

    console.log('[ADMIN] 리사이징 완료:', resizedBuffer.length, 'bytes');

    // S3에 리사이징된 이미지 업로드
    const fileName = `big_ads/${target_component}/${Date.now()}_${Math.random().toString(36).substring(7)}.jpg`;

    console.log('[ADMIN] S3 업로드 시작:', fileName);

    const s3Params = {
      Bucket: process.env.AWS_S3_BUCKET_NAME,
      Key: fileName,
      Body: resizedBuffer,
      ContentType: 'image/jpeg'
      // ACL 제거: 버킷이 ACL을 지원하지 않음 (Bucket Policy 사용)
    };

    const uploadResult = await s3.upload(s3Params).promise();
    const imageUrl = uploadResult.Location;

    console.log('[ADMIN] S3 업로드 완료:', imageUrl);

    // DB에 광고 정보 저장 (UTC 시간 사용)
    const [result] = await db.query(
      `INSERT INTO post_ads (
        ads_type, target_component, image_url, title, summary,
        title_color, title_font_size, summary_color, summary_font_size,
        font_bg_color, font_bg_opacity, shadow,
        start_at, end_at, act_type, action
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        'big', target_component, imageUrl, title || '', summary || null,
        title_color, title_font_size, summary_color, summary_font_size,
        font_bg_color, font_bg_opacity, shadow,
        start_at_utc, end_at_utc, act_type || null, action || null
      ]
    );

    console.log('[ADMIN] big-ads 생성 완료:', result.insertId);

    res.json({
      success: true,
      message: '광고 생성 완료',
      ad: {
        id: result.insertId,
        target_component,
        image_url: imageUrl,
        title
      }
    });
  } catch (error) {
    console.error('[ADMIN] big-ads 생성 실패:', error);
    res.status(500).json({ error: '광고 생성 실패', message: error.message });
  }
});

/**
 * DELETE /admin/big-ads/:id - 광고 삭제
 */
router.delete('/big-ads/:id', async (req, res) => {
  try {
    const { id } = req.params;

    // 광고 정보 조회 (S3 이미지 삭제용)
    const [[ad]] = await db.query('SELECT image_url FROM post_ads WHERE id = ?', [id]);

    if (!ad) {
      return res.status(404).json({ error: '광고를 찾을 수 없습니다' });
    }

    // S3에서 이미지 삭제 시도 (선택적)
    try {
      const imageUrl = ad.image_url;
      if (imageUrl && imageUrl.includes('amazonaws.com')) {
        const urlParts = new URL(imageUrl);
        const key = urlParts.pathname.substring(1); // 맨 앞의 '/' 제거
        await s3.deleteObject({
          Bucket: process.env.AWS_S3_BUCKET_NAME,
          Key: key
        }).promise();
        console.log('[ADMIN] S3 이미지 삭제:', key);
      }
    } catch (s3Error) {
      console.warn('[ADMIN] S3 이미지 삭제 실패 (무시):', s3Error.message);
    }

    // DB에서 광고 삭제
    await db.query('DELETE FROM post_ads WHERE id = ?', [id]);

    console.log('[ADMIN] big-ads 삭제 완료:', id);

    res.json({ success: true, message: '광고 삭제 완료', id });
  } catch (error) {
    console.error('[ADMIN] big-ads 삭제 실패:', error);
    res.status(500).json({ error: '광고 삭제 실패', message: error.message });
  }
});

// ========================================
// 패널 광고 (post-ads) API
// ========================================

// Multer 설정 (패널 광고용 - 10MB)
const panelUpload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 10 * 1024 * 1024 }, // 10MB
  fileFilter: (req, file, cb) => {
    if (file.mimetype.startsWith('image/')) {
      cb(null, true);
    } else {
      cb(new Error('이미지 파일만 업로드 가능합니다.'));
    }
  }
});

// Multer 설정 (오버레이 광고용 - 20MB)
const overlayUpload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 20 * 1024 * 1024 }, // 20MB
  fileFilter: (req, file, cb) => {
    if (file.mimetype.startsWith('image/')) {
      cb(null, true);
    } else {
      cb(new Error('이미지 파일만 업로드 가능합니다.'));
    }
  }
});

// 동적 multer 선택 미들웨어
const dynamicUpload = (req, res, next) => {
  // multipart 파싱 전이므로 ads_type을 알 수 없음
  // 20MB로 통일하여 overlay와 panel 모두 처리
  overlayUpload.single('image')(req, res, next);
};

// POST /admin/post-ads - 패널/오버레이 광고 등록
router.post('/post-ads', dynamicUpload, async (req, res) => {
  try {
    if (!req.file) {
      return res.status(400).json({ error: '이미지 파일을 선택하세요.' });
    }

    const {
      ads_type, display_order, title, summary, title_color, title_font_size,
      summary_color, summary_font_size, font_bg_color, font_bg_opacity,
      shadow, act_type, action, start_at, end_at
    } = req.body;

    console.log('[ADMIN] 패널 광고 등록 시작:', { title, ads_type });

    // 한국 시간(KST)을 UTC로 변환
    // 입력된 시간은 datetime-local에서 오므로 브라우저의 로컬 시간(한국)입니다.
    // 예: "2025-11-04T14:00" (한국 시간 14시) -> UTC로 변환하여 DB에 저장
    const kstToUtc = (kstDatetimeString) => {
      // 입력: "2025-11-04T14:00" 형식
      // KST(UTC+9) 시간으로 해석하고 UTC로 변환
      const date = new Date(kstDatetimeString + '+09:00');
      // MySQL DATETIME 형식으로 반환: "YYYY-MM-DD HH:MM:SS"
      return date.toISOString().slice(0, 19).replace('T', ' ');
    };

    const start_at_utc = kstToUtc(start_at);
    const end_at_utc = kstToUtc(end_at);

    console.log('[ADMIN] 시간 변환: KST -> UTC');
    console.log('[ADMIN] start_at (입력):', start_at, '-> (UTC):', start_at_utc);
    console.log('[ADMIN] end_at (입력):', end_at, '-> (UTC):', end_at_utc);

    // S3에 이미지 업로드
    const timestamp = Date.now();
    const ext = path.extname(req.file.originalname);
    const filename = `panel-ads-${timestamp}${ext}`;
    const s3Key = `ads/panel/${filename}`;

    const uploadParams = {
      Bucket: process.env.AWS_S3_BUCKET_NAME,  // trustjob-company-image 사용
      Key: s3Key,
      Body: req.file.buffer,
      ContentType: req.file.mimetype
      // ACL 제거: 버킷이 ACL을 지원하지 않음 (Bucket Policy 사용)
    };

    const s3Result = await s3.upload(uploadParams).promise();
    const imageUrl = s3Result.Location;

    console.log('[ADMIN] S3 업로드 완료:', imageUrl);

    // DB에 저장
    const sql = `
      INSERT INTO post_ads (
        ads_type, target_component, display_order, image_url, title, summary,
        title_color, title_font_size, summary_color, summary_font_size,
        font_bg_color, font_bg_opacity, shadow,
        act_type, action, start_at, end_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `;

    const [result] = await db.query(sql, [
      ads_type, 'all', display_order ? parseInt(display_order) : 99,
      imageUrl, title, summary || null,
      title_color, parseFloat(title_font_size),
      summary_color, parseFloat(summary_font_size),
      font_bg_color, parseFloat(font_bg_opacity),
      shadow === '1' ? 1 : 0,
      act_type || null, action || null,
      start_at_utc, end_at_utc  // UTC 변환된 시간 사용
    ]);

    console.log('[ADMIN] 패널 광고 등록 완료:', result.insertId);

    res.json({
      success: true,
      message: '패널 광고가 등록되었습니다.',
      id: result.insertId,
      imageUrl
    });
  } catch (error) {
    console.error('[ADMIN] 패널 광고 등록 실패:', error);
    res.status(500).json({ error: '패널 광고 등록 실패', message: error.message });
  }
});

// GET /admin/post-ads - 패널 광고 목록 조회 (관리자용)
router.get('/post-ads', async (req, res) => {
  try {
    const type = (req.query.type || 'panel').trim();
    const activeFilter = req.query.active; // '0' = 모두, '1' = 활성만

    let sql = `
      SELECT
        id, ads_type, target_component, display_order, image_url, title, summary,
        title_color, title_font_size, summary_color, summary_font_size,
        font_bg_color, font_bg_opacity, shadow,
        act_type, action, start_at, end_at
      FROM post_ads
      WHERE ads_type = ?
    `;
    const params = [type];

    if (activeFilter === '1') {
      sql += ` AND NOW() BETWEEN start_at AND end_at`;
    }

    sql += ` ORDER BY display_order ASC, start_at DESC`;

    const [rows] = await db.query(sql, params);

    res.json({
      items: rows,
      count: rows.length
    });
  } catch (error) {
    console.error('[ADMIN] 패널 광고 목록 조회 실패:', error);
    res.status(500).json({ error: '목록 조회 실패', message: error.message });
  }
});

// PATCH /admin/post-ads/:id/active - 광고 활성화 상태 토글
router.patch('/post-ads/:id/active', async (req, res) => {
  try {
    const { id } = req.params;
    const { start_at, end_at } = req.body;

    if (!start_at || !end_at) {
      return res.status(400).json({ error: '시작/종료 시간이 필요합니다.' });
    }

    await db.query(
      'UPDATE post_ads SET start_at = ?, end_at = ? WHERE id = ?',
      [start_at, end_at, id]
    );

    res.json({ success: true, message: '활성 상태 변경 완료' });
  } catch (error) {
    console.error('[ADMIN] 활성 상태 변경 실패:', error);
    res.status(500).json({ error: '상태 변경 실패', message: error.message });
  }
});

// DELETE /admin/post-ads/:id - 패널 광고 삭제
router.delete('/post-ads/:id', async (req, res) => {
  try {
    const { id } = req.params;
    console.log('[ADMIN] 패널 광고 삭제 시작:', id);

    // 이미지 URL 조회
    const [rows] = await db.query('SELECT image_url FROM post_ads WHERE id = ?', [id]);
    if (rows.length === 0) {
      return res.status(404).json({ error: '광고를 찾을 수 없습니다.' });
    }

    const imageUrl = rows[0].image_url;

    // S3 이미지 삭제 (선택사항)
    if (imageUrl && imageUrl.includes('amazonaws.com')) {
      try {
        const urlParts = imageUrl.split('.com/');
        if (urlParts.length > 1) {
          const s3Key = urlParts[1];
          await s3.deleteObject({
            Bucket: process.env.S3_BUCKET_NAME,
            Key: s3Key
          }).promise();
          console.log('[ADMIN] S3 이미지 삭제 완료:', s3Key);
        }
      } catch (s3Error) {
        console.warn('[ADMIN] S3 이미지 삭제 실패 (무시):', s3Error);
      }
    }

    // DB에서 삭제
    await db.query('DELETE FROM post_ads WHERE id = ?', [id]);

    console.log('[ADMIN] 패널 광고 삭제 완료:', id);

    res.json({ success: true, message: '패널 광고 삭제 완료', id });
  } catch (error) {
    console.error('[ADMIN] 패널 광고 삭제 실패:', error);
    res.status(500).json({ error: '패널 광고 삭제 실패', message: error.message });
  }
});

// ==================== 직잡 관리 API ====================

// 직잡 지원 현황 조회
router.get('/jobposts/applications', async (req, res) => {
  try {
    const { status, transaction } = req.query;
    let query = `
      SELECT
        ja.*,
        jp.title as post_title,
        CASE
          WHEN ja.user_type = 'user' THEN u.name
          WHEN ja.user_type = 'corp' THEN c.business_name
        END as applicant_name,
        ja.user_type as applicant_type
      FROM job_apply ja
      LEFT JOIN job_post jp ON ja.post_id = jp.id
      LEFT JOIN users u ON ja.user_type = 'user' AND ja.user_id = u.id
      LEFT JOIN company c ON ja.user_type = 'corp' AND ja.user_id = c.id
      WHERE 1=1
    `;
    const params = [];

    if (status) {
      query += ' AND ja.status = ?';
      params.push(status);
    }
    if (transaction) {
      query += ' AND ja.transaction_status = ?';
      params.push(transaction);
    }

    query += ' ORDER BY ja.created_at DESC LIMIT 200';

    const [applications] = await db.query(query, params);
    res.json(applications);
  } catch (error) {
    console.error('[ADMIN] 직잡 지원 현황 조회 실패:', error);
    res.status(500).json({ error: '지원 현황 조회 실패', message: error.message });
  }
});

// 직잡 신고된 게시물 조회
router.get('/jobposts/reported', async (req, res) => {
  try {
    const query = `
      SELECT
        jp.id as post_id,
        jp.title as post_title,
        jp.author_type,
        COUNT(DISTINCT r.report_id) as report_count,
        GROUP_CONCAT(DISTINCT r.reason SEPARATOR ', ') as reasons,
        MAX(r.created_at) as latest_report_date
      FROM job_post jp
      INNER JOIN reports r ON (
        (jp.author_type = 'user' AND r.reported_type = 'user' AND r.user_id = jp.author_user_id)
        OR (jp.author_type = 'corp' AND r.reported_type = 'corp' AND r.corp_id = jp.author_corp_id)
      )
      GROUP BY jp.id, jp.title, jp.author_type
      HAVING report_count > 0
      ORDER BY report_count DESC, latest_report_date DESC
      LIMIT 100
    `;

    const [reported] = await db.query(query);
    res.json(reported);
  } catch (error) {
    console.error('[ADMIN] 직잡 신고된 게시물 조회 실패:', error);
    res.status(500).json({ error: '신고된 게시물 조회 실패', message: error.message });
  }
});

// ========================================
// 추가 라우트: 누락된 엔드포인트
// ========================================

/**
 * GET /admin/notices - 공지사항 목록
 */
router.get('/notices', async (req, res) => {
  try {
    // notices 테이블이 없으면 빈 배열 반환
    const [tables] = await db.query(`SHOW TABLES LIKE 'notices'`);
    if (tables.length === 0) {
      return res.json([]);
    }

    const [notices] = await db.query(
      `SELECT * FROM notices ORDER BY created_at DESC LIMIT 50`
    );
    res.json(notices);
  } catch (error) {
    console.error('[ADMIN] 공지사항 조회 실패:', error);
    res.json([]); // 에러 시 빈 배열 반환
  }
});

/**
 * GET /admin/community - 커뮤니티 게시글 목록
 */
router.get('/community', async (req, res) => {
  try {
    const [posts] = await db.query(
      `SELECT * FROM community_posts ORDER BY created_at DESC LIMIT 100`
    );
    res.json(posts);
  } catch (error) {
    console.error('[ADMIN] 커뮤니티 조회 실패:', error);
    res.status(500).json({ error: '커뮤니티 조회 실패', message: error.message });
  }
});

/**
 * GET /admin/panel-ads - 패널 광고 목록
 */
router.get('/panel-ads', async (req, res) => {
  try {
    // panel_ads 테이블이 없으면 빈 배열 반환
    const [tables] = await db.query(`SHOW TABLES LIKE 'panel_ads'`);
    if (tables.length === 0) {
      return res.json([]);
    }

    const [ads] = await db.query(
      `SELECT * FROM panel_ads ORDER BY created_at DESC`
    );
    res.json(ads);
  } catch (error) {
    console.error('[ADMIN] 패널 광고 조회 실패:', error);
    res.json([]); // 에러 시 빈 배열 반환
  }
});

/**
 * GET /admin/overlay-ads - 오버레이 광고 목록
 */
router.get('/overlay-ads', async (req, res) => {
  try {
    const [ads] = await db.query(
      `SELECT * FROM post_ads WHERE act_type = 'overlay' ORDER BY created_at DESC`
    );
    res.json(ads);
  } catch (error) {
    console.error('[ADMIN] 오버레이 광고 조회 실패:', error);
    res.status(500).json({ error: '오버레이 광고 조회 실패', message: error.message });
  }
});

/**
 * GET /admin/reports - 신고 목록
 */
router.get('/reports', async (req, res) => {
  try {
    const [reports] = await db.query(
      `SELECT r.*,
              u.name as reporter_user_name,
              ru.name as reported_user_name,
              rc.business_name as reported_corp_name
       FROM reports r
       LEFT JOIN users u ON r.reporter_type = 'user' AND r.user_id = u.id
       LEFT JOIN users ru ON r.reported_type = 'user' AND r.user_id = ru.id
       LEFT JOIN company rc ON r.reported_type = 'corp' AND r.corp_id = rc.id
       ORDER BY r.created_at DESC
       LIMIT 100`
    );
    res.json({ reports });
  } catch (error) {
    console.error('[ADMIN] 신고 조회 실패:', error);
    res.json({ reports: [] }); // 에러 시 빈 배열 반환
  }
});

module.exports = router;
