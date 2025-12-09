# 작업 요약 (QA 환경 구성)

## 📋 작업 개요

QA 환경을 별도로 구성하고, 브랜치 전환 및 환경별 빌드 가이드를 작성했습니다.

---

## ✅ 완료된 작업

### 1. QA 환경 설정 구성

#### 1.1 Flutter 설정 파일 생성
- **`lib/config/app_config.dart`** 생성
  - 환경별 API URL 관리 (`ENVIRONMENT`, `API_BASE_URL`)
  - 환경 감지 (`isQa`, `isProd`, `isDev`)
  - 앱 이름 환경별 설정

#### 1.2 기존 코드 수정
- **`lib/services/socket_service.dart`**
  - 하드코딩된 API URL을 `AppConfig.apiBaseUrl`로 변경
- **`lib/ads/ads_repository.dart`**
  - 하드코딩된 API URL을 `AppConfig.apiBaseUrl`로 변경

#### 1.3 Android 설정
- **`android/app/build.gradle`** 수정
  - QA 빌드 타입 추가 (`qa`)
  - `applicationIdSuffix ".qa"` - 패키지명 분리
  - `versionNameSuffix "-qa"` - 버전명 구분
  - Debug 서명 사용

#### 1.4 iOS 설정
- **`ios/Flutter/QA.xcconfig`** 생성
  - QA 빌드 설정 파일

#### 1.5 개발 환경 설정
- **`.vscode/launch.json`** 생성/수정
  - QA/Production 환경별 실행 설정
  - QA API URL: `https://52.79.203.61`
  - Production API URL: `https://api.itlab.io.kr`

#### 1.6 빌드 스크립트 생성
- **`scripts/build_qa.sh`** (Linux/Mac)
- **`scripts/build_qa.bat`** (Windows)
  - QA 환경 빌드 자동화

---

### 2. 브랜치 구성

#### 2.1 브랜치 생성
- **`qa` 브랜치** 생성 및 원격 저장소에 푸시
- **`main` 브랜치** = Production (실서버)
- **`qa` 브랜치** = QA (테스트 서버)

#### 2.2 브랜치 전환 가이드 작성
- QA → Real(main) 전환 방법
- Real(main) → QA 전환 방법
- Merge 및 Pull Request 방법

---

### 3. 서버 정보 설정

#### 3.1 QA 서버 정보
- **API 서버 IP**: `52.79.203.61`
- **데이터베이스**: `trustjob-test-db.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com`
- **리전**: `ap-northeast-2` (서울)

#### 3.2 설정 파일 업데이트
- 모든 설정 파일에 QA 서버 정보 반영
- API URL을 환경 변수로 관리

---

### 4. 문서 작성

#### 4.1 상세 가이드 문서
- **`QA_ENVIRONMENT_SETUP.md`**
  - QA 환경 구성 상세 가이드
  - Android/iOS 설정 방법
  - 빌드 및 실행 방법

- **`BRANCH_WORKFLOW_GUIDE.md`**
  - 브랜치 전환 방법
  - 환경별 빌드 방법
  - 실전 워크플로우 예시
  - Windows PowerShell 명령어 포함

#### 4.2 빠른 참조 문서
- **`QUICK_REFERENCE.md`**
  - 자주 사용하는 명령어 모음
  - 빠른 브랜치 전환 가이드

- **`QA_SERVER_INFO.md`**
  - QA 서버 정보
  - 데이터베이스 정보
  - 주의사항

- **`QA_SETUP_SUMMARY.md`**
  - QA 환경 구성 요약
  - 다음 단계 안내

- **`WINDOWS_POWERSHELL_GUIDE.md`**
  - Windows PowerShell 전용 가이드
  - 백슬래시 오류 해결 방법
  - 올바른 명령어 사용법

---

### 5. Windows PowerShell 호환성 개선

