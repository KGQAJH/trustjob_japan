# iOS 빌드 가이드

## 📱 iOS 빌드 방법

### QA 환경 빌드

#### Flutter 명령어
```bash
flutter build ios --release --flavor=qa -t lib/main_qa.dart
```

#### Xcode에서 빌드 (권장)
```bash
# 1. Flutter 빌드 (필수)
flutter build ios --release --flavor=qa -t lib/main_qa.dart

# 2. Xcode 열기
open ios/Runner.xcworkspace

# 3. Xcode에서:
#    - Scheme: QA 선택
#    - Target: Runner-QA 선택 (설정 필요)
#    - Product → Archive
```

---

### Real(Production) 환경 빌드

#### Flutter 명령어
```bash
flutter build ios --release --flavor=real -t lib/main_real.dart
```

#### Xcode에서 빌드 (권장)
```bash
# 1. Flutter 빌드 (필수)
flutter build ios --release --flavor=real -t lib/main_real.dart

# 2. Xcode 열기
open ios/Runner.xcworkspace

# 3. Xcode에서:
#    - Scheme: REAL 선택
#    - Target: Runner 선택
#    - Product → Archive
```

---

## 🚀 iOS 실행 방법

### QA 환경 실행
```bash
flutter run --flavor=qa -t lib/main_qa.dart
```

### Real 환경 실행
```bash
flutter run --flavor=real -t lib/main_real.dart
```

---

## ⚠️ iOS 설정 필요 사항

현재 iOS는 **수동 설정이 필요**합니다. 다음 작업을 완료해야 합니다:

### 1. Build Configuration 추가

1. Xcode에서 `ios/Runner.xcworkspace` 열기
2. 프로젝트 선택 → **Info** 탭
3. **Configurations** 섹션에서:
   - **+ 버튼 클릭** → **Duplicate "Release" Configuration**
   - 이름을 **QA**로 변경

### 2. Scheme 생성

1. **Product → Scheme → Manage Schemes...**
2. **Runner** 선택 후 **Duplicate**
3. 이름을 **QA**로 변경
4. **Edit Scheme** 클릭:
   - **Run** → **Build Configuration**: **QA** 선택
   - **Archive** → **Build Configuration**: **QA** 선택

### 3. Bundle Identifier 분리

1. **Runner** 타겟 선택 → **General** 탭
2. **Bundle Identifier** 설정:
   - **QA**: `com.itlab.saet.qa`
   - **REAL**: `com.itlab.saet`

또는 Build Settings에서:
- **QA** Configuration 선택
- **Product Bundle Identifier**: `com.itlab.saet.qa`

### 4. Firebase 설정 분리

#### QA용 GoogleService-Info.plist
1. Firebase Console에서 QA용 앱 추가
   - Bundle ID: `com.itlab.saet.qa`
2. `GoogleService-Info.plist` 다운로드
3. `ios/Runner/GoogleService-Info-QA.plist`로 저장
4. Build Phases에서 환경별로 다른 파일 사용하도록 설정

#### Real용 GoogleService-Info.plist
1. 기존 `GoogleService-Info.plist` 유지
2. Bundle ID: `com.itlab.saet`

---

## 📝 iOS 빌드 단계별 가이드

### QA 환경 빌드 (완전한 절차)

```bash
# 1. Flutter 빌드
flutter build ios --release --flavor=qa -t lib/main_qa.dart

# 2. Xcode 열기
open ios/Runner.xcworkspace

# 3. Xcode에서:
#    a. Scheme: QA 선택
#    b. Target: Runner-QA 선택 (또는 Runner)
#    c. Bundle Identifier 확인: com.itlab.saet.qa
#    d. Product → Clean Build Folder (Cmd+Shift+K)
#    e. Product → Archive
```

### Real 환경 빌드 (완전한 절차)

```bash
# 1. Flutter 빌드
flutter build ios --release --flavor=real -t lib/main_real.dart

# 2. Xcode 열기
open ios/Runner.xcworkspace

# 3. Xcode에서:
#    a. Scheme: REAL 선택
#    b. Target: Runner 선택
#    c. Bundle Identifier 확인: com.itlab.saet
#    d. Product → Clean Build Folder (Cmd+Shift+K)
#    e. Product → Archive
```

---

## 🔧 문제 해결

### 오류: "No such module 'Flutter'"
```bash
cd ios
pod install
cd ..
flutter clean
flutter pub get
flutter build ios --release --flavor=qa -t lib/main_qa.dart
```

### 오류: "Flavor not found"
```bash
# iOS는 Flutter의 flavor를 직접 지원하지 않음
# Xcode의 Build Configuration을 사용해야 함
# 위의 "iOS 설정 필요 사항" 참고
```

### 빌드 실패 시
```bash
# 1. 클린 빌드
flutter clean
cd ios
pod deintegrate
pod install
cd ..

# 2. Flutter 빌드
flutter build ios --release --flavor=qa -t lib/main_qa.dart

# 3. Xcode에서 Clean Build Folder
# Product → Clean Build Folder (Cmd+Shift+K)
```

---

## 📦 IPA 파일 생성

### Archive 후 IPA 생성

1. Xcode에서 **Product → Archive**
2. Archive 완료 후 **Window → Organizer** 열기
3. Archive 선택 → **Distribute App**
4. 배포 방법 선택:
   - **App Store Connect**: App Store 배포
   - **Ad Hoc**: 테스트용 배포
   - **Enterprise**: 기업 내부 배포
   - **Development**: 개발용 배포

---

## 🎯 iOS 실행 (시뮬레이터/실기기)

### 시뮬레이터 실행
```bash
# QA 환경
flutter run --flavor=qa -t lib/main_qa.dart

# Real 환경
flutter run --flavor=real -t lib/main_real.dart
```

### 실기기 실행
```bash
# 1. 디바이스 연결 확인
flutter devices

# 2. 특정 디바이스에 실행
flutter run --flavor=qa -t lib/main_qa.dart -d <device-id>
```

---

## ⚠️ 중요 사항

### 1. iOS Flavor 제한
- iOS는 Android와 달리 Flutter의 `--flavor`를 직접 지원하지 않음
- Xcode의 **Build Configuration**과 **Scheme**을 사용해야 함
- Flutter 빌드 후 Xcode에서 추가 설정 필요

### 2. Bundle Identifier 분리 필수
- QA와 Real 앱을 동시에 설치하려면 Bundle ID가 달라야 함
- QA: `com.itlab.saet.qa`
- Real: `com.itlab.saet`

### 3. Firebase 설정 분리
- QA와 Real 환경의 Firebase 프로젝트를 완전히 분리해야 함
- 각 환경별로 다른 `GoogleService-Info.plist` 사용

---

## 🚀 빠른 참조

### QA iOS 빌드
```bash
flutter build ios --release --flavor=qa -t lib/main_qa.dart
open ios/Runner.xcworkspace
# Xcode에서 Scheme: QA 선택 후 Archive
```

### Real iOS 빌드
```bash
flutter build ios --release --flavor=real -t lib/main_real.dart
open ios/Runner.xcworkspace
# Xcode에서 Scheme: REAL 선택 후 Archive
```

### QA iOS 실행
```bash
flutter run --flavor=qa -t lib/main_qa.dart
```

### Real iOS 실행
```bash
flutter run --flavor=real -t lib/main_real.dart
```

---

## 📚 참고

- iOS는 Android와 달리 Flutter의 flavor를 완전히 지원하지 않으므로 Xcode 설정이 필요합니다.
- 자세한 Xcode 설정 방법은 `QA_ENVIRONMENT_SETUP.md`의 iOS 섹션을 참고하세요.


