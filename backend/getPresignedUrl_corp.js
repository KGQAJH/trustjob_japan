const AWS = require("aws-sdk");

const {
  AWS_ACCESS_KEY_ID,
  AWS_SECRET_ACCESS_KEY,
  AWS_REGION,
  S3_BUCKET_NAME, // trustjob-user-image 버킷 (기업 이미지도 여기에 저장됨)
} = process.env;

const s3 = new AWS.S3({
  accessKeyId: AWS_ACCESS_KEY_ID,
  secretAccessKey: AWS_SECRET_ACCESS_KEY,
  region: AWS_REGION,
});

// Presigned URL 생성 함수
function getPresignedUrl_corp(s3Key) {
  if (!s3Key) {
    console.error("PresignedUrl: s3Key가 없음");
    return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg";
  }
  try {
    const params = {
      Bucket: S3_BUCKET_NAME, // trustjob-user-image 버킷 사용
      Key: s3Key,
      Expires: 3600, // 1시간 유효
    };
    // AWS SDK의 getSignedUrl 메서드 사용
    const signedUrl = s3.getSignedUrl("getObject", params);
    console.log(`[DEBUG] getPresignedUrl_corp -> ${signedUrl}`);
    return signedUrl;
  } catch (e) {
    console.error("[ERROR] presigned url 생성 실패:", e);
    return "https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg";
  }
}

module.exports = { getPresignedUrl_corp };
