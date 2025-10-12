# 🔐 Android 보안 설정 완료 가이드

**작업 완료일:** 2025년 10월 12일
**앱:** 사잇 (TrustJob)
**패키지:** com.itlab.saet

---

## ✅ 완료된 작업

### 1. 하드코딩된 비밀키 제거 ✅

#### 변경 사항:

**A. strings.xml에서 민감한 키 제거**
- ❌ 제거됨: Naver Client ID
- ❌ 제거됨: Naver Client Secret
- ❌ 제거됨: Kakao App Key
- ✅ 유지됨: Naver Map Client ID (공개 가능, API 제한 설정 필요)

**파일:** `android/app/src/main/res/values/strings.xml`

**이전:**
```xml
<string name="client_id">s_yh31NZAbQft8OWWaDg</string>
<string name="client_secret">47nJRZVhF4</string>
<string name="kakao_app_key">602cc271e58cd684027eae8f220d8b14</string>
```

**이후:**
```xml
<!-- ⚠️ 보안: 모든 비밀키는 백엔드 서버에서 관리됩니다 -->
<string name="ncp_map_client_id">dh0dodl8y9</string>
<string name="client_name">사잇</string>
```

---

**B. MainActivity.kt에서 하드코딩 제거**

**파일:** `android/app/src/main/kotlin/com/itlab/saet/MainActivity.kt`

**이전:**
```kotlin
val clientId = "s_yh31NZAbQft8OWWaDg"
val clientSecret = "47nJRZVhF4"
val appName = "사잇"

NaverIdLoginSDK.initialize(this, clientId, clientSecret, appName)
```

**이후:**
```kotlin
private fun loginWithNaver(result: MethodChannel.Result) {
    // ⚠️ 보안: Naver Login은 이제 Flutter에서 웹뷰/브라우저 방식으로 처리합니다
    // 네이티브 SDK를 사용하지 않고, OAuth 플로우를 백엔드를 통해 처리합니다
    result.error("DEPRECATED", "Naver login should be handled through Flutter web OAuth flow", null)
}
```

---

### 2. 프로덕션 서명 키 설정 ✅

#### 생성된 파일:

**A. key.properties.example**
- 위치: `android/key.properties.example`
- 용도: 실제 key.properties 파일 생성 가이드

**B. ProGuard 규칙**
- 위치: `android/app/proguard-rules.pro`
- 용도: 코드 난독화 및 최적화

#### 설정 방법:

1. **Keystore 생성 (수동 작업 필요)**

```bash
# macOS/Linux
cd /Users/jh/Desktop/trustjob_real/android
keytool -genkey -v -keystore trustjob-release.keystore \
  -alias trustjob -keyalg RSA -keysize 2048 -validity 10000

# Windows
cd C:\path\to\trustjob_real\android
keytool -genkey -v -keystore trustjob-release.keystore ^
  -alias trustjob -keyalg RSA -keysize 2048 -validity 10000
```

2. **key.properties 파일 생성**

```bash
# key.properties.example을 복사
cp key.properties.example key.properties

# key.properties 파일 편집
nano key.properties
```

**내용:**
```properties
storeFile=trustjob-release.keystore
storePassword=YOUR_STORE_PASSWORD
keyAlias=trustjob
keyPassword=YOUR_KEY_PASSWORD
```

3. **안전하게 보관**
- ✅ `.gitignore`에 이미 포함됨
- ⚠️ **keystore 파일과 key.properties를 절대 Git에 커밋하지 마세요**
- ⚠️ **백업을 안전한 곳에 보관하세요** (분실 시 앱 업데이트 불가)

---

### 3. build.gradle 프로덕션 설정 ✅

**파일:** `android/app/build.gradle`

#### 추가된 기능:

**A. 서명 설정**
```gradle
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

signingConfigs {
    release {
        if (keystorePropertiesFile.exists()) {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile file(keystoreProperties['storeFile'])
            storePassword keystoreProperties['storePassword']
        }
    }
}
```

**B. 코드 난독화 및 최적화**
```gradle
buildTypes {
    release {
        // 프로덕션 서명 사용
        signingConfig signingConfigs.release

        // 코드 난독화 및 최적화
        minifyEnabled true
        shrinkResources true
        proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'),
                      'proguard-rules.pro'
    }
}
```

---

## 📋 체크리스트 - 배포 전 필수 작업

### ✅ 완료된 작업

- [x] strings.xml에서 비밀키 제거
- [x] MainActivity.kt에서 하드코딩 제거
- [x] build.gradle 프로덕션 설정 추가
- [x] ProGuard 규칙 생성
- [x] key.properties.example 생성
- [x] .gitignore에 보안 파일 추가 확인

### ⚠️ 수동 작업 필요

- [ ] **Keystore 파일 생성** (keytool 명령어)
- [ ] **key.properties 파일 생성 및 설정**
- [ ] **Keystore와 key.properties 안전하게 백업**

### 🔴 즉시 조치 필요

- [ ] **노출된 API 키 폐기 및 재발급**
  - Naver Login Client ID/Secret
  - Kakao App Key
  - Firebase API Key
- [ ] **새 키를 백엔드 환경변수에 추가**
- [ ] **Flutter 앱에서 네이버 로그인을 웹 OAuth로 변경**

---

## 🔐 보안 개선 사항

### Before (취약)