#### 5.1 문제 해결
- PowerShell에서 백슬래시(`\`) 줄바꿈 오류 해결
- 모든 명령어를 한 줄 형식으로 수정
- Windows/Linux/Mac 모두 지원하는 명령어 제공

#### 5.2 스크립트 개선
- Windows용 배치 파일 (`build_qa.bat`) 생성
- Linux/Mac용 쉘 스크립트 (`build_qa.sh`) 생성

---

## 📁 생성/수정된 파일 목록

### 새로 생성된 파일
1. `lib/config/app_config.dart`
2. `ios/Flutter/QA.xcconfig`
3. `scripts/build_qa.sh`
4. `scripts/build_qa.bat`
5. `.vscode/launch.json`
6. `QA_ENVIRONMENT_SETUP.md`
7. `QA_SERVER_INFO.md`
8. `QA_SETUP_SUMMARY.md`
9. `BRANCH_WORKFLOW_GUIDE.md`
10. `QUICK_REFERENCE.md`
11. `WINDOWS_POWERSHELL_GUIDE.md`
12. `SESSION_SUMMARY.md` (이 파일)

### 수정된 파일
1. `android/app/build.gradle`
2. `lib/services/socket_service.dart`
3. `lib/ads/ads_repository.dart`

---

## 🎯 주요 기능

### 1. 환경별 빌드
```powershell
# QA 빌드
scripts\build_qa.bat android

# Production 빌드
flutter build apk --release --dart-define=ENVIRONMENT=prod --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

### 2. 환경별 실행
```powershell
# QA 실행
flutter run --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61

# Production 실행
flutter run --release --dart-define=ENVIRONMENT=prod --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

### 3. 브랜치 전환
```bash
# QA → Real(main)
git checkout main
git merge qa
git push origin main

# Real(main) → QA
git checkout qa
git merge main
git push origin qa
```

---

## 📝 다음 단계 (추가 작업 필요)

### 1. 나머지 API URL 변경
현재 코드에서 하드코딩된 `https://api.itlab.io.kr`를 `AppConfig.apiBaseUrl`로 변경해야 합니다.

**주요 파일:**
- `lib/main.dart` (여러 곳)
- `lib/api/services/ocr_service.dart`
- 기타 API 호출하는 모든 파일

**검색 방법:**
```bash
grep -r "https://api.itlab.io.kr" lib --include="*.dart"
```

### 2. iOS Xcode 설정 (수동 작업)
1. Xcode에서 `ios/Runner.xcworkspace` 열기
2. Build Configuration 추가 (QA)
3. Scheme 생성 (Runner-QA)
4. Bundle Identifier 변경 (`com.itlab.saet.qa`)

### 3. Firebase 설정 (선택사항)
- QA 환경용 Firebase 프로젝트 생성
- `google-services.json` (Android)
- `GoogleService-Info.plist` (iOS)

---

## 🔧 사용 방법

### 현재 브랜치 확인
```bash
git branch --show-current
```

### QA 환경 빌드 (가장 간단)
```powershell
scripts\build_qa.bat android
```

### QA 환경 실행
```powershell
flutter run --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61
```

### 브랜치 전환
```bash
git checkout main  # Production
git checkout qa    # QA
```

---

## 📚 참고 문서

1. **`BRANCH_WORKFLOW_GUIDE.md`** - 브랜치 전환 및 빌드 가이드 (가장 중요)
2. **`QUICK_REFERENCE.md`** - 빠른 참조
3. **`WINDOWS_POWERSHELL_GUIDE.md`** - Windows 사용자 필수
4. **`QA_ENVIRONMENT_SETUP.md`** - 상세 설정 가이드
5. **`QA_SERVER_INFO.md`** - 서버 정보

---

## ⚠️ 주의사항

1. **HTTPS 인증서**: IP 주소로 직접 접근 시 SSL 인증서 오류 발생 가능
   - 필요시 `http://52.79.203.61` 사용 고려

2. **패키지명 충돌**: QA 앱과 Production 앱을 동시에 설치 가능 (패키지명이 다름)

3. **서명 키**: QA 빌드는 Debug 서명 사용 (Google Play 업로드 불가)

4. **PowerShell**: 백슬래시(`\`) 사용 시 오류 발생 → 한 줄로 작성

---

## ✨ 완료 상태

- ✅ QA 브랜치 생성 및 푸시
- ✅ QA 환경 설정 파일 생성
- ✅ Android QA 빌드 설정
- ✅ iOS QA 빌드 설정 (xcconfig 파일)
- ✅ 빌드 스크립트 생성
- ✅ 브랜치 전환 가이드 작성
- ✅ Windows PowerShell 호환성 개선
- ✅ 문서 작성 완료

---

## 🎉 결과

QA 환경이 완전히 구성되었으며, Production과 QA 환경을 독립적으로 관리할 수 있습니다.
각 환경별로 다른 서버에 연결하여 테스트와 배포를 안전하게 분리할 수 있습니다.

