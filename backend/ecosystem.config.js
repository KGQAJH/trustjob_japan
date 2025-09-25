module.exports = {
  apps: [
    {
      name: "trustjob-server", // 메인 서버
      script: "app.js", // 메인 서버 파일
      cwd: "/home/ubuntu/trustjob_server", // 작업 디렉토리
      instances: 1, // 단일 인스턴스 실행
      exec_mode: "fork", // 포크 모드
      autorestart: true,
      watch: false,
      max_memory_restart: "1G",
      env: {
        NODE_ENV: "development",
        PORT: 3000,
        AWS_ACCESS_KEY_ID: "AKIA4GNBQD42DXJY3UH2",
        AWS_SECRET_ACCESS_KEY: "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",
        AWS_REGION: "ap-northeast-2",
        S3_BUCKET_NAME: "trustjob-user-image",
        S3_BUCKET_NAME2: "trustjob-user-file",
        S3_BUCKET_NAME3: "trustjob-company-image",
        // ✅ OpenAI 키는 서버 환경변수로만 보관
        OPENAI_API_KEY: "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",
        // ✅ NCP 환경변수들 추가
        NCP_KEY_ID: "dh0dodl8y9",
        NCP_KEY: "7c1PwaiFX0InFofYRurugyteIb9qt0v6jvv3BZBm",
        NCP_OCR_SECRET: "TWh0bkdSY2tvcG5FbmJoUWp3S3NVUG9YT3JJV0tnZ3o=",
        NCP_INVOKE_URL: "https://ak61j0jeqg.apigw.ntruss.com/custom/v1/45938/623fd44d1c449f8ddcc24d53f511cdbde99de87c7ea32a4684a557edec490537/infer",
        NCP_TEMPLATE_ID: "38942",

                // ✅ NCP SMS (추가)
        SENS_ACCESS_KEY: "ncp_iam_BPAMKR24mqUHFSXKDXTB",
        SENS_SECRET_KEY: "ncp_iam_BPKMKR7Brlee8gLSVvOMMAwieJvQIV70fJ",
        SENS_SERVICE_ID: "ncp:sms:kr:358585259023:saeet", // 콘솔에 나온 서비스 ID
        SENS_SENDER_NUMBER: "01012345678", // SENS에 등록/승인된 발신번호
      },
      env_production: {
        NODE_ENV: "production",
        PORT: 3000,
        AWS_ACCESS_KEY_ID: "AKIA4GNBQD42DXJY3UH2",
        AWS_SECRET_ACCESS_KEY: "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",
        AWS_REGION: "ap-northeast-2",
        S3_BUCKET_NAME: "trustjob-user-image",
        S3_BUCKET_NAME2: "trustjob-user-file",
        S3_BUCKET_NAME3: "trustjob-company-image",
        // ✅ OpenAI 키는 서버 환경변수로만 보관
        OPENAI_API_KEY: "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",
        // ✅ NCP 환경변수들 추가
        NCP_KEY_ID: "dh0dodl8y9",
        NCP_KEY: "7c1PwaiFX0InFofYRurugyteIb9qt0v6jvv3BZBm",
        NCP_OCR_SECRET: "TWh0bkdSY2tvcG5FbmJoUWp3S3NVUG9YT3JJV0tnZ3o=",
        NCP_INVOKE_URL: "https://ak61j0jeqg.apigw.ntruss.com/custom/v1/45938/623fd44d1c449f8ddcc24d53f511cdbde99de87c7ea32a4684a557edec490537/infer",
        NCP_TEMPLATE_ID: "38942",

                // ✅ NCP SMS (추가)
        SENS_ACCESS_KEY: "ncp_iam_BPAMKR24mqUHFSXKDXTB",
        SENS_SECRET_KEY: "ncp_iam_BPKMKR7Brlee8gLSVvOMMAwieJvQIV70fJ",
        SENS_SERVICE_ID: "ncp:sms:kr:358585259023:saeet", // 콘솔에 나온 서비스 ID
        SENS_SENDER_NUMBER: "01012345678", // SENS에 등록/승인된 발신번호
      },
    },
  ],
};