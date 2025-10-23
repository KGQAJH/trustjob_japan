const axios = require("axios");
const CryptoJS = require("crypto-js");

const { SENS_ACCESS_KEY, SENS_SECRET_KEY, SENS_SERVICE_ID, SENS_SENDER_NUMBER } = process.env;

function makeSignature(method, url, timestamp) {
  const message = `${method} ${url}\n${timestamp}\n${SENS_ACCESS_KEY}`;
  return CryptoJS.HmacSHA256(message, SENS_SECRET_KEY).toString(CryptoJS.enc.Base64);
}

async function sendSms(to, content) {
  console.log('📱 [SENS] SMS 발송 시작');
  console.log('📱 [SENS] 수신번호:', to);
  console.log('📱 [SENS] 발신번호:', SENS_SENDER_NUMBER);
  console.log('📱 [SENS] 메시지:', content);
  console.log('📱 [SENS] SERVICE_ID:', SENS_SERVICE_ID);
  console.log('📱 [SENS] ACCESS_KEY:', SENS_ACCESS_KEY ? `${SENS_ACCESS_KEY.substring(0, 10)}...` : 'undefined');

  const timestamp = Date.now().toString();
  const urlPath = `/sms/v2/services/${SENS_SERVICE_ID}/messages`;
  const signature = makeSignature("POST", urlPath, timestamp);

  console.log('📱 [SENS] Timestamp:', timestamp);
  console.log('📱 [SENS] URL Path:', urlPath);
  console.log('📱 [SENS] Signature:', signature.substring(0, 20) + '...');

  const requestBody = {
    type: "SMS",
    contentType: "COMM",
    countryCode: "82",
    from: SENS_SENDER_NUMBER,
    content,
    messages: [{ to }],
  };

  console.log('📱 [SENS] Request Body:', JSON.stringify(requestBody, null, 2));

  try {
    const res = await axios.post(
      `https://sens.apigw.ntruss.com${urlPath}`,
      requestBody,
      {
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          "x-ncp-apigw-timestamp": timestamp,
          "x-ncp-iam-access-key": SENS_ACCESS_KEY,
          "x-ncp-apigw-signature-v2": signature,
        },
      }
    );
    console.log('✅ [SENS] SMS 발송 성공:', res.data);
    return res.data;
  } catch (error) {
    console.error('❌ [SENS] SMS 발송 실패');
    console.error('❌ [SENS] Error Status:', error.response?.status);
    console.error('❌ [SENS] Error Data:', JSON.stringify(error.response?.data, null, 2));
    console.error('❌ [SENS] Error Message:', error.message);
    throw error;
  }
}

module.exports = { sendSms };
