// utils/sendPush.js
const admin = require('firebase-admin');
const serviceAccount = require('../firebase-service-account.json');

// Firebase SDK 초기화 (중복 방지)
if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount)
  });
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
