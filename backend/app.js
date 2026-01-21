// ✅ .env 파일에서 환경변수 로드
require('dotenv').config();
const http = require("http");
const socketIo = require("socket.io");
const express = require("express");
const path = require("path");
// const axios = require("axios"); // 현재 사용 안 함
const cors = require("cors");
const bodyParser = require("body-parser");
const db = require("./db");

// 🔥 FCM 유틸리티 import 추가
const { sendChatNotification } = require('./fcm_utils');

// 모든 라우트 require 구문들... (기존과 동일)
const locationRoutes = require("./location");
const postcodeRoutes = require("./postcode");
const businessRoutes = require("./businessNumber");
const loginRoutes = require("./login");
const registerUserRoutes = require("./registerUser");
const companyRoutes = require('./registerCompany');
const userCareerInput0Routes = require("./user_career_input0");
const userCareerInput1Routes = require("./user_career_input1");
const userCareerInput2Routes = require("./user_career_input2");
const userCareerInput3Routes = require("./user_career_input3");
const userCareerInput4Routes = require("./user_career_input4");
const dataRoutes = require("./data");
const dataCorpRoutes = require("./data_corp");
// const loginCorpRoutes = require("./login_corp"); // login.js로 통합됨
const corpCareerInput0Routes = require("./corp_career_input0");
const corpCareerInput1Routes = require("./corp_career_input1");
const corpCareerInput2Routes = require("./corp_career_input2");
const corpCareerInput3Routes = require("./corp_career_input3");
const corpCareerInput3_2Routes = require("./corp_career_input3_2");
const corpCareerInput4Routes = require("./corp_career_input4");
const userGradeRoutes = require("./userGrade");
const matchingUserCorpRoutes = require("./matching_user_corp");
const matchingCorpUserRoutes = require("./matching_corp_user");
const matchingCardUserRoutes = require("./match_card_detail_user");
const favoritesCorpRoutes = require("./favorites_corp");
const userApplyRoutes = require("./user_apply");
const userInquiryRoutes = require("./InquireUser");
const corpInquiryRoutes = require("./InquireCorp");
const corpProofVerifyRoutes = require("./corp_proof_verify");
const UserAlarmRoutes = require("./user_alarm");
const CorpAlarmRoutes = require("./corp_alarm");
const matchcorpcardCache = require("./match_cache_corp");
const matchusercardCache = require("./match_cache_user");
const loginGoogle = require("./login_google");
const loginApple = require("./login_apple");
const loginKakao = require("./login_kakao");
const loginNaver = require("./login_naver");
const AllCorp = require("./allcorp");
const AllUser = require("./alluser");
const hrmStatus = require('./hrm_status');
const hrmEmployees = require('./hrm_employees');
const hrmSalaries = require("./hrm_salaries");
const hrmCalendar = require("./hrm_calendar");
const hrmRequests = require("./hrm_requests");
const hrmCorpInfoRoutes = require('./hrm_corpinfo');
const hrmSalaryDetail = require('./hrm_salaryDetail');
const checkDocumentTypeRouter = require('./checkDocumentType');
const Alarm = require('./alarm');
const hrmAllowances = require('./hrm_salaries_allowances');
const calendarRequests = require('./hrm_calendar_requests');
// const pingRouter = require('./ping'); // 버전 체크 포함된 /ping으로 대체됨
const purchaseRouter = require('./purchase');
const updateuserRouter = require('./update_user');
const updatecorpRouter = require('./update_corp');
const chatAcceptRoutes = require('./chat_accept');
const chatRoutes = require('./chat');
const chatRoomRoutes = require('./chat_rooms');
const notificationRoutes = require('./notification');
const inAppSettingRoutes = require('./in_app_setting');
const fcmTokenRoutes = require('./fcm_token');
const fcmMessageRoutes = require('./fcm_message');
const fcmBroadcastRoutes = require('./fcm_broadcast');
const chatCleanupRoutes = require('./chat_cleanup');
const chatNoticRoutes = require('./chat_notic');
const ads = require('./ads');
const adsUser = require('./ads_user');
const changePassword = require('./change_password');
const userDelete = require('./user_delete');
const Questions = require('./questions');
const Ai = require('./ai');
const CardHide = require('./cardhide');
const communityPostsRoutes = require('./routes/community_posts');
const noticeBoardRoutes = require('./notice_board');
const overlayAdsRouter = require('./post_ads');
const Map = require('./map');
const fileUpload = require('express-fileupload');
const ocrRouter = require('./ocr');
const Alarm_Setting = require('./alarm_settings');
const marketingSettingsRoutes = require('./marketing_settings');
const authRoutes = require('./auth');
const findAccountRoutes = require('./find_account');
const reportsRoutes = require('./reports');
const nearbyRoutes = require('./nearby');
const dailyMatchingRoutes = require('./daily_matching');
const visionApiRoutes = require('./vision_api');
const jobPostsRoutes = require('./job_posts');
const jobReviewRoutes = require('./job_review');
const portfolioDownloadRoutes = require('./portfolio_download');
const adminRoutes = require('./admin');
const adminJobPostsRoutes = require('./admin_jobposts');
const ipWhitelist = require('./middleware/ip_whitelist');
const checkAppVersion = require('./middleware/version_check');

