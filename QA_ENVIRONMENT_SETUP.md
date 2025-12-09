# QA 환경 구성 가이드

이 문서는 Flutter 앱에서 QA 환경을 별도로 구성하는 방법을 설명합니다.

## 📋 목차

1. [Flutter 환경 설정](#1-flutter-환경-설정)
2. [Android 설정](#2-android-설정)
3. [iOS 설정](#3-ios-설정)
4. [빌드 및 실행](#4-빌드-및-실행)

---

## 1. Flutter 환경 설정

### 1.1 환경 설정 파일 생성

프로젝트 루트에 환경별 설정 파일을 생성합니다.

#### `lib/config/app_config.dart` 생성

```dart
class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.itlab.io.kr',
  );
  
  static const String environment = String.fromEnvironment(
    'ENVIRONMENT',
    defaultValue: 'prod',
  );
  
  static bool get isQa => environment == 'qa';
  static bool get isProd => environment == 'prod';
  static bool get isDev => environment == 'dev';
  
  // 앱 이름 (환경별로 다를 수 있음)
  static String get appName {
    if (isQa) return '사잇 QA';
    if (isDev) return '사잇 Dev';
    return '사잇';
  }
}
```

### 1.2 API 엔드포인트 통합

기존 하드코딩된 API URL을 `AppConfig`를 사용하도록 변경합니다.

**예시: `lib/services/socket_service.dart`**
```dart
// 변경 전
_socket = IO.io('https://api.itlab.io.kr', ...);

// 변경 후
import '../config/app_config.dart';
_socket = IO.io(AppConfig.apiBaseUrl, ...);
```

**예시: `lib/ads/ads_repository.dart`**
```dart
// 변경 전
const String kAdsBase = 'https://api.itlab.io.kr';

// 변경 후
import '../config/app_config.dart';
final String kAdsBase = AppConfig.apiBaseUrl;
```

---

## 2. Android 설정

### 2.1 Build Variants 추가

`android/app/build.gradle` 파일을 수정합니다.

```gradle
android {
    namespace "com.itlab.saet"
    compileSdk 36

    defaultConfig {
        applicationId "com.itlab.saet"
        minSdkVersion 26
        targetSdkVersion 35
        versionCode flutter.versionCode
        versionName flutter.versionName
        // ... 기존 설정
    }

    // ✅ Build Types 추가
    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled false
            shrinkResources false
        }
        
        debug {
            signingConfig signingConfigs.debug
        }
        
        // ✅ QA 빌드 타입 추가
        qa {
            initWith release
            applicationIdSuffix ".qa"
            versionNameSuffix "-qa"
            signingConfig signingConfigs.debug // QA는 debug 키 사용
            minifyEnabled false
            shrinkResources false
        }
    }

    // ✅ Flavor 추가 (선택사항 - 더 세밀한 제어가 필요한 경우)
    flavorDimensions "environment"
    productFlavors {
        prod {
            dimension "environment"
            applicationId "com.itlab.saet"
            resValue "string", "app_name", "사잇"
        }
        qa {
            dimension "environment"
            applicationId "com.itlab.saet.qa"
            resValue "string", "app_name", "사잇 QA"
        }
        dev {
            dimension "environment"
            applicationId "com.itlab.saet.dev"
            resValue "string", "app_name", "사잇 Dev"
        }
    }
}
```

### 2.2 AndroidManifest.xml 수정

`android/app/src/main/AndroidManifest.xml`에서 앱 이름을 동적으로 설정합니다.

```xml
<application
    android:label="@string/app_name"  <!-- build.gradle의 resValue 사용 -->
    android:icon="@mipmap/ic_launcher"
    ...>
```

### 2.3 QA용 google-services.json

QA 환경용 Firebase 설정 파일이 필요한 경우:
- Firebase Console에서 QA용 앱 추가 (패키지명: `com.itlab.saet.qa`)
- `google-services.json` 다운로드
- `android/app/src/qa/google-services.json`에 배치

---

## 3. iOS 설정

### 3.1 Build Configurations 추가

Xcode에서 Build Configurations를 추가합니다.

1. **Xcode에서 프로젝트 열기**
   ```bash
   open ios/Runner.xcworkspace
   ```

2. **Build Configurations 추가**
   - 프로젝트 선택 → Info 탭
   - Configurations 섹션에서 `+` 버튼 클릭
   - `QA` Configuration 추가 (Release 복사)

### 3.2 Scheme 생성

1. **Product → Scheme → Manage Schemes**
2. **Runner** 선택 후 **Duplicate**
3. 이름을 **Runner-QA**로 변경
4. **Edit Scheme** → **Run** → **Build Configuration**을 **QA**로 설정

### 3.3 Bundle Identifier 변경

`ios/Runner.xcodeproj/project.pbxproj` 파일을 직접 수정하거나 Xcode에서:

1. **Runner 타겟 선택** → **General** 탭
2. **Bundle Identifier**를 환경별로 설정:
   - Production: `com.itlab.saet`
   - QA: `com.itlab.saet.qa`
   - Dev: `com.itlab.saet.dev`

또는 `Info.plist`에서:
```xml
<key>CFBundleIdentifier</key>
<string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
```

### 3.4 xcconfig 파일 생성

`ios/Flutter/QA.xcconfig` 파일 생성:

```
#include "Generated.xcconfig"
FLUTTER_BUILD_MODE=release
FLUTTER_BUILD_NAME=1.5.4
FLUTTER_BUILD_NUMBER=1
```

### 3.5 Info.plist 환경별 설정

환경별로 다른 앱 이름을 사용하려면:

1. `ios/Runner/Info-QA.plist` 생성 (Info.plist 복사)
2. `CFBundleDisplayName` 수정:
   ```xml
   <key>CFBundleDisplayName</key>
   <string>사잇 QA</string>
   ```

3. Build Settings에서 Info.plist 경로를 환경별로 설정

---

## 4. 빌드 및 실행

### 4.1 Flutter 빌드 명령어

#### Android

```bash
# QA 빌드 (APK)
flutter build apk --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://qa-api.itlab.io.kr

# QA 빌드 (AAB)
flutter build appbundle --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://qa-api.itlab.io.kr

# QA 빌드 (Build Type 사용)
flutter build apk --release --flavor qa --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://qa-api.itlab.io.kr
```

#### iOS

```bash
# QA 빌드
flutter build ios --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://qa-api.itlab.io.kr

# 특정 Scheme 사용
flutter build ios --release --flavor qa --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://qa-api.itlab.io.kr
```

### 4.2 실행 명령어

```bash
# Android QA 실행
flutter run --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://qa-api.itlab.io.kr

# iOS QA 실행
flutter run --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://qa-api.itlab.io.kr
```

### 4.3 VS Code / Android Studio 설정

#### launch.json (VS Code)

`.vscode/launch.json` 파일 생성:

```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "QA (Android)",
      "request": "launch",
      "type": "dart",
      "args": [
        "--dart-define=ENVIRONMENT=qa",
        "--dart-define=API_BASE_URL=https://qa-api.itlab.io.kr"
      ]
    },
    {
      "name": "QA (iOS)",
      "request": "launch",
      "type": "dart",
      "args": [
        "--dart-define=ENVIRONMENT=qa",
        "--dart-define=API_BASE_URL=https://qa-api.itlab.io.kr"
      ]
    },
    {
      "name": "Production (Android)",
      "request": "launch",
      "type": "dart",
      "args": [
        "--dart-define=ENVIRONMENT=prod",
        "--dart-define=API_BASE_URL=https://api.itlab.io.kr"
      ]
    }
  ]
}
```

---

## 5. 추가 고려사항

### 5.1 Firebase 설정

- QA 환경용 Firebase 프로젝트 생성
- `google-services.json` (Android) 및 `GoogleService-Info.plist` (iOS) 분리

### 5.2 앱 아이콘 분리 (선택사항)

QA 환경에 다른 아이콘을 사용하려면:

1. `assets/app_icon/qa/` 폴더에 QA용 아이콘 배치
2. `pubspec.yaml`에서 환경별 아이콘 설정 (flutter_launcher_icons 사용)

### 5.3 환경 변수 관리

더 복잡한 설정이 필요한 경우 `flutter_dotenv` 패키지 사용:

```yaml
# pubspec.yaml
dependencies:
  flutter_dotenv: ^5.1.0
```

```dart
// .env.qa
API_BASE_URL=https://qa-api.itlab.io.kr
ENVIRONMENT=qa
```

---

## 6. 체크리스트

### Android
- [ ] `build.gradle`에 QA buildType 추가
- [ ] `applicationIdSuffix` 설정 (`.qa`)
- [ ] QA용 `google-services.json` 배치 (필요시)
- [ ] 빌드 테스트

### iOS
- [ ] Build Configuration 추가 (QA)
- [ ] Scheme 생성 (Runner-QA)
- [ ] Bundle Identifier 변경 (`com.itlab.saet.qa`)
- [ ] QA용 `GoogleService-Info.plist` 배치 (필요시)
- [ ] 빌드 테스트

### Flutter
- [ ] `lib/config/app_config.dart` 생성
- [ ] 하드코딩된 API URL을 `AppConfig`로 변경
- [ ] 빌드 명령어 테스트
- [ ] QA 환경에서 API 연결 확인

---

## 7. 문제 해결

### 문제: Android에서 패키지명 충돌
**해결**: `applicationIdSuffix`를 사용하여 패키지명을 분리합니다.

### 문제: iOS에서 빌드 실패
**해결**: 
1. `flutter clean` 실행
2. `pod install` 재실행
3. Xcode에서 Clean Build Folder

### 문제: 환경 변수가 적용되지 않음
**해결**: 
1. `--dart-define` 플래그 확인
2. `flutter clean` 후 재빌드
3. 앱 재시작

---

## 참고 자료

- [Flutter 환경 변수](https://docs.flutter.dev/deployment/flavors)
- [Android Build Variants](https://developer.android.com/studio/build/build-variants)
- [iOS Build Configurations](https://developer.apple.com/documentation/xcode/adding-a-build-configuration-to-your-project)

