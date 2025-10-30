// utils/sendPush.js
const admin = require('firebase-admin');

// Firebase SDK 초기화 (중복 방지, 안전한 방식)
if (!admin.apps.length) {
  try {
    // 방법 1: firebase-service-account.json 파일 사용 (있는 경우)
    const serviceAccount = require('../firebase-service-account.json');
    admin.initializeApp({
      credential: admin.credential.cert(serviceAccount)
    });
    console.log('[Firebase] 서비스 계정 파일로 초기화 성공');
  } catch (error) {
    try {
      // 방법 2: 환경변수 사용
      if (process.env.FIREBASE_SERVICE_ACCOUNT) {
        const serviceAccount = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT);
        admin.initializeApp({
          credential: admin.credential.cert(serviceAccount)
        });
        console.log('[Firebase] 환경변수로 초기화 성공');
      } else {
        // 방법 3: config/firebase.js 사용
        const firebaseConfig = require('../config/firebase');
        console.log('[Firebase] config/firebase.js 사용');
      }
    } catch (err) {
      console.warn('[Firebase] 초기화 실패 - FCM 기능이 제한될 수 있습니다:', err.message);
    }
  }
}

async function sendPush(token, title, body) {
  try {
    const message = {
      token,
      notification: {
        title,
        body,
      },
    };

    const response = await admin.messaging().send(message);
    console.log('✅ FCM 발송 성공:', response);
  } catch (err) {
    console.error('❌ FCM 발송 실패:', err);
  }
}

module.exports = { sendPush };