require('./chat_cleanup_cron');
require('./ad_expiry_notifications');
const cardResetNotifications = require('./card_reset_notifications');

// Express 앱 설정
const app = express();

// ✅ 프록시 환경 지원 (Nginx, ALB 등 프록시 뒤에서 실행 시 필요)
app.set('trust proxy', true);

const server = http.createServer(app);
const io = socketIo(server, {
  cors: {
    origin: "*",
  },
  // ✅ 백그라운드/화면 잠금 시 연결 유지를 위한 설정
  pingTimeout: 60000, // 60초 (클라이언트 응답 대기 시간)
  pingInterval: 25000, // 25초 (heartbeat 주기)
  connectTimeout: 45000, // 45초 (초기 연결 타임아웃)
  upgradeTimeout: 10000, // 10초 (프로토콜 업그레이드 타임아웃)
  allowEIO3: true, // Engine.IO v3 호환성
  transports: ['websocket', 'polling'], // WebSocket과 polling 모두 허용
});
const PORT = process.env.PORT || 3000;

// Socket.io 객체를 app에 저장 (관리자 페이지에서 접속자 수 확인용)
app.set('io', io);

// 미들웨어 설정
app.use(cors());

// ✅ 앱 버전 체크는 /ping 엔드포인트에서만 수행 (업계 표준)
// - 앱 시작 시 1회만 /ping 호출하여 버전 체크
// - 모든 API 요청마다 체크하면 서버 부하 발생
// - 배달의민족, 네이버, 카카오 등 대형 앱도 동일 방식 사용

// ✅ 요청 타임아웃 설정 (5분)
app.use((req, res, next) => {
  req.setTimeout(300000); // 5분
  res.setTimeout(300000); // 5분
  next();
});

// ✅ Questions 라우트를 body parser 앞에 등록 (multer가 스트림을 먼저 처리하도록)
app.use('/questions', Questions);
console.log("[DEBUG] /questions 라우트 마운트 완료 (body parser 이전).");

// ✅ Admin 라우트를 body parser 앞에 등록 (multer가 스트림을 먼저 처리하도록)
app.use('/admin', ipWhitelist, adminRoutes);
console.log("[DEBUG] /admin 라우트 마운트 완료 (body parser 이전, IP 화이트리스트 적용).");

// ✅ Multer를 사용하는 라우트는 fileUpload 미들웨어 전에 마운트 (충돌 방지)
app.use("/user_career_input0", userCareerInput0Routes);
console.log("[DEBUG] /user_career_input0 라우트 마운트 완료 (multer 사용 - fileUpload 전에 마운트).");
app.use("/corp_career_input0", corpCareerInput0Routes);
console.log("[DEBUG] /corp_career_input0 라우트 마운트 완료 (multer 사용 - fileUpload 전에 마운트).");

