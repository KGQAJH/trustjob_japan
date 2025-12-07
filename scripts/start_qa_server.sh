#!/bin/bash

# ===========================================
# TrustJob QA 서버 시작 스크립트
# ===========================================

cd "$(dirname "$0")/../backend"

echo "=========================================="
echo "TrustJob QA 서버 시작"
echo "=========================================="

# .env.qa 파일 확인
if [ ! -f ".env.qa" ]; then
    echo "오류: .env.qa 파일이 없습니다."
    echo ".env.qa 파일을 생성하고 QA 환경 설정을 완료하세요."
    exit 1
fi

# .env.qa를 .env로 복사하여 사용 (백업 후)
if [ -f ".env" ]; then
    cp .env .env.backup
    echo "기존 .env를 .env.backup으로 백업했습니다."
fi

cp .env.qa .env
echo ".env.qa를 .env로 복사했습니다."

# PM2로 서버 시작
echo ""
echo "PM2로 QA 서버 시작 중..."
pm2 start app.js --name "trustjob-qa" --env qa

echo ""
echo "=========================================="
echo "QA 서버가 시작되었습니다."
echo "pm2 logs trustjob-qa 로 로그를 확인하세요."
echo "=========================================="
