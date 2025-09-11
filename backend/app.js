require('dotenv').config({ path: '/home/ubuntu/.env' }); // 경로 맞게
const http = require("http");
const socketIo = require("socket.io");
const express = require("express");
const path = require("path");
const axios = require("axios");
const cors = require("cors");
const bodyParser = require("body-parser");
const db = require("./db");
const locationRoutes = require("./location");
const postcodeRoutes = require("./postcode");
const businessRoutes = require("./businessNumber");
const loginRoutes = require("./login");
const registerUserRoutes = require("./registerUser"); // 회원 데이터 저장 API 라우트 추가
const registerCompanyRoutes = require("./registerCompany"); // 기업회원 데이터 저장 API 라우트 추가
const userCareerInput0Routes = require("./user_career_input0"); // 경력 입력 관련 라우트
const userCareerInput1Routes = require("./user_career_input1"); // 경력 입력 관련 라우트
const userCareerInput2Routes = require("./user_career_input2");
const userCareerInput3Routes = require("./user_career_input3");
const userCareerInput4Routes = require("./user_career_input4");
const dataRoutes = require("./data");  // data.js 불러오기
const dataCorpRoutes = require("./data_corp");
const loginCorpRoutes = require("./login_corp");
const corpCareerInput0Routes = require("./corp_career_input0"); // 경력 입력 관련 라우트
const corpCareerInput1Routes = require("./corp_career_input1");
const corpCareerInput2Routes = require("./corp_career_input2");
const corpCareerInput3Routes = require("./corp_career_input3");
const corpCareerInput3_2Routes = require("./corp_career_input3_2");
const corpCareerInput4Routes = require("./corp_career_input4");
const userGradeRoutes = require("./userGrade"); // 분리된 userGrade API
const matchingUserCorpRoutes = require("./matching_user_corp");
const matchingCorpUserRoutes = require("./matching_corp_user");
const matchingCardUserRoutes = require("./match_card_detail_user");
const favoritesCorpRoutes = require("./favorites_corp");
const userApplyRoutes = require("./user_apply");
const userInquiryRoutes = require("./InquireUser"); // ✅ 개인 회원 조회 API 추가
const corpInquiryRoutes = require("./InquireCorp"); // ✅ 기업 회원 조회 API 추가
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
const pingRouter = require('./ping');  // ping.js 파일을 require 합니다.
const purchaseRouter = require('./purchase');
const updateuserRouter = require('./update_user');
const updatecorpRouter = require('./update_corp');
const chatAcceptRoutes = require('./chat_accept');// 안써요
const chatRoutes = require('./chat');
const chatRoomRoutes = require('./chat_rooms');
const notificationRoutes = require('./notification');
const inAppSettingRoutes = require('./in_app_setting'); // ✅ 상단에 추가
const fcmTokenRoutes = require('./fcm_token'); // 상단에 추가
const chatCleanupRoutes = require('./chat_cleanup');
const chatNoticRoutes = require('./chat_notic');
const ads = require('./ads');
const adsUser = require('./ads_user');
const changePassword = require('./change_password');
const userDelete = require('./user_delete');
const Questions = require('./questions');
const Ai = require('./ai');
const CardHide = require('./cardhide');
const overlayAdsRouter = require('./post_ads');
const Map = require('./map');
const fileUpload = require('express-fileupload');    // ✅ 파일 업로드 미들웨어
const ocrRouter = require('./ocr');                  // ✅ OCR 라우트 (파일명: ocr.js)
const Alarm_Setting = require('./alarm_settings');


require('./chat_cleanup_cron');








const app = express();
const server = http.createServer(app); // 기존 app 유지
const io = socketIo(server, {
  cors: {
    origin: "*", // 개발 중 전체 허용
  },
});
const PORT = process.env.PORT || 3000;

// 미들웨어 설정
app.use(cors());
app.use(bodyParser.json());
app.use(express.json());
app.use(express.static(path.join(__dirname, "public"))); // 정적 파일 제공
app.use('/static', express.static(path.join(__dirname, 'public'), { maxAge: '6h' }));
app.use(express.urlencoded({ extended: true }));
app.use(fileUpload({ limits: { fileSize: 20 * 1024 * 1024 } })); // ✅ 8MB 예시


