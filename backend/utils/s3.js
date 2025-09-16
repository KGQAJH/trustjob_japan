// lib/s3.js
const AWS = require("aws-sdk");

const {
  AWS_ACCESS_KEY_ID,
  AWS_SECRET_ACCESS_KEY,
  AWS_REGION,
  S3_BUCKET_NAME3, // 기본 버킷
} = process.env;

// 환경변수 검증 (앱 시작시 바로 알림)
if (!AWS_ACCESS_KEY_ID || !AWS_SECRET_ACCESS_KEY || !AWS_REGION || !S3_BUCKET_NAME3) {
  throw new Error("[lib/s3] Missing AWS env. Check AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY / AWS_REGION / S3_BUCKET_NAME3");
}

const s3 = new AWS.S3({
  accessKeyId: AWS_ACCESS_KEY_ID,
  secretAccessKey: AWS_SECRET_ACCESS_KEY,
  region: AWS_REGION,
});

// 업로드 (Buffer/String/Stream 지원)
async function uploadBufferToS3(buffer, key, contentType = "application/octet-stream", bucket = S3_BUCKET_NAME3) {
  const { Location } = await s3.upload({
    Bucket: bucket,
    Key: key,
    Body: buffer,
    ContentType: contentType,
    ACL: "private", // presigned로 접근
  }).promise();
  return { url: Location, key };
}

// 다운로드용 프리사인드 URL
function getPresignedUrl(key, expiresSec = 3600, bucket = S3_BUCKET_NAME3) {
  return s3.getSignedUrl("getObject", { Bucket: bucket, Key: key, Expires: expiresSec });
}

// (선택) 사업자증빙 키 생성 헬퍼
const { v4: uuidv4 } = require("uuid");
function buildProofKey(corpId = "anon", originalName = "proof.bin") {
  const ts = Date.now();
  const ext = (originalName.split(".").pop() || "bin").toLowerCase();
  const base = originalName.replace(/[^\w.\-()]/g, "_").replace(/\.[^.]+$/, "");
  return `company/proof/${corpId}/${corpId}-${ts}-${uuidv4()}-${base}-original.${ext}`;
}

module.exports = {
  s3,
  uploadBufferToS3,
  getPresignedUrl,
  buildProofKey,
};
