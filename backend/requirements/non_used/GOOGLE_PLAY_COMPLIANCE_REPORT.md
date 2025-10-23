# 🎯 구글 플레이스토어 심의 준비 보고서

**앱 이름:** 사잇 (TrustJob)
**패키지명:** com.itlab.saet
**버전:** 1.5.0 (Build 2)
**분석 일시:** 2025년 10월 12일
**Target SDK:** 36 (Android 15)

---

## 📊 종합 평가

| 카테고리 | 상태 | 이슈 수 |
|---------|------|---------|
| **보안** | ❌ 심각 | 3개 치명적 |
| **개인정보 보호** | ⚠️ 주의 | 2개 필수 |
| **기술적 요구사항** | ✅ 양호 | 1개 필수 |
| **정책 준수** | ⚠️ 주의 | 1개 필수 |
| **사용자 경험** | ⚠️ 개선 필요 | 3개 권장 |

**심의 통과 가능성:** 🔴 **현재 상태로는 거부됨**
**예상 수정 기간:** 4-5주

---

## 🚨 치명적 이슈 (즉시 수정 필수)

### 1. HTTP 통신 사용 (보안 위반)

**심각도:** 🔴 **CRITICAL - 제출 차단**

**문제:**
- 앱이 암호화되지 않은 HTTP 통신을 사용 중
- `AndroidManifest.xml`에서 `android:usesCleartextTraffic="true"` 설정
- **200개 이상**의 HTTP 요청이 `http://15.165.253.125:3000`으로 전송됨

**발견 위치:**
```xml
<!-- android/app/src/main/AndroidManifest.xml:19 -->
<application
    android:usesCleartextTraffic="true"
    ...>
```

**구글 플레이 정책 위반:**
- Android 9(API 28) 이상에서는 기본적으로 평문 트래픽 차단
- 사용자 데이터 보안 정책 위반
- **즉시 리젝 사유**

**영향:**
- 로그인 정보, 개인정보, 채팅 메시지가 평문으로 전송
- 중간자 공격(MITM) 취약
- 사용자 데이터 유출 위험

**해결 방법:**
1. **서버에 SSL/TLS 인증서 설치 (최우선)**
2. 모든 HTTP URL을 HTTPS로 변경
3. AndroidManifest.xml에서 `usesCleartextTraffic` 제거
4. Network Security Config 설정:

```xml
<!-- AndroidManifest.xml -->
<application
    android:networkSecurityConfig="@xml/network_security_config">
```

```xml
<!-- android/app/src/main/res/xml/network_security_config.xml -->
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <base-config cleartextTrafficPermitted="false">
        <trust-anchors>
            <certificates src="system" />
        </trust-anchors>
    </base-config>
</network-security-config>
```

---

### 2. 하드코딩된 API 키 및 비밀번호

**심각도:** 🔴 **CRITICAL - 보안 위협**

**노출된 자격증명:**

#### A. Naver Login 자격증명
**위치:** `android/app/src/main/res/values/strings.xml:3-7`
```xml
<string name="client_id">s_yh31NZAbQft8OWWaDg</string>
<string name="client_secret">47nJRZVhF4</string>
```

**위치:** `android/app/src/main/kotlin/com/itlab/saet/MainActivity.kt:160-162`
```kotlin
val clientId = "s_yh31NZAbQft8OWWaDg"
val clientSecret = "47nJRZVhF4"
```

#### B. Kakao App Key
```xml
<string name="kakao_app_key">602cc271e58cd684027eae8f220d8b14</string>
```

#### C. Firebase API Key
**위치:** `android/app/google-services.json:31`
```json
"current_key": "AIzaSyBwM8JGTnOGCb_jpQjSZRw0mFdIlSOYS_M"
```

#### D. Naver Map Client ID
```xml
<string name="ncp_map_client_id">dh0dodl8y9</string>
```

**위험:**
- APK 디컴파일 시 모든 키 노출
- 무단 API 사용 가능
- 서비스 악용 및 비용 발생 가능

**해결 방법:**
1. **모든 비밀키를 백엔드 서버로 이동**
2. OAuth 플로우를 서버사이드에서 처리
3. Android Keystore 사용 고려
4. MainActivity.kt의 하드코딩 제거 (160-162줄)
5. **즉시 노출된 모든 키 폐기 및 재발급**

