#!/bin/bash

# ===========================================
# TrustJob QA 실행 스크립트 (시뮬레이터용)
# ===========================================

PROJECT_ROOT="$(dirname "$0")/.."
cd "$PROJECT_ROOT"

# 설정
QA_API_URL="http://52.79.203.61:3000"
LIVE_APP_NAME="사잇"
QA_APP_NAME="사잇QA"

echo "=========================================="
echo "TrustJob QA 실행"
echo "API: $QA_API_URL"
echo "앱 이름: $QA_APP_NAME"
echo "=========================================="

# ===========================================
# QA 설정 적용
# ===========================================
apply_qa_settings() {
    echo "[QA 설정 적용 중...]"

    # 앱 이름 변경
    sed -i '' "s/android:label=\"$LIVE_APP_NAME\"/android:label=\"$QA_APP_NAME\"/" android/app/src/main/AndroidManifest.xml
    sed -i '' "s/<string>$LIVE_APP_NAME<\/string>/<string>$QA_APP_NAME<\/string>/" ios/Runner/Info.plist
    echo "  - 앱 이름: $QA_APP_NAME"

    # Firebase 파일 교체
    cp android/app/google-services.json android/app/google-services-live-backup.json 2>/dev/null
    cp ios/Runner/GoogleService-Info.plist ios/Runner/GoogleService-Info-live-backup.plist 2>/dev/null
    cp android/app/google-services-qa.json android/app/google-services.json
    cp ios/Runner/GoogleService-Info-QA.plist ios/Runner/GoogleService-Info.plist
    echo "  - Firebase: QA 프로젝트"
}

# ===========================================
# Live 설정 복구
# ===========================================
restore_live_settings() {
    echo ""
    echo "[Live 설정 복구 중...]"

    # 앱 이름 복구
    sed -i '' "s/android:label=\"$QA_APP_NAME\"/android:label=\"$LIVE_APP_NAME\"/" android/app/src/main/AndroidManifest.xml
    sed -i '' "s/<string>$QA_APP_NAME<\/string>/<string>$LIVE_APP_NAME<\/string>/" ios/Runner/Info.plist
    echo "  - 앱 이름: $LIVE_APP_NAME"

    # Firebase 파일 복구
    if [ -f "android/app/google-services-live-backup.json" ]; then
        cp android/app/google-services-live-backup.json android/app/google-services.json
        rm android/app/google-services-live-backup.json
    fi
    if [ -f "ios/Runner/GoogleService-Info-live-backup.plist" ]; then
        cp ios/Runner/GoogleService-Info-live-backup.plist ios/Runner/GoogleService-Info.plist
        rm ios/Runner/GoogleService-Info-live-backup.plist
    fi
    echo "  - Firebase: Live 프로젝트"
    echo "[복구 완료]"
}

# 종료 시 자동 복구
trap restore_live_settings EXIT

# QA 설정 적용
apply_qa_settings

# 실행
echo ""
echo "[Flutter 실행 중...]"
flutter run \
    --dart-define=API_BASE_URL=$QA_API_URL \
    --dart-define=ENVIRONMENT=qa