app.use(bodyParser.json({ limit: '100mb' })); // Base64 이미지 업로드를 위해 크기 제한 증가
app.use(express.json({ limit: '100mb' }));
app.use(express.urlencoded({ limit: '100mb', extended: true }));
app.use(express.static(path.join(__dirname, "public")));
app.use('/static', express.static(path.join(__dirname, 'public'), { maxAge: '6h' }));
app.use('/assets', express.static(path.join(__dirname, '../assets'), { maxAge: '6h' }));
// ✅ 파일 크기 제한을 100MB로 증가 (비디오 파일을 위해)
app.use(fileUpload({
  limits: { fileSize: 100 * 1024 * 1024 }, // 100MB
  abortOnLimit: true, // 제한 초과 시 즉시 중단
  useTempFiles: true, // 임시 파일 사용
  tempFileDir: '/tmp/',
  debug: false
}));

// 🔥 WebSocket 설정 (FCM 연동 포함)
io.on("connection", (socket) => {
  console.log("🟢 WebSocket 연결됨:", socket.id);

  // ✅ 글로벌 사용자 접속 추적 (관리자 대시보드용)
  socket.on("user_online", async ({ userId, corpId, type }) => {
    // 소켓에 사용자 정보 저장
    socket.data = {
      ...socket.data,
      globalUser: true,
      userId: userId || socket.data?.userId,
      corpId: corpId || socket.data?.corpId,
      userType: type
    };

    console.log(`👤 사용자 온라인: ${type} - ${userId || corpId} (Socket: ${socket.id})`);

    // 📊 DAU(Daily Active Users) 기록 - 하루에 한 번만 INSERT
    try {
      const today = new Date().toISOString().split('T')[0]; // YYYY-MM-DD

      if (type === 'user' && userId) {
        await db.query(`
          INSERT INTO daily_active_users (user_id, user_type, access_date)
          VALUES (?, 'user', ?)
          ON DUPLICATE KEY UPDATE created_at = created_at
        `, [userId, today]);
        console.log(`📊 DAU 기록: 유저 ${userId} (${today})`);
      } else if (type === 'corp' && corpId) {
        await db.query(`
          INSERT INTO daily_active_users (corp_id, user_type, access_date)
          VALUES (?, 'corp', ?)
          ON DUPLICATE KEY UPDATE created_at = created_at
        `, [corpId, today]);
        console.log(`📊 DAU 기록: 기업 ${corpId} (${today})`);
      }
    } catch (error) {
      console.error('❌ DAU 기록 실패:', error);
    }
  });

  socket.on("joinRoom", async ({ roomId, userType, userId }) => {
    console.log(`🚪 [joinRoom] 수신: roomId=${roomId}, userType=${userType}, userId=${userId}`);

    // ✅ roomId를 문자열로 통일 (클라이언트와 타입 일치)
    const roomIdStr = String(roomId);
    socket.join(roomIdStr);
    socket.data = { roomId: roomIdStr, userType, userId };

    console.log(`🚪 [joinRoom] 방 입장 후 소켓이 참여한 방들:`, Array.from(socket.rooms));

    await db.query(`
      INSERT INTO chat_room_status (room_id, user_type, user_id, is_online)
      VALUES (?, ?, ?, true)
      ON DUPLICATE KEY UPDATE is_online = true
    `, [roomId, userType, userId]);

    console.log(`📌 ${socket.id} → 방 입장: ${roomIdStr} (${userType})`);
  });

  // 🔥 FCM 연동된 sendMessage 핸들러
  socket.on("sendMessage", async (data) => {
    const { roomId, sender_type, message } = data;
    // ✅ roomId를 문자열로 통일 (joinRoom과 일치시키기 위해)
    const roomIdStr = String(roomId);
    const receiverType = sender_type === 'user' ? 'corp' : 'user';

    console.log(`📨 [sendMessage] 수신: roomId=${roomId}, roomIdStr=${roomIdStr}, sender_type=${sender_type}`);
    console.log(`📨 [sendMessage] 현재 소켓이 참여한 방들:`, Array.from(socket.rooms));

    try {
      // 1️⃣ 메시지 DB 저장 (created_at 포함)
      const [result] = await db.query(
        'INSERT INTO chat_messages (room_id, sender_type, message, created_at) VALUES (?, ?, ?, NOW())',
        [roomId, sender_type, message]
      );
      const messageId = result.insertId;

      // ✅ 저장된 메시지 정보 조회 (created_at 포함)
      const [[savedMessage]] = await db.query(
        'SELECT id, room_id, sender_type, message, is_read, created_at FROM chat_messages WHERE id = ?',
        [messageId]
      );

      // 2️⃣ 상대방 온라인 상태 확인
      const [[receiverStatus]] = await db.query(`
        SELECT is_online FROM chat_room_status
        WHERE room_id = ? AND user_type = ?
      `, [roomId, receiverType]);

      // 3️⃣ 상대방이 온라인이면 즉시 읽음 처리
      if (receiverStatus?.is_online) {
        await db.query(
          `UPDATE chat_messages SET is_read = 1 WHERE id = ?`,
          [messageId]
        );
        savedMessage.is_read = 1;
      }

      // 4️⃣ WebSocket으로 실시간 메시지 전송
      const fullMessage = {
        id: savedMessage.id,
        room_id: savedMessage.room_id,
        sender_type: savedMessage.sender_type,
        message: savedMessage.message,
        read: savedMessage.is_read,
        created_at: savedMessage.created_at,
      };

      // ✅ 발신자를 제외한 다른 사람들에게만 전송 (broadcast)
      // ✅ roomIdStr 사용 (joinRoom과 동일한 방 이름)
      console.log(`📤 [sendMessage] 방 ${roomIdStr}에 메시지 브로드캐스트`);

      // 해당 방에 있는 소켓들 확인
      const roomSockets = io.sockets.adapter.rooms.get(roomIdStr);
      console.log(`📤 [sendMessage] 방 ${roomIdStr}에 있는 소켓 수:`, roomSockets ? roomSockets.size : 0);
      if (roomSockets) {
        console.log(`📤 [sendMessage] 방 ${roomIdStr}에 있는 소켓들:`, Array.from(roomSockets));
      }

      socket.to(roomIdStr).emit("receiveMessage", fullMessage);

      // ✅ 발신자에게는 전송 성공 확인 메시지 전송
      socket.emit("messageSent", fullMessage);
      console.log(`✅ [sendMessage] 메시지 전송 완료: id=${fullMessage.id}`);

      // 🔥 5️⃣ 상대방이 오프라인이면 FCM 푸시 알림 전송
      if (!receiverStatus?.is_online) {
        try {
          // 채팅방 정보와 발신자 정보 조회
          const [[roomInfo]] = await db.query(`
            SELECT 
              cr.user_id, 
              cr.corp_id,
              u.name as user_name,
              c.business_name as corp_name
            FROM chat_rooms cr
            LEFT JOIN users u ON u.id = cr.user_id
            LEFT JOIN company c ON c.id = cr.corp_id
            WHERE cr.id = ?
          `, [roomId]);

          if (roomInfo) {
            const targetId = receiverType === 'user' ? roomInfo.user_id : roomInfo.corp_id;
            const senderName = sender_type === 'user' ? roomInfo.user_name : roomInfo.corp_name;

            // FCM 푸시 알림 전송
            await sendChatNotification(receiverType, targetId, senderName, message, roomId);
          }
        } catch (fcmError) {
          console.error('🔥 [FCM 전송 오류]', fcmError);
        }
      }

    } catch (error) {
      console.error("❌ [WebSocket 메시지 저장 실패]", error);
    }
  });

  socket.on("disconnect", async () => {
    const { roomId, userType, userId } = socket.data || {};
    if (roomId && userType && userId) {
      await db.query(`
        UPDATE chat_room_status
        SET is_online = false
        WHERE room_id = ? AND user_type = ? AND user_id = ?
      `, [roomId, userType, userId]);

      console.log(`🔴 ${socket.id} 접속 해제 → room ${roomId} (${userType})`);
    }
  });
});