```xml
<!-- strings.xml -->
<string name="client_secret">47nJRZVhF4</string>

<!-- MainActivity.kt -->
val clientSecret = "47nJRZVhF4"
```

```gradle
<!-- build.gradle -->
release {
    signingConfig signingConfigs.debug  // ❌ 디버그 키
}
```

### After (강화)

```xml
<!-- strings.xml -->
<!-- 비밀키 제거, 공개 가능한 정보만 유지 -->
```

```kotlin
// MainActivity.kt
// 네이티브 SDK 제거, 백엔드 OAuth로 변경
```

```gradle
// build.gradle
release {
    signingConfig signingConfigs.release  // ✅ 프로덕션 키
    minifyEnabled true                     // ✅ 난독화
    shrinkResources true                   // ✅ 최적화
}
```

---

## 🚀 빌드 및 배포

### 1. 릴리스 빌드 생성

#### AAB (App Bundle) 생성 - **권장**
```bash
flutter build appbundle --release
```

출력: `build/app/outputs/bundle/release/app-release.aab`

#### APK 생성 (테스트용)
```bash
flutter build apk --release
```

출력: `build/app/outputs/flutter-apk/app-release.apk`

---

### 2. Play Console 업로드

1. **App Bundle 업로드**
   - Play Console → 프로덕션 → 새 릴리스 만들기
   - `app-release.aab` 업로드

2. **릴리스 노트 작성**

3. **검토 후 출시**

---

## 🛡️ 추가 보안 권장사항

### 1. 노출된 키 교체

#### 네이버 개발자센터
1. https://developers.naver.com 로그인
2. 애플리케이션 → 사잇
3. Client Secret 재발급
4. 새 키를 백엔드 `.env`에 추가

#### 카카오 개발자센터
1. https://developers.kakao.com 로그인
2. 내 애플리케이션 → 사잇
3. 앱 키 재발급 (필요 시)
4. 새 키를 백엔드 `.env`에 추가

#### Firebase Console
1. https://console.firebase.google.com
2. 프로젝트 설정 → API 키
3. 제한 설정 (Bundle ID: com.itlab.saet)

---

### 2. Flutter 앱 OAuth 변경

네이버 로그인을 네이티브 SDK에서 웹 OAuth로 변경:

```dart
// 기존 (네이티브 채널 호출)
await platform.invokeMethod('loginWithNaver');

// 변경 (웹 OAuth)
final url = Uri.parse('http://15.165.253.125:3000/auth/naver');
// 백엔드에서 OAuth 처리 후 토큰 반환
```

---

### 3. 백엔드 OAuth 엔드포인트 추가

```javascript
// backend/auth_naver.js
router.get('/auth/naver', (req, res) => {
  const naverAuthUrl = `https://nid.naver.com/oauth2.0/authorize?` +
    `client_id=${process.env.NAVER_CLIENT_ID}&` +
    `redirect_uri=${process.env.NAVER_REDIRECT_URI}&` +
    `response_type=code&state=random_state`;

  res.redirect(naverAuthUrl);
});

router.get('/auth/naver/callback', async (req, res) => {
  const { code, state } = req.query;

  // 토큰 요청
  const tokenResponse = await axios.post(
    'https://nid.naver.com/oauth2.0/token',
    {
      grant_type: 'authorization_code',
      client_id: process.env.NAVER_CLIENT_ID,
      client_secret: process.env.NAVER_CLIENT_SECRET,
      code: code,
    }
  );

  // 사용자 정보 조회 및 처리
  // ...
});
```

---

## 📊 변경 파일 요약

| 파일 | 변경 사항 |
|------|-----------|
| `android/app/src/main/res/values/strings.xml` | 비밀키 제거 |
| `android/app/src/main/kotlin/com/itlab/saet/MainActivity.kt` | 하드코딩 제거, 네이티브 SDK 제거 |
| `android/app/build.gradle` | 프로덕션 서명, 난독화 설정 |
| `android/app/proguard-rules.pro` | **새로 생성** - 난독화 규칙 |
| `android/key.properties.example` | **새로 생성** - 키 설정 가이드 |
| `android/.gitignore` | ✅ 이미 설정됨 |

---

## ⚠️ 중요 알림

### 1. Keystore 파일 관리
- **절대 Git에 커밋 금지**
- **안전한 곳에 백업** (USB, 클라우드 암호화 저장소)
- **분실 시 앱 업데이트 불가**

### 2. 비밀번호 관리
- **복잡한 비밀번호 사용**
- **key.properties는 팀원과 안전하게 공유** (1Password, 암호화 메일 등)
- **Git에 커밋 절대 금지**

### 3. API 키 교체
- **즉시 노출된 모든 키 폐기**
- **새 키 발급 및 백엔드 설정**
- **Git history에서도 제거** (git filter-branch)

---

## 🔗 참고 자료

- [Android App Signing](https://developer.android.com/studio/publish/app-signing)
- [ProGuard 설정](https://developer.android.com/studio/build/shrink-code)
- [Flutter 프로덕션 배포](https://docs.flutter.dev/deployment/android)
- [Play Console 가이드](https://support.google.com/googleplay/android-developer)

---

## 📞 지원

문제 발생 시:
1. Keystore 생성 문제 → Java 설치 확인
2. 빌드 오류 → ProGuard 규칙 확인
3. 서명 오류 → key.properties 경로 확인

---

**설정 완료일:** 2025년 10월 12일
**다음 단계:** Keystore 생성 및 key.properties 설정
