# 빠른 참조 가이드

## 🔄 브랜치 전환

```bash
# 현재 브랜치 확인
git branch --show-current

# 브랜치 전환
git checkout main  # Production
git checkout qa    # QA
```

## 📦 QA → Real(main) 전환

```bash
# 1. qa에서 작업 완료 및 푸시
git add .
git commit -m "작업 내용"
git push origin qa

# 2. main으로 전환 및 병합
git checkout main
git pull origin main
git merge qa
git push origin main
```

## 📦 Real(main) → QA 전환

```bash
# 1. main에서 작업 완료 및 푸시
git add .
git commit -m "작업 내용"
git push origin main

# 2. qa로 전환 및 병합
git checkout qa
git pull origin qa
git merge main
git push origin qa
```

## 🏗️ 빌드 명령어

### Production 빌드
```bash
# Android APK (Windows PowerShell - 한 줄로)
flutter build apk --release --dart-define=ENVIRONMENT=prod --dart-define=API_BASE_URL=https://api.itlab.io.kr

# Linux/Mac (여러 줄)
flutter build apk --release \
  --dart-define=ENVIRONMENT=prod \
  --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

### QA 빌드
```bash
# Android APK (스크립트 사용 - 권장)
scripts\build_qa.bat android

# Windows PowerShell (한 줄로)
flutter build apk --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61

# Linux/Mac (여러 줄)
flutter build apk --release \
  --dart-define=ENVIRONMENT=qa \
  --dart-define=API_BASE_URL=https://52.79.203.61
```

## 🚀 실행 명령어

### Production 실행
```bash
# Windows PowerShell (한 줄로)
flutter run --release --dart-define=ENVIRONMENT=prod --dart-define=API_BASE_URL=https://api.itlab.io.kr

# Linux/Mac (여러 줄)
flutter run --release \
  --dart-define=ENVIRONMENT=prod \
  --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

### QA 실행
```bash
# Windows PowerShell (한 줄로)
flutter run --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61

# Linux/Mac (여러 줄)
flutter run --release \
  --dart-define=ENVIRONMENT=qa \
  --dart-define=API_BASE_URL=https://52.79.203.61
```

## 📋 공통 명령어

```bash
# 의존성 설치 (브랜치 무관)
flutter pub get

# 클린 빌드 (문제 발생 시)
flutter clean
flutter pub get

# 현재 상태 확인
git status
```