---

### 3. 디버그 서명 키 사용

**심각도:** 🔴 **CRITICAL - 제출 차단**

**문제:**
**위치:** `android/app/build.gradle:36`
```gradle
buildTypes {
    release {
        signingConfig signingConfigs.debug  // ❌ 프로덕션에 디버그 키 사용
    }
}
```

**구글 플레이 정책:**
- 프로덕션 앱은 디버그 서명 키 사용 불가
- **100% 리젝됨**

**해결 방법:**

1. **프로덕션 키 생성:**
```bash
keytool -genkey -v -keystore trustjob-release.keystore \
  -alias trustjob -keyalg RSA -keysize 2048 -validity 10000
```

2. **key.properties 파일 생성** (`.gitignore`에 추가):
```properties
storePassword=<비밀번호>
keyPassword=<비밀번호>
keyAlias=trustjob
storeFile=../trustjob-release.keystore
```

3. **build.gradle 수정:**
```gradle
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile file(keystoreProperties['storeFile'])
            storePassword keystoreProperties['storePassword']
        }
    }

    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled true
            shrinkResources true
        }
    }
}
```

---

## ⚠️ 높은 우선순위 이슈

### 4. 백그라운드 위치 권한 미정당화

**심각도:** 🟠 **HIGH - 필수 설명 필요**

**문제:**
**위치:** `AndroidManifest.xml:11`
```xml
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />
```

**구글 정책:**
- 백그라운드 위치 사용은 수동 심사 대상
- 명확한 사용 이유 제시 필요
- 앱 내 명확한 안내 필수

**해결 방법:**
1. **필수가 아니면 제거 권장**
2. 필수인 경우:
   - Play Console Data Safety에서 상세 설명
   - 앱 내에 권한 요청 전 명확한 안내 팝업 표시
   - 포그라운드 위치와 별도로 요청

---

### 5. 코드 난독화 미설정

**심각도:** 🟠 **HIGH - 보안 취약**

**문제:**
- ProGuard/R8 난독화 미설정
- 앱 크기 불필요하게 큼
- 리버스 엔지니어링 취약

**해결 방법:**
```gradle
// android/app/build.gradle
buildTypes {
    release {
        minifyEnabled true
        shrinkResources true
        proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
    }
}
```

---

### 6. 과도한 디버그 로그

**심각도:** 🟠 **HIGH - 보안 위험**

**문제:**
- MainActivity.kt에 40개 이상의 디버그 로그
- 민감 정보 로깅 (토큰, 클라이언트 ID 등)
- 예시:
  ```kotlin
  Log.d("NaverLoginDebug", "🔑 Access token received")  // Line 173
  ```

**Flutter 코드에도 다수의 print 문:**
- `daily_match_success_popup.dart`: 272-359줄에 15개 이상의 print 문
  ```dart
  print('=== 수락 처리 시작 ===');
  print('matchId: $matchId');
  print('currentUserType: $currentUserType');
  ```

**해결 방법:**
1. 프로덕션 코드에서 모든 디버그 로그 제거
2. Flutter에서 조건부 로깅 사용:
   ```dart
   import 'package:flutter/foundation.dart';

   if (kDebugMode) {
     print('Debug message');
   }
   ```
3. Kotlin에서 BuildConfig 사용:
   ```kotlin
   if (BuildConfig.DEBUG) {
       Log.d("Tag", "Debug message")
   }
   ```

---

### 7. 인앱 결제 검증 부재

**심각도:** 🟠 **HIGH - 사기 방지 필수**

**문제:**
- 서버사이드 영수증 검증 없음
- 중복된 상품 ID
- 에러 처리 미흡

**해결 방법:**
서버사이드 검증 추가:
```dart
final response = await http.post(
  Uri.parse('https://your-server.com/verify-purchase'),
  body: {
    'receipt': p.verificationData.serverVerificationData,
    'productId': p.productID,
  }
);
```

---

## 🟡 중간 우선순위 이슈

### 8. Android App Bundle 미사용

**심각도:** 🟡 **MEDIUM - 필수 형식**

**문제:**
- 2021년 8월부터 신규 앱은 AAB 형식 필수
- APK 업로드는 더 이상 지원 안 함