// 디버그 로그
console.log("[DEBUG] 실제 S3_BUCKET_NAME:", process.env.S3_BUCKET_NAME);
console.log("[DEBUG] OCR URL 존재 여부:", !!(process.env.NCP_INVOKE_URL && process.env.NCP_INVOKE_URL.trim()));
console.log("[DEBUG] OCR SECRET 존재 여부:", !!(process.env.NCP_OCR_SECRET && process.env.NCP_OCR_SECRET.trim()));

// 라우터 마운트 (기존과 동일하게 유지)
app.use("/location", locationRoutes);
console.log("[DEBUG] /api/location 라우트 마운트 완료.");

app.use("/api/postcode", postcodeRoutes);
console.log("[DEBUG] /api/postcode 라우트 마운트 완료.");

app.use("/api/check-business-number", businessRoutes);
console.log("[DEBUG] /api/check-business-number 라우트 마운트 완료.");

app.use("/login", loginRoutes);
console.log("[DEBUG] /login 라우트 마운트 완료 (개인 및 기업 통합).");

app.use("/user", registerUserRoutes);
console.log("[DEBUG] /user 라우트 마운트 완료.");

app.use('/company', companyRoutes);
console.log("[DEBUG] /company 라우트 마운트 완료.");

// ✅ user_career_input0은 이미 fileUpload 전에 마운트됨 (중복 제거)

