#!/bin/bash

# QA 환경 빌드 스크립트
# 사용법: ./scripts/build_qa.sh [android|ios]

PLATFORM=${1:-android}
QA_API_URL="https://52.79.203.61"  # QA 서버 IP: 52.79.203.61

echo "🚀 QA 환경 빌드 시작..."
echo "Platform: $PLATFORM"
echo "API URL: $QA_API_URL"

if [ "$PLATFORM" = "android" ]; then
    echo "📱 Android QA 빌드 중..."
    flutter build apk --release \
        --dart-define=ENVIRONMENT=qa \
        --dart-define=API_BASE_URL=$QA_API_URL
    echo "✅ Android QA 빌드 완료!"
elif [ "$PLATFORM" = "ios" ]; then
    echo "🍎 iOS QA 빌드 중..."
    flutter build ios --release \
        --dart-define=ENVIRONMENT=qa \
        --dart-define=API_BASE_URL=$QA_API_URL
    echo "✅ iOS QA 빌드 완료!"
else
    echo "❌ 잘못된 플랫폼: $PLATFORM"
    echo "사용법: ./scripts/build_qa.sh [android|ios]"
    exit 1
fi

