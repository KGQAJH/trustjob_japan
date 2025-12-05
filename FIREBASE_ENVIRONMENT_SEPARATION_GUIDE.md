# Firebase 환경 분리 가이드

## 🔥 문제 상황

QA 환경 빌드 시 다음 오류 발생:
```
No matching client found for package name 'com.itlab.saet.qa' in google-services.json
```

**원인**: QA flavor는 `com.itlab.saet.qa` 패키지명을 사용하지만, 현재 Firebase 설정은 `com.itlab.saet`만 지원합니다.

---

## ✅ 해결 방법

### 1. Firebase Console에서 QA용 앱 추가

#### Android 앱 추가
1. [Firebase Console](https://console.firebase.google.com/) 접속
2. 프로젝트 선택 (또는 새 프로젝트 생성)
3. **프로젝트 설정** → **내 앱** → **Android 앱 추가**
4. 설정:
   - **Android 패키지 이름**: `com.itlab.saet.qa`
   - **앱 닉네임**: 사잇 QA (선택사항)
5. `google-services.json` 다운로드

#### iOS 앱 추가 (QA용)
1. Firebase Console → **내 앱** → **iOS 앱 추가**
2. 설정:
   - **iOS 번들 ID**: `com.itlab.saet.qa`
   - **앱 닉네임**: 사잇 QA (선택사항)
3. `GoogleService-Info.plist` 다운로드

---

## 📁 Android Firebase 설정

### 1. 디렉토리 구조 생성

```bash
# QA용 디렉토리 생성
mkdir -p android/app/src/qa

# Real용 디렉토리 생성 (이미 main이 있으므로 선택사항)
# main 디렉토리가 Real용으로 사용됨
```

### 2. google-services.json 파일 배치

#### QA용
1. Firebase Console에서 다운로드한 `google-services.json` 파일을
2. `android/app/src/qa/google-services.json`에 배치

#### Real용
1. 기존 `android/app/google-services.json` 파일을
2. `android/app/src/real/google-services.json`로 이동
3. 또는 `android/app/src/main/google-services.json`에 배치

**최종 구조:**
```
android/app/
├── google-services.json (기본, Real용으로 사용 가능)
└── src/
    ├── main/
    │   └── google-services.json (Real용 - 선택사항)
    ├── qa/
    │   └── google-services.json (QA용 - 필수)
    └── real/
        └── google-services.json (Real용 - 선택사항)
```

### 3. build.gradle 확인

현재 `build.gradle`은 이미 올바르게 설정되어 있습니다:
- `productFlavors { qa, real }` 설정 완료
- Google Services 플러그인이 자동으로 flavor별 파일을 찾습니다

---

## 🍎 iOS Firebase 설정

### 1. GoogleService-Info.plist 파일 배치

#### QA용
1. Firebase Console에서 다운로드한 `GoogleService-Info.plist`를
2. `ios/Runner/GoogleService-Info-QA.plist`로 저장

#### Real용
1. 기존 `ios/Runner/GoogleService-Info.plist` 유지

**최종 구조:**
```
ios/Runner/
├── GoogleService-Info.plist (Real용)
└── GoogleService-Info-QA.plist (QA용)
```

### 2. Xcode Build Settings 설정

1. Xcode에서 `ios/Runner.xcworkspace` 열기
2. **Runner** 타겟 선택 → **Build Settings** 탭
3. **GoogleService-Info.plist** 경로 설정:
   - **QA Configuration**: `GoogleService-Info-QA.plist`
   - **Release Configuration**: `GoogleService-Info.plist`

또는 Build Phases에서:
1. **Copy Bundle Resources** 섹션 확인
2. 환경별로 다른 파일 추가/제거

---

## 🔧 즉시 해결 방법 (임시)

QA용 Firebase 프로젝트가 아직 없다면, 임시로 기존 Firebase 설정을 복사하여 사용할 수 있습니다:

### Android 임시 해결
```bash
# 1. 기존 google-services.json 복사
cp android/app/google-services.json android/app/src/qa/google-services.json

# 2. QA용 파일에서 패키지명 수정
# android/app/src/qa/google-services.json 파일을 열어서
# "package_name": "com.itlab.saet"를 "com.itlab.saet.qa"로 변경
```

**주의**: 이 방법은 임시 해결책입니다. QA용 Firebase 프로젝트를 생성하는 것이 권장됩니다.

---

## 📝 단계별 가이드

### Step 1: Firebase Console에서 QA 앱 추가

1. Firebase Console 접속
2. 프로젝트 선택
3. Android 앱 추가:
   - 패키지명: `com.itlab.saet.qa`
   - `google-services.json` 다운로드
4. iOS 앱 추가:
   - Bundle ID: `com.itlab.saet.qa`
   - `GoogleService-Info.plist` 다운로드

### Step 2: Android 파일 배치

```bash
# QA용 디렉토리 생성
mkdir android/app/src/qa

# QA용 google-services.json 배치
# 다운로드한 파일을 android/app/src/qa/google-services.json로 복사
```

### Step 3: iOS 파일 배치

```bash
# QA용 GoogleService-Info.plist 배치
# 다운로드한 파일을 ios/Runner/GoogleService-Info-QA.plist로 복사
```

### Step 4: 빌드 테스트

```bash
# QA 환경 빌드 테스트
flutter build apk --release --flavor=qa -t lib/main_qa.dart

# 또는 실행 테스트
flutter run --flavor=qa -t lib/main_qa.dart
```

---

## ⚠️ 중요 사항

### 1. Firebase 프로젝트 분리 권장
- QA와 Real 환경의 Firebase 프로젝트를 완전히 분리하는 것을 권장합니다
- QA에서 Real Firebase 데이터에 접근하지 않도록 보호

### 2. 패키지명 확인
- Android QA: `com.itlab.saet.qa`
- Android Real: `com.itlab.saet`
- iOS QA: `com.itlab.saet.qa`
- iOS Real: `com.itlab.saet`

### 3. 파일 위치 확인
- Android: `android/app/src/qa/google-services.json`
- iOS: `ios/Runner/GoogleService-Info-QA.plist`

---

## 🔍 문제 해결

### 오류: "No matching client found"
**원인**: google-services.json에 해당 패키지명이 없음
**해결**: 
1. Firebase Console에서 QA 앱 추가 확인
2. 올바른 위치에 파일 배치 확인
3. 파일 내용에서 패키지명 확인

### 오류: "File not found"
**원인**: 파일 경로가 잘못됨
**해결**: 
- Android: `android/app/src/qa/google-services.json` 확인
- iOS: `ios/Runner/GoogleService-Info-QA.plist` 확인

### 빌드 실패
**해결**:
```bash
flutter clean
cd android
./gradlew clean
cd ..
flutter pub get
flutter build apk --release --flavor=qa -t lib/main_qa.dart
```

---

## 📚 참고

- Firebase Console: https://console.firebase.google.com/
- Flutter Firebase 설정: https://firebase.flutter.dev/docs/overview