app.use("/user_career_input1", userCareerInput1Routes);
console.log("[DEBUG] /user_career_input1 라우트 마운트 완료.");

app.use("/user_career_input2", userCareerInput2Routes);
console.log("[DEBUG] /user_career_input2 라우트 마운트 완료.");

app.use("/user_career_input3", userCareerInput3Routes);
console.log("[DEBUG] /user_career_input3 라우트 마운트 완료.");

app.use("/user_career_input4", userCareerInput4Routes);
console.log("[DEBUG] /user_career_input4 라우트 마운트 완료.");

app.use("/user-data", dataRoutes);
console.log("[DEBUG] /user-data 라우트 마운트 완료.");

// ✅ corp_career_input0은 이미 fileUpload 전에 마운트됨 (중복 제거)

app.use("/corp_career_input1", corpCareerInput1Routes);
console.log("[DEBUG] /corp_career_input1 라우트 마운트 완료.");

app.use("/corp_career_input2", corpCareerInput2Routes);
console.log("[DEBUG] /corp_career_input2 라우트 마운트 완료.");

app.use("/corp_career_input3", corpCareerInput3Routes);
console.log("[DEBUG] /corp_career_input3 라우트 마운트 완료.");

app.use("/corp_career_input3_2", corpCareerInput3_2Routes);
console.log("[DEBUG] /corp_career_input3_2 라우트 마운트 완료.");

app.use("/corp_career_input4", corpCareerInput4Routes);
console.log("[DEBUG] /corp_career_input4 라우트 마운트 완료.");

app.use("/corp-data", dataCorpRoutes);
console.log("[DEBUG] /corp-data 라우트 마운트 완료.");

app.use("/getUserGrade", userGradeRoutes);
console.log("[DEBUG] /userGradeRoutes 라우트 마운트 완료.");

app.use("/matching_user_corp", matchingUserCorpRoutes);
console.log("[DEBUG] /matching_user_corp 라우트 마운트 완료.");

app.use("/matching_corp_user", matchingCorpUserRoutes);
console.log("[DEBUG] /matching_corp_user 라우트 마운트 완료.");

app.use("/match_card_detail_user", matchingCardUserRoutes);
console.log("[DEBUG] /match_card_detail_user 라우트 마운트 완료.");

app.use("/favorites_corp", favoritesCorpRoutes);
console.log("[DEBUG] /favorites_corp 라우트 마운트 완료.");

app.use("/user_apply", userApplyRoutes);
console.log("[DEBUG] /user_apply 라우트 마운트 완료.");

app.use("/portfolio", portfolioDownloadRoutes);
console.log("[DEBUG] /portfolio 라우트 마운트 완료.");

app.use("/InquireUser", userInquiryRoutes);
console.log("[DEBUG] /InquireUser 라우트 마운트 완료.");

app.use("/InquireCorp", corpInquiryRoutes);
console.log("[DEBUG] /InquireCorp 라우트 마운트 완료.");

app.use("/corp_proof_verify", corpProofVerifyRoutes);
console.log("[DEBUG] /corp_proof_verify 라우트 마운트 완료.");

app.use("/user_alarm", UserAlarmRoutes);
console.log("[DEBUG] /user_alarm 라우트 마운트 완료.");

app.use("/corp_alarm", CorpAlarmRoutes);
console.log("[DEBUG] /corp_alarm 라우트 마운트 완료.");

app.use("/match_cache_corp", matchcorpcardCache);
console.log("[DEBUG] /match_cache_corp 라우트 마운트 완료.");

app.use("/match_cache_user", matchusercardCache);
console.log("[DEBUG] /match_cache_user 라우트 마운트 완료.");

