const cron = require('node-cron');
const axios = require('axios');

// 매일 새벽 00시
cron.schedule('0 0 * * *', async () => {
  console.log('[스케줄 실행] 채팅방 자동 퇴장 시작...');

  try {
    const res = await axios.post('http://localhost:3000/chat_cleanup/auto-exit');
    console.log('[성공] 퇴장 결과:', res.data);
  } catch (err) {
    console.error('[오류] 자동 퇴장 실패:', err.message);
  }
});
