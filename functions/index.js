const {onRequest, onCall} = require("firebase-functions/v2/https");
const admin = require("firebase-admin");

// Firebase Admin SDK 초기화
admin.initializeApp();

// HTTP 함수로 테스트
exports.testFunction = onRequest(
    {region: "asia-northeast3"},
    (req, res) => {
      res.send("Hello from Firebase v2!");
    },
);

// FCM 푸시 알림 전송 함수 (단일 토큰)
exports.sendPushNotification = onCall(
    {region: "asia-northeast3"},
    async (request) => {
      try {
        const {token, title, body, data: customData} = request.data;

        // 입력값 검증
        if (!token || !title || !body) {
          throw new Error("token, title, body는 필수 파라미터입니다.");
        }

        // FCM 메시지 구성
        const message = {
          notification: {
            title,
            body,
          },
          data: customData || {},
          token,
        };

        // FCM 전송
        const response = await admin.messaging().send(message);

        return {
          success: true,
          messageId: response,
        };
      } catch (error) {
        console.error("FCM 전송 실패:", error);
        throw new Error(`FCM 전송 실패: ${error.message}`);
      }
    },
);

// 여러 사용자에게 동시 전송
exports.sendMulticastNotification = onCall(
    {region: "asia-northeast3"},
    async (request) => {
      try {
        const {tokens, title, body} = request.data;

        // 입력값 검증
        if (!tokens || !Array.isArray(tokens) || !title || !body) {
          throw new Error("tokens(배열), title, body는 필수 파라미터입니다.");
        }

        const message = {
          notification: {
            title,
            body,
          },
          tokens,
        };

        const response = await admin.messaging().sendEachForMulticast(message);

        return {
          success: true,
          successCount: response.successCount,
          failureCount: response.failureCount,
          responses: response.responses,
        };
      } catch (error) {
        console.error("멀티캐스트 전송 실패:", error);
        throw new Error(`멀티캐스트 전송 실패: ${error.message}`);
      }
    },
);
