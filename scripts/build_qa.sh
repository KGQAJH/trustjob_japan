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

# 빌드 실패 시에도 앱 이름 복구
trap restore_app_name EXIT

# ===========================================
# 앱 이름을 QA로 변경
# ===========================================
change_app_name_to_qa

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
echo "=========================================="
