# QA 환경 구성 요약

## ✅ 완료된 작업

### 1. Flutter 설정
- ✅ `lib/config/app_config.dart` 생성
  - API 베이스 URL 관리
  - 환경 변수 관리 (dev/qa/prod)
  - 앱 이름 환경별 설정

### 2. Android 설정
- ✅ `android/app/build.gradle`에 QA 빌드 타입 추가
  - `applicationIdSuffix ".qa"` - 패키지명 분리
  - `versionNameSuffix "-qa"` - 버전명 구분
  - Debug 서명 사용

### 3. 개발 환경 설정
- ✅ `.vscode/launch.json` 생성
  - QA/Production 환경별 실행 설정
- ✅ 빌드 스크립트 생성
  - `scripts/build_qa.sh` (Linux/Mac)
  - `scripts/build_qa.bat` (Windows)

### 4. iOS 설정
- ✅ `ios/Flutter/QA.xcconfig` 생성

---

## 📝 다음 단계 (수동 작업 필요)

### 1. API URL 변경
현재 코드에서 하드코딩된 `https://api.itlab.io.kr`를 `AppConfig.apiBaseUrl`로 변경해야 합니다.

**주요 파일:**
- `lib/services/socket_service.dart`
- `lib/ads/ads_repository.dart`
- `lib/api/services/ocr_service.dart`
- `lib/main.dart` (여러 곳)
- 기타 API 호출하는 모든 파일

**변경 예시:**
```dart
// 변경 전
const String kAdsBase = 'https://api.itlab.io.kr';

// 변경 후
import '../config/app_config.dart';
final String kAdsBase = AppConfig.apiBaseUrl;
```

### 2. iOS Xcode 설정 (수동)

#### 2.1 Build Configuration 추가
1. Xcode에서 `ios/Runner.xcworkspace` 열기
2. 프로젝트 선택 → **Info** 탭
3. **Configurations** 섹션에서 `+` 버튼 클릭
4. **Duplicate "Release" Configuration** 선택
5. 이름을 **QA**로 변경

#### 2.2 Scheme 생성
1. **Product → Scheme → Manage Schemes**
2. **Runner** 선택 후 **Duplicate**
3. 이름을 **Runner-QA**로 변경
4. **Edit Scheme** → **Run** → **Build Configuration**을 **QA**로 설정

#### 2.3 Bundle Identifier 변경
1. **Runner** 타겟 선택 → **General** 탭
2. **Bundle Identifier**를 환경별로 설정:
   - Production: `com.itlab.saet`
   - QA: `com.itlab.saet.qa`

또는 Build Settings에서:
- **QA** Configuration 선택
- **Product Bundle Identifier**를 `com.itlab.saet.qa`로 설정

#### 2.4 Info.plist 환경별 설정 (선택사항)
앱 이름을 환경별로 다르게 표시하려면:
1. `ios/Runner/Info-QA.plist` 생성 (Info.plist 복사)
2. `CFBundleDisplayName` 수정:
   ```xml
   <key>CFBundleDisplayName</key>
   <string>사잇 QA</string>
   ```
3. Build Settings에서 Info.plist 경로를 환경별로 설정

### 3. Firebase 설정 (선택사항)

QA 환경용 Firebase 프로젝트가 필요한 경우:

#### Android
1. Firebase Console에서 QA용 앱 추가
   - 패키지명: `com.itlab.saet.qa`
2. `google-services.json` 다운로드
3. `android/app/src/qa/google-services.json`에 배치

#### iOS
1. Firebase Console에서 QA용 앱 추가
   - Bundle ID: `com.itlab.saet.qa`
2. `GoogleService-Info.plist` 다운로드
3. `ios/Runner/GoogleService-Info-QA.plist`에 배치
4. Build Phases에서 환경별로 다른 파일 사용하도록 설정

---

## 🚀 사용 방법

### 빌드

#### Android
```bash
# APK 빌드
flutter build apk --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://qa-api.itlab.io.kr

# 또는 스크립트 사용
./scripts/build_qa.sh android
```

#### iOS
```bash
# iOS 빌드
flutter build ios --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://qa-api.itlab.io.kr

# 또는 스크립트 사용
./scripts/build_qa.sh ios
```

### 실행

#### VS Code
- 디버그 패널에서 **QA (Android)** 또는 **QA (iOS)** 선택 후 실행

#### 명령어
```bash
flutter run --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://qa-api.itlab.io.kr
```

---

## ⚠️ 주의사항

1. **API URL 확인**: `https://qa-api.itlab.io.kr`가 실제 QA 서버 URL인지 확인하고 필요시 변경하세요.

2. **패키지명 충돌**: QA 앱과 Production 앱을 동시에 설치할 수 있습니다 (패키지명이 다름).

3. **서명 키**: QA 빌드는 Debug 서명을 사용하므로, Google Play에 업로드할 수 없습니다. 내부 테스트용으로만 사용하세요.

4. **Firebase**: QA 환경용 Firebase 프로젝트를 별도로 구성하는 것을 권장합니다.

---

## 📚 참고 문서

자세한 내용은 `QA_ENVIRONMENT_SETUP.md`를 참고하세요.

