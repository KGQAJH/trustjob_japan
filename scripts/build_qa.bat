@echo off
REM QA 환경 빌드 스크립트 (Windows)
REM 사용법: scripts\build_qa.bat [android|ios]

set PLATFORM=%1
if "%PLATFORM%"=="" set PLATFORM=android

set QA_API_URL=https://52.79.203.61

echo 🚀 QA 환경 빌드 시작...
echo Platform: %PLATFORM%
echo API URL: %QA_API_URL%

if "%PLATFORM%"=="android" (
    echo 📱 Android QA 빌드 중...
    flutter build apk --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=%QA_API_URL%
    echo ✅ Android QA 빌드 완료!
) else if "%PLATFORM%"=="ios" (
    echo 🍎 iOS QA 빌드 중...
    flutter build ios --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=%QA_API_URL%
    echo ✅ iOS QA 빌드 완료!
) else (
    echo ❌ 잘못된 플랫폼: %PLATFORM%
    echo 사용법: scripts\build_qa.bat [android^|ios]
    exit /b 1
)

