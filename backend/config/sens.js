const axios = require("axios");
const CryptoJS = require("crypto-js");

const { SENS_ACCESS_KEY, SENS_SECRET_KEY, SENS_SERVICE_ID, SENS_SENDER_NUMBER } = process.env;

function makeSignature(method, url, timestamp) {
  const message = `${method} ${url}\n${timestamp}\n${SENS_ACCESS_KEY}`;
  return CryptoJS.HmacSHA256(message, SENS_SECRET_KEY).toString(CryptoJS.enc.Base64);
}

async function sendSms(to, content) {
  const timestamp = Date.now().toString();
  const urlPath = `/sms/v2/services/${SENS_SERVICE_ID}/messages`;
  const signature = makeSignature("POST", urlPath, timestamp);

  const res = await axios.post(
    `https://sens.apigw.ntruss.com${urlPath}`,
    {
      type: "SMS",
      contentType: "COMM",
      countryCode: "82",
      from: SENS_SENDER_NUMBER,
      content,
      messages: [{ to }],
    },
    {
      headers: {
        "Content-Type": "application/json; charset=utf-8",
        "x-ncp-apigw-timestamp": timestamp,
        "x-ncp-iam-access-key": SENS_ACCESS_KEY,
        "x-ncp-apigw-signature-v2": signature,
      },
    }
  );
  return res.data;
}

module.exports = { sendSms };
