// server.js
const express = require('express');
const admin = require('firebase-admin');
const cors = require('cors');

const app = express();
const PORT = process.env.PORT || 8080;

// CORS 및 JSON 미들웨어
app.use(cors());
app.use(express.json());

// Firebase Admin SDK 초기화 (Cloud Run에서는 ADC 자동 제공)
admin.initializeApp({
  projectId: 'saet-58e24'
});

console.log('Firebase Admin SDK 초기화 완료');

// 보안 미들웨어 (선택사항)
const authenticateRequest = (req, res, next) => {
  const sharedSecret = req.headers['x-shared-secret'];
  
  // 환경변수로 설정된 시크릿과 비교
  if (process.env.SHARED_SECRET && sharedSecret !== process.env.SHARED_SECRET) {
    return res.status(401).json({ 
      success: false, 
      error: 'Unauthorized' 
    });
  }
  
  next();
};

// 헬스체크 엔드포인트
app.get('/health', (req, res) => {
  res.json({ status: 'healthy', timestamp: new Date().toISOString() });
});

// 단일 FCM 메시지 전송
app.post('/send-notification', authenticateRequest, async (req, res) => {
  try {
    const { token, title, body, data } = req.body;

    console.log(`[FCM 요청] 제목: ${title}, 토큰: ${token?.substring(0, 20)}...`);

    // 입력값 검증
    if (!token || !title || !body) {
      return res.status(400).json({
        success: false,
        error: 'token, title, body는 필수 파라미터입니다.'
      });
    }

    // FCM 메시지 구성
    const message = {
      notification: {
        title,
        body
      },
      data: data || {},
      token
    };

    // FCM 전송
    const response = await admin.messaging().send(message);
    
    console.log(`[FCM 성공] Message ID: ${response}`);

    res.json({
      success: true,
      messageId: response
    });

  } catch (error) {
    console.error('[FCM 전송 실패]', error);
    
    res.status(500).json({
      success: false,
      error: error.message,
      code: error.code
    });
  }
});

// 멀티캐스트 FCM 메시지 전송
app.post('/send-multicast', authenticateRequest, async (req, res) => {
  try {
    const { tokens, title, body, data } = req.body;

    console.log(`[FCM 멀티캐스트] 제목: ${title}, 토큰 수: ${tokens?.length}`);

    // 입력값 검증
    if (!tokens || !Array.isArray(tokens) || tokens.length === 0) {
      return res.status(400).json({
        success: false,
        error: 'tokens 배열은 필수이며 최소 1개 이상이어야 합니다.'
      });
    }

    if (!title || !body) {
      return res.status(400).json({
        success: false,
        error: 'title과 body는 필수 파라미터입니다.'
      });
    }

    // FCM 멀티캐스트 메시지 구성
    const message = {
      notification: {
        title,
        body
      },
      data: data || {},
      tokens
    };

    // FCM 멀티캐스트 전송
    const response = await admin.messaging().sendEachForMulticast(message);
    
    console.log(`[FCM 멀티캐스트 결과] 성공: ${response.successCount}, 실패: ${response.failureCount}`);

    res.json({
      success: true,
      successCount: response.successCount,
      failureCount: response.failureCount,
      responses: response.responses
    });

  } catch (error) {
    console.error('[FCM 멀티캐스트 실패]', error);
    
    res.status(500).json({
      success: false,
      error: error.message,
      code: error.code
    });
  }
});

// 토큰 유효성 검증
app.post('/validate-token', authenticateRequest, async (req, res) => {
  try {
    const { token } = req.body;

    if (!token) {
      return res.status(400).json({
        success: false,
        error: 'token은 필수 파라미터입니다.'
      });
    }

    // 더미 메시지로 토큰 유효성 검증
    const message = {
      data: { validation: 'true' },
      token,
      dryRun: true  // 실제로 전송하지 않고 유효성만 검증
    };

    await admin.messaging().send(message);

    res.json({
      success: true,
      valid: true
    });

  } catch (error) {
    console.error('[토큰 검증 실패]', error);
    
    res.json({
      success: true,
      valid: false,
      error: error.message,
      code: error.code
    });
  }
});

// 서버 시작
app.listen(PORT, () => {
  console.log(`FCM 프록시 서버가 포트 ${PORT}에서 실행 중입니다.`);
  console.log(`Health check: http://localhost:${PORT}/health`);
});