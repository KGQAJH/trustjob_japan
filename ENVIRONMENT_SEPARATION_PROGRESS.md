# QA/REAL 환경 분리 작업 진행 상황

## ✅ 완료된 작업

### 1. AppConfig 개선
- ✅ Flavor 기반 자동 감지로 변경
- ✅ `--dart-define` 제거, `--flavor` 기반으로 자동 설정
- ✅ API URL 자동 선택 (QA: 52.79.203.61, Real: api.itlab.io.kr)

### 2. Main 파일 분리
- ✅ `lib/main_common.dart` 생성 (공통 초기화 로직)
- ✅ `lib/main_qa.dart` 생성 (QA 환경 진입점)
- ✅ `lib/main_real.dart` 생성 (Real 환경 진입점)
- ✅ `lib/app_routes.dart` 생성 (라우팅 분리)

### 3. Android ProductFlavors 설정
- ✅ `flavorDimensions "env"` 추가
- ✅ `productFlavors { qa, real }` 설정
- ✅ QA: `applicationIdSuffix ".qa"`, `versionNameSuffix "-qa"`
- ✅ Real: 기본 applicationId 유지
- ✅ 기존 `buildTypes.qa` 제거 (flavor로 대체)

### 4. 빌드 스크립트 업데이트
- ✅ `scripts/build_qa.bat` - flavor 기반으로 변경
- ✅ `scripts/build_qa.sh` - flavor 기반으로 변경

---

## 🔄 진행 중인 작업

### 5. 하드코딩된 API URL 제거
- ⏳ 115개 파일에서 하드코딩된 URL 제거 필요
- ⏳ `AppConfig.apiBaseUrl`로 통일

**주요 파일:**
- `lib/main.dart` (기존 파일, 참고용으로 유지)
- `lib/main_common.dart` (일부 수정 완료)
- 기타 113개 파일

---

## 📋 남은 작업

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

### 8. 빌드 명령어 표준화
- ☐ VS Code launch.json 업데이트
- ☐ Android Studio Run Configuration 가이드 작성
- ☐ 문서 업데이트

---

## 🚀 사용 방법

### QA 환경 실행
```bash
# Android
flutter run --flavor=qa -t lib/main_qa.dart

# iOS
flutter run --flavor=qa -t lib/main_qa.dart
```

### Real 환경 실행
```bash
# Android
flutter run --flavor=real -t lib/main_real.dart

# iOS
flutter run --flavor=real -t lib/main_real.dart
```

### QA 빌드
```bash
# Android APK
flutter build apk --release --flavor=qa -t lib/main_qa.dart

# 또는 스크립트 사용
scripts\build_qa.bat android
```

### Real 빌드
```bash
# Android APK
flutter build apk --release --flavor=real -t lib/main_real.dart

# Android AAB
flutter build appbundle --release --flavor=real -t lib/main_real.dart
```

---

## 📝 다음 단계

1. **하드코딩된 URL 제거 작업 시작**
   - 주요 파일부터 순차적으로 진행
   - `grep -r "https://api.itlab.io.kr" lib --include="*.dart"` 결과 기반

2. **Firebase 설정 분리**
   - QA Firebase 프로젝트 생성
   - google-services.json 파일 배치

3. **iOS 설정 가이드 작성**
   - Xcode 작업 가이드
   - Build Configuration 설정 방법

---

## ⚠️ 주의사항

1. **기존 main.dart**: 참고용으로 유지 (실제 사용 안 함)
2. **Flavor 설정**: Android/iOS 빌드 시 자동으로 FLAVOR 환경 변수 설정됨
3. **AppConfig**: Flavor 기반으로 자동 감지하므로 `--dart-define` 불필요


