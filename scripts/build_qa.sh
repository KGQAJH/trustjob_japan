#!/bin/bash

# ===========================================
# TrustJob QA 빌드 스크립트
# ===========================================

# 프로젝트 루트 경로
PROJECT_ROOT="$(dirname "$0")/.."
cd "$PROJECT_ROOT"

# QA 환경 변수 설정
QA_API_URL="http://52.79.203.61:3000"
ENVIRONMENT="qa"

# 앱 이름 설정
LIVE_APP_NAME="사잇"
QA_APP_NAME="사잇QA"

echo "=========================================="
echo "TrustJob QA 빌드 시작"
echo "API URL: $QA_API_URL"
echo "앱 이름: $QA_APP_NAME"
echo "=========================================="

# 빌드 타입 확인 (android/ios/both)
BUILD_TYPE=${1:-"both"}

# Flutter 빌드 옵션
DART_DEFINES="--dart-define=API_BASE_URL=$QA_API_URL --dart-define=ENVIRONMENT=$ENVIRONMENT"

# ===========================================
# 앱 이름 변경 함수
# ===========================================
change_app_name_to_qa() {
    echo "[앱 이름 변경: $LIVE_APP_NAME -> $QA_APP_NAME]"

    # Android
    sed -i '' "s/android:label=\"$LIVE_APP_NAME\"/android:label=\"$QA_APP_NAME\"/" android/app/src/main/AndroidManifest.xml

    # iOS
    sed -i '' "s/<string>$LIVE_APP_NAME<\/string>/<string>$QA_APP_NAME<\/string>/" ios/Runner/Info.plist
}

restore_app_name() {
    echo "[앱 이름 복구: $QA_APP_NAME -> $LIVE_APP_NAME]"

    # Android
    sed -i '' "s/android:label=\"$QA_APP_NAME\"/android:label=\"$LIVE_APP_NAME\"/" android/app/src/main/AndroidManifest.xml

    # iOS
    sed -i '' "s/<string>$QA_APP_NAME<\/string>/<string>$LIVE_APP_NAME<\/string>/" ios/Runner/Info.plist
}

# ===========================================
# Firebase 설정 파일 교체 함수
# ===========================================
switch_firebase_to_qa() {
    echo "[Firebase 설정 파일을 QA용으로 교체]"

    # Android - google-services.json 백업 및 교체
    if [ -f "android/app/google-services.json" ]; then
        cp android/app/google-services.json android/app/google-services-live-backup.json
    fi
    cp android/app/google-services-qa.json android/app/google-services.json
    echo "  - Android: google-services-qa.json 적용"

    # iOS - GoogleService-Info.plist 백업 및 교체
    if [ -f "ios/Runner/GoogleService-Info.plist" ]; then
        cp ios/Runner/GoogleService-Info.plist ios/Runner/GoogleService-Info-live-backup.plist
    fi
    cp ios/Runner/GoogleService-Info-QA.plist ios/Runner/GoogleService-Info.plist
    echo "  - iOS: GoogleService-Info-QA.plist 적용"
}

restore_firebase_to_live() {
    echo "[Firebase 설정 파일을 Live용으로 복구]"

    # Android
    if [ -f "android/app/google-services-live-backup.json" ]; then
        cp android/app/google-services-live-backup.json android/app/google-services.json
        rm android/app/google-services-live-backup.json
        echo "  - Android: google-services.json 복구"
    fi

    # iOS
    if [ -f "ios/Runner/GoogleService-Info-live-backup.plist" ]; then
        cp ios/Runner/GoogleService-Info-live-backup.plist ios/Runner/GoogleService-Info.plist
        rm ios/Runner/GoogleService-Info-live-backup.plist
        echo "  - iOS: GoogleService-Info.plist 복구"
    fi
}

# ===========================================
# 종료 시 모두 복구 (성공/실패 모두)
# ===========================================
cleanup() {
    restore_app_name
    restore_firebase_to_live
}
trap cleanup EXIT

# ===========================================
# QA 설정 적용
# ===========================================
change_app_name_to_qa
switch_firebase_to_qa

# ===========================================
# 빌드 실행
# ===========================================
if [ "$BUILD_TYPE" == "android" ] || [ "$BUILD_TYPE" == "both" ]; then
    echo ""
    echo "[Android APK 빌드 중...]"
    flutter build apk --release $DART_DEFINES

    if [ $? -eq 0 ]; then
        echo "Android APK 빌드 완료: build/app/outputs/flutter-apk/app-release.apk"
    else
        echo "Android 빌드 실패!"
        exit 1
    fi
fi

if [ "$BUILD_TYPE" == "ios" ] || [ "$BUILD_TYPE" == "both" ]; then
    echo ""
    echo "[iOS 빌드 중...]"
    flutter build ios --release $DART_DEFINES

    if [ $? -eq 0 ]; then
        echo "iOS 빌드 완료"
    else
        echo "iOS 빌드 실패!"
        exit 1
    fi
fi

echo ""
echo "=========================================="
echo "QA 빌드 완료!"
echo "앱 이름: $QA_APP_NAME"
echo "API: $QA_API_URL"
echo "Firebase: QA 프로젝트 (sa-eet-qa)"
echo "=========================================="