**해결 방법:**
```bash
flutter build appbundle --release
```
파일 위치: `build/app/outputs/bundle/release/app-release.aab`

---

### 9. 저장소 권한 문제

**심각도:** 🟡 **MEDIUM**

**문제:**
```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
android:requestLegacyExternalStorage="true"  <!-- 더 이상 작동 안 함 -->
```

**해결 방법:**
1. `requestLegacyExternalStorage` 제거 (Android 11+에서 무시됨)
2. Android 13+에서는 `READ_MEDIA_IMAGES`만 사용
3. Scoped Storage 구현

---

### 10. 스크린샷 차단 기능

**심각도:** 🟡 **MEDIUM - UX 고려**

**문제:**
**위치:** `lib/main.dart:196-204`
```dart
await ScreenProtector.preventScreenshotOn();
await ScreenProtector.protectDataLeakageOn();
```

**우려:**
- 전체 앱에서 스크린샷 차단
- 접근성 기능 방해 가능
- 사용자 불편

**권장:**
- 민감한 화면에만 적용
- 전역 차단 제거 고려

---

## 📋 필수 제출 사항

### 1. 개인정보 처리방침

**상태:** ❌ **필수 - 없음**

**요구사항:**
- 개인/민감 정보 수집 앱은 필수
- HTTPS 도메인에 호스팅
- Play Console 및 앱 내에서 링크

**수집하는 데이터:**
- 위치 정보
- 개인 정보 (이름, 경력, 프로필)
- 금융 정보 (인앱 결제)
- 채팅 메시지
- 사진/동영상

**필요 내용:**
1. 데이터 수집 및 사용 목적
2. 제3자 공유 (네이버, 카카오, Google, Firebase)
3. 사용자 권리 (접근, 삭제, 내보내기)
4. 데이터 보관 정책
5. 연락처 정보
6. 한국어/영어 버전

---

### 2. Data Safety 양식

**Play Console에서 작성 필수:**

**수집하는 데이터:**
- ✅ 위치 데이터 (정확한 위치, 대략적 위치, 백그라운드 위치)
- ✅ 사진 및 동영상
- ✅ 개인 정보 (프로필, 고용 데이터)
- ✅ 금융 정보 (인앱 결제, 코인 시스템)
- ✅ 앱 활동 (사용자 상호작용, 매칭 기록)
- ✅ 기기 ID (FCM 토큰, 분석)

**데이터 사용 목적:**
- 앱 기능 제공
- 개인화
- 사기 방지, 보안, 규정 준수
- 계정 관리

**데이터 공유:**
- 제3자 공유 여부 명시 (네이버, 카카오, Google, Firebase)

**보안 관행:**
- ❌ 전송 중 암호화 (현재 HTTP 사용)
- ✅ 저장 시 암호화 (해당되는 경우)
- ✅ 사용자가 데이터 삭제 요청 가능 (구현 필요)

---

## ✅ 통과한 요구사항

### 기술적 요구사항 준수

1. ✅ **Target SDK:** 36 (Android 15) - 최신
2. ✅ **64비트 지원:** Flutter 기본 제공
3. ✅ **패키지명:** com.itlab.saet - 유효
4. ✅ **Firebase 통합:** 정상 설정됨
5. ✅ **Google Play Services:** 4.4.2 - 최신
6. ✅ **Kotlin:** 2.1.0 - 최신
7. ✅ **Gradle:** 8.7.3 - 최신

---

## 📝 수정 체크리스트

### 🔴 즉시 수정 (제출 차단)

- [ ] **모든 HTTP를 HTTPS로 전환** (서버 SSL 인증서 설치)
- [ ] **프로덕션 서명 키 설정** (디버그 키 제거)
- [ ] **하드코딩된 자격증명 제거** (백엔드로 이동)
- [ ] **usesCleartextTraffic 제거**

### 🟠 높은 우선순위

- [ ] **ProGuard/R8 난독화 활성화**
- [ ] **모든 디버그 로그 제거** (Kotlin + Dart)
- [ ] **서버사이드 결제 검증 구현**
- [ ] **백그라운드 위치 권한 재검토** (제거 또는 정당화)

### 🟡 중간 우선순위

- [ ] **AAB 형식으로 빌드**
- [ ] **requestLegacyExternalStorage 제거**
- [ ] **스크린샷 차단 기능 재검토**
- [ ] **deprecated 플래그 업데이트**