io.on("connection", (socket) => {
  console.log("🟢 WebSocket 연결됨:", socket.id);

  socket.on("joinRoom", async ({ roomId, userType, userId }) => {
  socket.join(roomId);
  socket.data = { roomId, userType, userId };

  await db.query(`
    INSERT INTO chat_room_status (room_id, user_type, user_id, is_online)
    VALUES (?, ?, ?, true)
    ON DUPLICATE KEY UPDATE is_online = true
  `, [roomId, userType, userId]);

  console.log(`📌 ${socket.id} → 방 입장: ${roomId} (${userType})`);
});

  socket.on("sendMessage", async (data) => {
    const { roomId, sender_type, message } = data;
    const receiverType = sender_type === 'user' ? 'corp' : 'user';

    try {
      const [result] = await db.query(
        'INSERT INTO chat_messages (room_id, sender_type, message) VALUES (?, ?, ?)',
        [roomId, sender_type, message]
      );
      const messageId = result.insertId;

      // ✅ 상대가 온라인이면 실시간 읽음 처리
      const [[receiverStatus]] = await db.query(`
        SELECT is_online FROM chat_room_status
        WHERE room_id = ? AND user_type = ?
      `, [roomId, receiverType]);

      if (receiverStatus?.is_online) {
        await db.query(
          `UPDATE chat_messages SET is_read = 1 WHERE id = ?`,
          [messageId]
        );
      }

      const fullMessage = {
        room_id: roomId,
        sender_type,
        message,
        message_id: messageId,
        read: receiverStatus?.is_online ? 1 : 0,
      };

      io.to(roomId).emit("receiveMessage", fullMessage);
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


// 라우터 마운트 시점에 로그 추가

console.log("[DEBUG] 실제 S3_BUCKET_NAME:", process.env.S3_BUCKET_NAME);
console.log("[DEBUG] OCR URL 존재 여부:", !!(process.env.NCP_INVOKE_URL && process.env.NCP_INVOKE_URL.trim()));
console.log("[DEBUG] OCR SECRET 존재 여부:", !!(process.env.NCP_OCR_SECRET && process.env.NCP_OCR_SECRET.trim()));




app.use("/location", locationRoutes);
console.log("[DEBUG] /api/location 라우트 마운트 완료.");

app.use("/api/postcode", postcodeRoutes);
console.log("[DEBUG] /api/postcode 라우트 마운트 완료.");

app.use("/api/check-business-number", businessRoutes);
console.log("[DEBUG] /api/check-business-number 라우트 마운트 완료.");

app.use("/login", loginRoutes); // login.js에서 정의한 라우트 사용
console.log("[DEBUG] /login 라우트 마운트 완료.");

app.use("/login_corp", loginCorpRoutes); // login.js에서 정의한 라우트 사용
console.log("[DEBUG] /login_corp 라우트 마운트 완료.");

app.use("/user", registerUserRoutes); // 회원 데이터 저장 라우트 연결 기존 register 였음
console.log("[DEBUG] /user 라우트 마운트 완료.");

app.use("/company", registerCompanyRoutes); // 회원 데이터 저장 라우트 연결
console.log("[DEBUG] /company 라우트 마운트 완료.");

app.use("/user_career_input0", userCareerInput0Routes); // 라우트 연결 수정
console.log("[DEBUG] /user_career_input0 라우트 마운트 완료.");

app.use("/user_career_input1", userCareerInput1Routes); // 라우트 연결 수정
console.log("[DEBUG] /user_career_input1 라우트 마운트 완료.");

app.use("/user_career_input2", userCareerInput2Routes);
console.log("[DEBUG] /user_career_input2 라우트 마운트 완료.");

app.use("/user_career_input3", userCareerInput3Routes);
console.log("[DEBUG] /user_career_input3 라우트 마운트 완료.");

app.use("/user_career_input4", userCareerInput4Routes);
console.log("[DEBUG] /user_career_input4 라우트 마운트 완료.");

app.use("/user-data", dataRoutes);  // /user-data로 등록
console.log("[DEBUG] /user-data 라우트 마운트 완료.");

app.use("/corp_career_input0", corpCareerInput0Routes);
console.log("[DEBUG] /corp_career_input0 라우트 마운트 완료.");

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

app.use("/corp-data", dataCorpRoutes);  // /user-data로 등록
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

app.use("/InquireUser", userInquiryRoutes);
console.log("[DEBUG] /InquireUser 라우트 마운트 완료.");

app.use("/InquireCorp", corpInquiryRoutes);
console.log("[DEBUG] /InquireCorp 라우트 마운트 완료.");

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

app.use('/hrm/employees', hrmEmployees);  // ✅ 반드시 필요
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

app.use('/ping', pingRouter );
console.log("[DEBUG] /ping 라우트 마운트 완료.");

app.use('/purchase', purchaseRouter);
console.log("[DEBUG] /purchase 라우트 마운트 완료.");

app.use('/update_user', updateuserRouter);
console.log("[DEBUG] /update_user 라우트 마운트 완료.");

app.use('/update_corp', updatecorpRouter);
console.log("[DEBUG] /update_corp 라우트 마운트 완료.");

app.use('/chat', chatAcceptRoutes);
console.log("[DEBUG] /chat 라우트 마운트 완료.");

app.use('/chat_rooms', chatRoomRoutes);
console.log("[DEBUG] /chat_rooms 라우트 마운트 완료.");

app.use('/notifications', notificationRoutes);
console.log("[DEBUG] /notifications 라우트 마운트 완료.");

app.use('/in_app_setting', inAppSettingRoutes);          // ✅ 하단에 등록
console.log("[DEBUG] /in_app_setting 라우트 마운트 완료.");

app.use('/fcm_token', fcmTokenRoutes);         // 하단에 등록
console.log("[DEBUG] /fcm_token 라우트 마운트 완료.");

app.use('/chat', chatRoutes); // ✅ 이 줄이 누락되었을 가능성
console.log("[DEBUG] /chat 라우트 마운트 완료.");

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

app.use('/questions', Questions);
console.log("[DEBUG] /questions 라우트 마운트 완료.");

app.use('/ai', Ai);
console.log("[DEBUG] /ai 라우트 마운트 완료.");

app.use('/cardhide', CardHide);
console.log("[DEBUG] /cardhide 라우트 마운트 완료.");

// ⬇️ 추가 (Flutter가 GET /app/overlay-ad 호출)
app.use('/post-ads', overlayAdsRouter);
console.log("[DEBUG] /post-ads 라우트 마운트 완료.");

app.use('/map', Map);
console.log("[DEBUG] /map 라우트 마운트 완료.");

app.use('/ocr', ocrRouter); // ✅ POST /ocr/infer
console.log("[DEBUG] /ocr 라우트 마운트 완료.");

app.use('/alarm_settings', Alarm_Setting); 
console.log("[DEBUG] /alarm_settings 라우트 마운트 완료.");

// 기본 라우트
app.get("/", (req, res) => {
    res.send("Node.js 서버가 정상적으로 작동하고 있습니다.");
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
  console.log(`[DEBUG] WebSocket 포함 서버가 http://15.165.253.125:${PORT} 에서 실행 중입니다.`);
});
