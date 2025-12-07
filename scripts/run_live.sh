#!/bin/bash

# ===========================================
# TrustJob Live 실행 스크립트 (시뮬레이터용)
# ===========================================

PROJECT_ROOT="$(dirname "$0")/.."
cd "$PROJECT_ROOT"

# 설정
LIVE_API_URL="https://api.itlab.io.kr"
LIVE_APP_NAME="사잇"
QA_APP_NAME="사잇QA"

echo "=========================================="
echo "TrustJob Live 실행"
echo "API: $LIVE_API_URL"
echo "앱 이름: $LIVE_APP_NAME"
echo "=========================================="

# ===========================================
# Live 설정 확인 및 복구
# ===========================================
ensure_live_settings() {
    echo "[Live 설정 확인 중...]"

    # 앱 이름이 QA로 되어있으면 Live로 복구
    sed -i '' "s/android:label=\"$QA_APP_NAME\"/android:label=\"$LIVE_APP_NAME\"/" android/app/src/main/AndroidManifest.xml
    sed -i '' "s/<string>$QA_APP_NAME<\/string>/<string>$LIVE_APP_NAME<\/string>/" ios/Runner/Info.plist
    echo "  - 앱 이름: $LIVE_APP_NAME"

    # Firebase 파일 복구 (백업이 있으면)
    if [ -f "android/app/google-services-live-backup.json" ]; then
        cp android/app/google-services-live-backup.json android/app/google-services.json
        rm android/app/google-services-live-backup.json
        echo "  - Firebase: Live로 복구됨"
    fi
    if [ -f "ios/Runner/GoogleService-Info-live-backup.plist" ]; then
        cp ios/Runner/GoogleService-Info-live-backup.plist ios/Runner/GoogleService-Info.plist
        rm ios/Runner/GoogleService-Info-live-backup.plist
    fi
    echo "  - Firebase: Live 프로젝트"
}

# Live 설정 확인
ensure_live_settings

# 실행
echo ""
echo "[Flutter 실행 중...]"
flutter run
