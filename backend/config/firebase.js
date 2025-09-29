const admin = require("firebase-admin");

if (!admin.apps.length) {
  // Firebase 환경변수 검증
  const firebaseProjectId = process.env.FIREBASE_PROJECT_ID;
  const firebaseClientEmail = process.env.FIREBASE_CLIENT_EMAIL;
  const firebasePrivateKey = process.env.FIREBASE_PRIVATE_KEY;

  if (!firebaseProjectId || !firebaseClientEmail || !firebasePrivateKey) {
    console.warn("⚠️ Firebase 환경변수가 설정되지 않았습니다. 기본 설정으로 초기화합니다.");
    // GoogleService-Info.plist 파일 기반 초기화
    admin.initializeApp();
  } else {
    admin.initializeApp({
      credential: admin.credential.cert({
        projectId: firebaseProjectId,
        clientEmail: firebaseClientEmail,
        privateKey: firebasePrivateKey.replace(/\\n/g, "\n"),
      }),
    });
  }
}

module.exports = admin;