app.use("/login_google", loginGoogle);
console.log("[DEBUG] /login_google 라우트 마운트 완료.");

app.use("/login_apple", loginApple);
console.log("[DEBUG] /login_apple 라우트 마운트 완료.");

app.use("/login_kakao", loginKakao);
console.log("[DEBUG] /login_kakao 라우트 마운트 완료.");

app.use("/login_naver", loginNaver);
console.log("[DEBUG] /login_naver 라우트 마운트 완료.");

app.use("/allcorp", AllCorp);
console.log("[DEBUG] /allcorp 라우트 마운트 완료.");

app.use("/alluser", AllUser);
console.log("[DEBUG] /alluser 라우트 마운트 완료.");

app.use('/hrm/employees', hrmEmployees);
console.log("[DEBUG] /hrm/employees 라우트 마운트 완료.");

app.use("/hrm/status", hrmStatus);
console.log("[DEBUG] /hrm_status 라우트 마운트 완료.");

app.use("/hrm/salaries", hrmSalaries);
console.log("[DEBUG] /hrm_salaries 라우트 마운트 완료.");

app.use("/hrm/calendar", hrmCalendar);
console.log("[DEBUG] /hrm_calendar 라우트 마운트 완료.");

app.use("/hrm/requests", hrmRequests);
console.log("[DEBUG] /hrm_requests 라우트 마운트 완료.");

app.use('/hrm/corp', hrmCorpInfoRoutes);
console.log("[DEBUG] /hrm_corp 라우트 마운트 완료.");

app.use('/hrm/salary-detail', hrmSalaryDetail);
console.log("[DEBUG] /hrm_salary-detail 라우트 마운트 완료.");

app.use('/checkDocumentType', checkDocumentTypeRouter);
console.log("[DEBUG] /checkDocumentType 라우트 마운트 완료.");

app.use('/alarm', Alarm);
console.log("[DEBUG] /alarm 라우트 마운트 완료.");

app.use('/hrm/salaries/allowances', hrmAllowances);
console.log("[DEBUG] /hrm_salaries_allowances 라우트 마운트 완료.");

app.use('/hrm/calendar/request', calendarRequests);
console.log("[DEBUG] /hrm_event_requests 라우트 마운트 완료.");

// ✅ /ping은 버전 체크가 포함된 엔드포인트로 하단에서 정의 (pingRouter 제거)
// app.use('/ping', pingRouter);
console.log("[DEBUG] /ping 라우트는 버전 체크 포함하여 하단에서 정의됨.");

app.use('/purchase', purchaseRouter);
console.log("[DEBUG] /purchase 라우트 마운트 완료.");

app.use('/update_user', updateuserRouter);
console.log("[DEBUG] /update_user 라우트 마운트 완료.");

app.use('/update_corp', updatecorpRouter);
console.log("[DEBUG] /update_corp 라우트 마운트 완료.");

app.use('/chat_accept', chatAcceptRoutes);  // 경로 변경
console.log("[DEBUG] /chat 라우트 마운트 완료.");

app.use('/chat', chatRoutes);
console.log("[DEBUG] /chat 라우트 마운트 완료.");

app.use('/chat_rooms', chatRoomRoutes);
console.log("[DEBUG] /chat_rooms 라우트 마운트 완료.");

app.use('/notifications', notificationRoutes);
console.log("[DEBUG] /notifications 라우트 마운트 완료.");

app.use('/in_app_setting', inAppSettingRoutes);
console.log("[DEBUG] /in_app_setting 라우트 마운트 완료.");

app.use('/fcm_token', fcmTokenRoutes);
console.log("[DEBUG] /fcm_token 라우트 마운트 완료.");

app.use('/fcm_message', fcmMessageRoutes);
console.log("[DEBUG] /fcm_message 라우트 마운트 완료.");

app.use('/fcm', fcmBroadcastRoutes);
console.log("[DEBUG] /fcm 브로드캐스트 라우트 마운트 완료.");

app.use('/chat_cleanup', chatCleanupRoutes);
console.log("[DEBUG] /chat_cleanup 라우트 마운트 완료.");

app.use('/chat_notices', chatNoticRoutes);
console.log("[DEBUG] /chat_notices 라우트 마운트 완료.");

