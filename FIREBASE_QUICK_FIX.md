# Firebase 환경 분리 - 빠른 해결 가이드

## ⚠️ 현재 오류

```
No matching client found for package name 'com.itlab.saet.qa' in google-services.json
```

---

## ✅ 즉시 해결 (임시 방법)

### Android
1. ✅ `android/app/src/qa/google-services.json` 파일 생성 완료
2. 패키지명을 `com.itlab.saet.qa`로 수정 완료

**이제 빌드 테스트:**
```bash
flutter run --flavor=qa -t lib/main_qa.dart
```

---

## 🔥 올바른 해결 방법 (권장)

### Step 1: Firebase Console에서 QA 앱 추가

1. [Firebase Console](https://console.firebase.google.com/) 접속
2. 프로젝트 `saet-58e24` 선택
3. **프로젝트 설정** (톱니바퀴 아이콘) 클릭
4. **내 앱** 탭에서:
   - **Android 앱 추가** 클릭
   - 패키지 이름: `com.itlab.saet.qa`
   - 앱 닉네임: "사잇 QA"
   - `google-services.json` 다운로드
5. 다운로드한 파일을 `android/app/src/qa/google-services.json`로 교체

### Step 2: iOS QA 앱 추가 (선택사항)

1. Firebase Console → **내 앱** → **iOS 앱 추가**
2. Bundle ID: `com.itlab.saet.qa`
3. `GoogleService-Info.plist` 다운로드
4. `ios/Runner/GoogleService-Info-QA.plist`로 저장

---

## 📁 현재 파일 구조

```
android/app/
├── google-services.json (기본, Real용으로 사용 가능)
└── src/
    ├── qa/
    │   └── google-services.json ✅ (QA용 - 생성 완료)
    └── real/
        └── google-services.json ✅ (Real용 - 생성 완료)
```

---

## 🚀 테스트

### QA 환경 빌드 테스트
```bash
flutter run --flavor=qa -t lib/main_qa.dart
```

### Real 환경 빌드 테스트
```bash
flutter run --flavor=real -t lib/main_real.dart
```

---

## ⚠️ 중요 사항

### 임시 해결책의 한계
- 현재는 같은 Firebase 프로젝트를 사용 중
- QA와 Real 환경이 같은 Firebase 데이터베이스를 공유함
- **권장**: QA용 별도 Firebase 프로젝트 생성

### 올바른 방법
1. **QA용 Firebase 프로젝트 생성** (또는 기존 프로젝트에 QA 앱 추가)
2. **완전히 분리된 Firebase 설정** 사용
3. QA에서 Real 데이터에 접근하지 않도록 보호

---

## 📝 다음 단계

1. ✅ 임시 해결 완료 - 빌드 가능
2. ⏳ Firebase Console에서 QA 앱 추가 (권장)
3. ⏳ QA용 Firebase 프로젝트 생성 (최선)

자세한 내용은 `FIREBASE_ENVIRONMENT_SEPARATION_GUIDE.md` 참고


