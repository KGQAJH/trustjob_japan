// SMS 테스트 스크립트
require('dotenv').config();
const { sendSms } = require('./config/sens');

async function testSMS() {
  const testPhoneNumber = '01032128229';
  const testMessage = '[TrustJob 테스트] SMS 발송 테스트입니다. 정상적으로 수신되었습니다.';

  console.log('📱 SMS 전송 시작...');
  console.log(`수신번호: ${testPhoneNumber}`);
  console.log(`발신번호: ${process.env.SENS_SENDER_NUMBER}`);
  console.log(`서비스 ID: ${process.env.SENS_SERVICE_ID}`);
  console.log(`ACCESS KEY: ${process.env.SENS_ACCESS_KEY}`);
  console.log(`메시지: ${testMessage}`);
  console.log('---');

  try {
    const result = await sendSms(testPhoneNumber, testMessage);
    console.log('✅ SMS 전송 성공!');
    console.log('응답 데이터:', JSON.stringify(result, null, 2));
  } catch (error) {
    console.error('❌ SMS 전송 실패!');
    if (error.response) {
      console.error('상태 코드:', error.response.status);
      console.error('에러 데이터:', error.response.data);
    } else {
      console.error('에러 메시지:', error.message);
    }
  }
}

testSMS();
