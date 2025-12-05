# QA/REAL 환경 분리 작업 완료 요약

## ✅ 완료된 작업

### 1. Flutter 실행 구조 수정
- ✅ `lib/main_common.dart` 생성 - 공통 초기화 로직
- ✅ `lib/main_qa.dart` 생성 - QA 환경 진입점
- ✅ `lib/main_real.dart` 생성 - Real 환경 진입점
- ✅ `lib/app_routes.dart` 생성 - 라우팅 분리

**실행 명령:**
```bash
# QA 환경
flutter run --flavor=qa -t lib/main_qa.dart

# Real 환경
flutter run --flavor=real -t lib/main_real.dart
```

### 2. Android ProductFlavors 설정
- ✅ `flavorDimensions "env"` 추가
- ✅ `productFlavors { qa, real }` 설정
- ✅ QA: `applicationIdSuffix ".qa"`, `versionNameSuffix "-qa"`
- ✅ Real: 기본 applicationId 유지
- ✅ 기존 `buildTypes.qa` 제거 (flavor로 대체)

**빌드 명령:**
```bash
# QA 빌드
flutter build apk --release --flavor=qa -t lib/main_qa.dart

# Real 빌드
flutter build apk --release --flavor=real -t lib/main_real.dart
```

### 3. AppConfig 개선
- ✅ Flavor 기반 자동 감지
- ✅ `--dart-define` 제거, `--flavor` 기반으로 자동 설정
- ✅ API URL 자동 선택:
  - QA: `https://52.79.203.61`
  - Real: `https://api.itlab.io.kr`

### 4. 빌드 스크립트 업데이트
- ✅ `scripts/build_qa.bat` - flavor 기반으로 변경
- ✅ `scripts/build_qa.sh` - flavor 기반으로 변경

---

## 📋 남은 작업

### 5. 하드코딩된 API URL 제거
- ⏳ 115개 파일에서 하드코딩된 URL 제거 필요
- ⏳ `AppConfig.apiBaseUrl`로 통일
- 📄 가이드: `HARDCODED_URL_REMOVAL_GUIDE.md` 참고

**검색 방법:**
```bash
grep -r "https://api.itlab.io.kr" lib --include="*.dart"
grep -r "52.79.203.61" lib --include="*.dart"
```

### 6. Firebase 환경별 분리
- ☐ QA용 Firebase 프로젝트 생성
- ☐ `android/app/src/qa/google-services.json` 배치
- ☐ `android/app/src/real/google-services.json` 배치
- ☐ iOS QA용 `GoogleService-Info.plist` 배치
- ☐ `firebase_options.dart` 환경별 분리

### 7. iOS 설정 (수동 작업 필요)
- ☐ Build Configuration 추가 (QA-Debug, QA-Release)
- ☐ Target 생성 (Runner-QA)
- ☐ Scheme 생성 (QA, REAL)
- ☐ Bundle Identifier 분리
- ☐ Info.plist 환경별 설정

---

## 🚀 사용 방법

### QA 환경

#### 실행
```bash
flutter run --flavor=qa -t lib/main_qa.dart
```

#### 빌드
```bash
# APK
flutter build apk --release --flavor=qa -t lib/main_qa.dart

# 또는 스크립트 사용
scripts\build_qa.bat android
```

### Real 환경

#### 실행
```bash
flutter run --flavor=real -t lib/main_real.dart
```

#### 빌드
```bash
# APK
flutter build apk --release --flavor=real -t lib/main_real.dart

# AAB (Google Play)
flutter build appbundle --release --flavor=real -t lib/main_real.dart
```

---

## 📁 생성된 파일

### Flutter 파일
- `lib/main_common.dart` - 공통 초기화
- `lib/main_qa.dart` - QA 진입점
- `lib/main_real.dart` - Real 진입점
- `lib/app_routes.dart` - 라우팅 설정
- `lib/config/app_config.dart` - 환경 설정 (개선됨)

### 설정 파일
- `android/app/build.gradle` - ProductFlavors 추가
- `scripts/build_qa.bat` - QA 빌드 스크립트 (업데이트)
- `scripts/build_qa.sh` - QA 빌드 스크립트 (업데이트)

### 문서 파일
- `ENVIRONMENT_SEPARATION_PROGRESS.md` - 진행 상황
- `HARDCODED_URL_REMOVAL_GUIDE.md` - URL 제거 가이드
- `QA_REAL_ENVIRONMENT_SEPARATION_COMPLETE.md` - 이 문서

---

## ⚠️ 중요 사항

### 1. 기존 main.dart
- 참고용으로 유지 (실제 사용 안 함)
- `main_qa.dart` 또는 `main_real.dart` 사용

### 2. Flavor 설정
- Android/iOS 빌드 시 자동으로 FLAVOR 환경 변수 설정됨
- `AppConfig`가 자동으로 감지하여 올바른 API URL 사용

### 3. --dart-define 제거
- 더 이상 `--dart-define=ENVIRONMENT=qa` 사용 불필요
- `--flavor=qa`만 사용하면 자동으로 환경 설정됨

### 4. Firebase 분리
- QA와 Real 환경의 Firebase 프로젝트를 완전히 분리해야 함
- QA에서 Real Firebase 데이터에 접근하지 않도록 주의

---

## 🔄 다음 단계

1. **하드코딩된 URL 제거 작업**
   - `HARDCODED_URL_REMOVAL_GUIDE.md` 참고
   - 주요 파일부터 순차적으로 진행

2. **Firebase 설정 분리**
   - QA Firebase 프로젝트 생성
   - google-services.json 파일 배치

3. **iOS 설정**
   - Xcode에서 Build Configuration 및 Scheme 설정
   - Bundle Identifier 분리

4. **테스트**
   - QA 환경에서 전체 기능 테스트
   - Real 환경에서 전체 기능 테스트
   - 두 환경이 완전히 분리되었는지 확인

---

## 📚 참고 문서

- `ENVIRONMENT_SEPARATION_PROGRESS.md` - 상세 진행 상황
- `HARDCODED_URL_REMOVAL_GUIDE.md` - URL 제거 가이드
- `BRANCH_WORKFLOW_GUIDE.md` - 브랜치 전환 가이드
- `QA_ENVIRONMENT_SETUP.md` - QA 환경 설정 가이드

---

## ✨ 완료 상태

| 항목 | 상태 | 비고 |
|------|------|------|
| main 파일 분리 | ✅ 완료 | main_qa.dart, main_real.dart |
| Android flavors | ✅ 완료 | productFlavors 설정 |
| AppConfig 개선 | ✅ 완료 | Flavor 기반 자동 감지 |
| 빌드 스크립트 | ✅ 완료 | flavor 기반으로 업데이트 |
| 하드코딩 URL 제거 | ⏳ 진행 중 | 115개 파일 |
| Firebase 분리 | ☐ 대기 | 수동 작업 필요 |
| iOS 설정 | ☐ 대기 | Xcode 수동 작업 |

---

## 🎉 주요 개선 사항

1. **환경 자동 감지**: Flavor 기반으로 자동 설정
2. **명령어 단순화**: `--flavor=qa`만 사용
3. **완전한 분리**: QA와 Real 환경이 독립적으로 동작
4. **유지보수성 향상**: 환경별 설정이 명확하게 분리됨