app.use('/ads', ads);
console.log("[DEBUG] /ads 라우트 마운트 완료.");

app.use('/ads_user', adsUser);
console.log("[DEBUG] /ads_user 라우트 마운트 완료.");

app.use('/change_password', changePassword);
console.log("[DEBUG] /change_password 라우트 마운트 완료.");

app.use('/user_delete', userDelete);
console.log("[DEBUG] /user_delete 라우트 마운트 완료.");

// Questions 라우트는 위에서 이미 등록됨 (body parser 이전)

app.use('/ai', Ai);
console.log("[DEBUG] /ai 라우트 마운트 완료.");

app.use('/cardhide', CardHide);
app.use('/community-posts', communityPostsRoutes);
console.log("[DEBUG] /community-posts 라우트 마운트 완료.");
console.log("[DEBUG] /cardhide 라우트 마운트 완료.");

app.use('/notice-board', noticeBoardRoutes);
console.log("[DEBUG] /notice-board 라우트 마운트 완료.");

app.use('/post-ads', overlayAdsRouter);
console.log("[DEBUG] /post-ads 라우트 마운트 완료.");

app.use('/map', Map);
console.log("[DEBUG] /map 라우트 마운트 완료.");

app.use('/ocr', ocrRouter);
console.log("[DEBUG] /ocr 라우트 마운트 완료.");

app.use('/alarm_settings', Alarm_Setting);
console.log("[DEBUG] /alarm_settings 라우트 마운트 완료.");

app.use('/marketing-settings', marketingSettingsRoutes);
console.log("[DEBUG] /marketing-settings 라우트 마운트 완료.");

app.use('/auth', authRoutes);
console.log("[DEBUG] /auth 라우트 마운트 완료.");

app.use('/', findAccountRoutes);
console.log("[DEBUG] /find_account 라우트 마운트 완료.");

app.use('/', reportsRoutes);
console.log("[DEBUG] /reports 라우트 마운트 완료.");

app.use('/', nearbyRoutes);
console.log("[DEBUG] /nearby 라우트 마운트 완료.");

app.use('/daily_match', dailyMatchingRoutes);
console.log("[DEBUG] /daily_match 라우트 마운트 완료.");

app.use('/vision_api', visionApiRoutes);
console.log("[DEBUG] /vision_api 라우트 마운트 완료.");

// 게시물 API 마운트
app.use('/job_posts', jobPostsRoutes);
console.log("[DEBUG] /job_posts 라우트 마운트 완료.");

// 관리자 직잡 API 마운트
app.use('/api/admin/jobposts', adminJobPostsRoutes);
console.log("[DEBUG] /api/admin/jobposts 라우트 마운트 완료.");

app.use('/', jobReviewRoutes);
console.log("[DEBUG] /job_review 라우트 마운트 완료.");

app.use('/card_load', cardResetNotifications);
console.log("[DEBUG] /card_load 라우트 마운트 완료 (카드 리셋 알림).");

// 기본 라우트 - index.html 제공은 express.static이 자동으로 처리
// app.get("/", (req, res) => {
//     res.send("Node.js 서버가 정상적으로 작동하고 있습니다.");
// });

// ✅ 버전 체크용 /ping 엔드포인트
app.get('/ping', checkAppVersion, (req, res) => {
  res.json({
    ok: true,
    message: 'Server is running',
    timestamp: new Date().toISOString()
  });
});

app.get('/ocr/env-check', (req, res) => {
  res.json({
    ok: true,
    NCP_INVOKE_URL: !!(process.env.NCP_INVOKE_URL && process.env.NCP_INVOKE_URL.trim()),
    NCP_OCR_SECRET: !!(process.env.NCP_OCR_SECRET && process.env.NCP_OCR_SECRET.trim()),
  });
});

// 서버 실행
server.listen(PORT, () => {
  console.log(`[DEBUG] WebSocket 포함 서버가 포트 ${PORT}에서 실행 중입니다.`);
});

// ✅ 서버 타임아웃 설정 (5분)
server.timeout = 300000; // 5분
server.keepAliveTimeout = 300000; // 5분
server.headersTimeout = 310000; // 5분 10초 (keepAliveTimeout보다 조금 길게)