### 📋 문서 작업

- [ ] **개인정보 처리방침 작성 및 게시**
- [ ] **Play Console Data Safety 양식 작성**
- [ ] **앱 설명 및 스크린샷 준비**
- [ ] **연령 등급 설정**

---

## 🧪 제출 전 테스트

### 보안 테스트
- [ ] HTTPS 연결 정상 작동 확인
- [ ] ProGuard 활성화 후 테스트
- [ ] 로그에 민감 정보 없음 확인

### 권한 테스트
- [ ] Android 13+ 런타임 권한 테스트
- [ ] 백그라운드 위치 프롬프트 확인 (유지 시)
- [ ] 알림 권한 테스트

### 결제 테스트
- [ ] 모든 IAP 플로우 테스트
- [ ] 구매 복원 테스트
- [ ] 환불 시나리오 테스트

### 기기 테스트
- [ ] Android 11, 12, 13, 14, 15 테스트
- [ ] 다양한 화면 크기 테스트
- [ ] 한국어/영어 로케일 테스트

---

## ⏱️ 예상 일정

| 작업 | 예상 기간 |
|------|-----------|
| **치명적 이슈 수정** | 2-3주 |
| - HTTPS 마이그레이션 | 1주 |
| - 서명 키 설정 | 1-2일 |
| - 자격증명 보안화 | 3-5일 |
| **높은 우선순위 이슈** | 1주 |
| - 난독화 설정 | 1-2일 |
| - 로그 정리 | 2-3일 |
| - 결제 검증 | 2-3일 |
| **중간 우선순위 이슈** | 3-5일 |
| **문서 작업** | 1주 |
| - 개인정보 처리방침 | 3-4일 |
| - Data Safety 양식 | 1-2일 |

**전체 예상 기간:** 4-5주

---

## 🎯 우선순위 액션 플랜

### 1주차: 치명적 이슈 해결
1. **서버 HTTPS 설정**
   - SSL/TLS 인증서 구매/설치
   - 서버 설정 변경
   - 테스트

2. **앱 코드 HTTPS 전환**
   - 모든 HTTP URL → HTTPS 변경
   - usesCleartextTraffic 제거
   - Network Security Config 설정

3. **프로덕션 서명 키 생성**
   - Keystore 생성
   - build.gradle 설정
   - 테스트 빌드

### 2주차: 보안 강화
1. **자격증명 보안화**
   - 백엔드 OAuth 구현
   - 하드코딩 제거
   - 키 폐기 및 재발급

2. **난독화 설정**
   - ProGuard 설정
   - 테스트

3. **디버그 로그 제거**
   - Kotlin 로그 제거
   - Dart print 문 제거

### 3주차: 정책 준수
1. **개인정보 처리방침 작성**
2. **Data Safety 양식 작성**
3. **권한 재검토 및 수정**

### 4주차: 최종 테스트 및 제출
1. **전체 기능 테스트**
2. **보안 테스트**
3. **AAB 빌드**
4. **Play Console 업로드**

---

## 📚 참고 자료

- [Google Play Console](https://play.google.com/console)
- [Google Play 정책 센터](https://play.google.com/about/developer-content-policy/)
- [Android 개발자 문서](https://developer.android.com/distribute/play-policies)
- [Flutter 프로덕션 배포](https://docs.flutter.dev/deployment/android)
- [App Signing 가이드](https://developer.android.com/studio/publish/app-signing)
- [Data Safety 가이드](https://support.google.com/googleplay/android-developer/answer/10787469)

---

## 🔑 핵심 요약

### 현재 상태
❌ **심의 통과 불가** - 3개 치명적 이슈로 인해 제출 즉시 거부됨

### 가장 시급한 작업
1. 🔴 **HTTPS 전환** (서버 + 앱)
2. 🔴 **프로덕션 서명 키 설정**
3. 🔴 **하드코딩 자격증명 제거**
4. 📋 **개인정보 처리방침 작성**

### 예상 결과
위의 치명적 이슈를 모두 해결하고, 높은 우선순위 이슈까지 수정하면 **4-5주 후 심의 통과 가능**

---

**작성일:** 2025년 10월 12일
**다음 리뷰:** 치명적 이슈 수정 후
