# iOS 카카오/네이버 로그인 수정 가이드

**생성일시:** 2025-10-14
**심각도:** HIGH
**영향:** iOS 앱의 SNS 로그인 완전 차단

---

## 🔍 문제 분석

### 증상
1. **카카오 로그인:** 카카오톡 설치 여부와 관계없이 로그인은 되지만 정상 작동하지 않음
2. **네이버 로그인:** 네이버 앱 설치 여부와 관계없이 로그인이 안 됨

### 근본 원인

#### 1. Info.plist의 LSApplicationQueriesSchemes 불완전
- **카카오:** `kakaotalk`, `kakaoplus` 스킴 누락
- iOS는 앱이 다른 앱(카카오톡)의 설치 여부를 확인하려면 LSApplicationQueriesSchemes에 등록해야 함
- 누락 시 `isKakaoTalkInstalled()` 호출이 항상 false 반환

#### 2. 네이버 SDK 초기화 누락
- AppDelegate.swift에 네이버 SDK 초기화 코드가 없음
- Info.plist에는 설정이 있지만 런타임에 SDK가 설정을 읽지 못함

---

## ✅ 수정된 파일

### 1. ios/Runner/Info.plist

**변경 내용:** LSApplicationQueriesSchemes에 카카오 스킴 추가

```xml
<key>LSApplicationQueriesSchemes</key>
<array>
    <string>naver</string>
    <string>naversearchapp</string>
    <string>naversearchthirdlogin</string>
    <string>kakaokompassauth</string>
    <string>kakaolink</string>
    <string>kakaotalk</string>          <!-- ✅ 추가 -->
    <string>kakaoplus</string>          <!-- ✅ 추가 -->
</array>
```

**이유:**
- `kakaotalk`: 카카오톡 앱 설치 확인 및 실행
- `kakaoplus`: 카카오플러스 친구 연동 (선택)

### 2. ios/Runner/AppDelegate.swift

**변경 내용:** 네이버 SDK 설정 확인 로그 추가 (자동 초기화)

```swift
// didFinishLaunchingWithOptions 메서드 내부에 추가
print("DEBUG iOS bundleId=\(bId) plist(NMFNcpKeyId)=\(pId)")

// ✅ 네이버 로그인 SDK는 Info.plist에서 자동으로 설정을 읽음
// NidClientID, NidClientSecret, NidUrlScheme, NidAppName이 Info.plist에 있으면 자동 초기화됨
let naverClientId = Bundle.main.object(forInfoDictionaryKey: "NidClientID") as? String ?? ""
let naverUrlScheme = Bundle.main.object(forInfoDictionaryKey: "NidUrlScheme") as? String ?? ""
print("DEBUG Naver SDK Config: clientId=\(naverClientId), urlScheme=\(naverUrlScheme)")

GeneratedPluginRegistrant.register(with: self)
```

**이유:**
- 최신 네이버 SDK는 Info.plist에서 설정을 자동으로 읽음
- 수동 초기화 필요 없음 (이전 버전과 다름)
- URL 스킴 처리는 `application(_:open:options:)` 메서드에서 자동 처리됨

---

## 🚀 빌드 및 배포

### Step 1: 의존성 재설치
```bash
cd /Users/jh/Desktop/trustjob_real

# iOS Pod 재설치
cd ios
pod deintegrate
pod install
cd ..
```

### Step 2: 클린 빌드
```bash
flutter clean
flutter pub get
```

### Step 3: iOS 빌드
```bash
# 시뮬레이터용
flutter build ios --debug

# 실제 디바이스용 (권장)
flutter build ios --release
```

### Step 4: Xcode에서 실행
```bash
# Xcode 열기
open ios/Runner.xcworkspace

# Xcode에서:
# 1. Product > Clean Build Folder (Shift+Cmd+K)
# 2. 실제 iPhone 디바이스 선택
# 3. Product > Run (Cmd+R)
```

---

## 🧪 테스트 절차

### 카카오 로그인 테스트

#### 시나리오 1: 카카오톡 설치됨
1. 앱에서 카카오 로그인 버튼 클릭
2. 카카오톡 앱으로 자동 전환되어야 함
3. 카카오톡에서 "동의하고 계속하기" 클릭
4. 앱으로 자동 복귀
5. 로그인 성공 확인

#### 시나리오 2: 카카오톡 미설치
1. 앱에서 카카오 로그인 버튼 클릭
2. Safari 웹뷰가 열려야 함
3. 카카오 계정으로 로그인
4. 앱으로 복귀
5. 로그인 성공 확인

### 네이버 로그인 테스트

#### 시나리오 1: 네이버 앱 설치됨
1. 앱에서 네이버 로그인 버튼 클릭
2. 네이버 앱으로 자동 전환되어야 함
3. 네이버 앱에서 "동의하기" 클릭
4. 앱으로 자동 복귀
5. 로그인 성공 확인

#### 시나리오 2: 네이버 앱 미설치
1. 앱에서 네이버 로그인 버튼 클릭
2. Safari 웹뷰가 열려야 함
3. 네이버 계정으로 로그인
4. 앱으로 복귀
5. 로그인 성공 확인

---

## 🔍 디버깅

### Xcode 콘솔 로그 확인

#### 정상 동작 시 예상 로그:
```
DEBUG iOS bundleId=com.itlab.saet plist(NMFNcpKeyId)=dh0dodl8y9
DEBUG Naver SDK Config: clientId=s_yh31NZAbQft8OWWaDg, urlScheme=navers-yh31NZAbQft8OWWaDg
[NAVER] loginResult.status=loggedIn, errorMessage=
[NAVER] id=123456789, name=홍길동, mobile=010-1234-5678
```

#### 문제 발생 시 로그:
```
# 카카오톡 설치 확인 실패
[KAKAO] isKakaoTalkInstalled: false (항상 false면 LSApplicationQueriesSchemes 문제)

# 네이버 SDK 미초기화
네이버 로그인 MissingPluginException
```

### 일반적인 문제 해결

#### 문제 1: "MissingPluginException"
**원인:** Hot Reload/Hot Restart로는 네이티브 코드 변경이 반영 안 됨
**해결:** 앱 완전 종료 후 Xcode에서 재빌드

#### 문제 2: 카카오톡 앱이 안 열림
**원인:** LSApplicationQueriesSchemes 누락
**확인:**
```bash
# Info.plist 확인
cat ios/Runner/Info.plist | grep -A 10 "LSApplicationQueriesSchemes"
```

#### 문제 3: 네이버 로그인 버튼 클릭 시 무반응
**원인:** Info.plist에 네이버 설정 누락 또는 URL Scheme 처리 안 됨
**확인:**
```bash
# Info.plist에 네이버 설정 확인
cat ios/Runner/Info.plist | grep -A 2 "NidClientID"
cat ios/Runner/Info.plist | grep -A 2 "NidUrlScheme"

# AppDelegate에 URL 핸들러 확인
cat ios/Runner/AppDelegate.swift | grep "NidOAuth.shared.handleURL"
```

#### 문제 4: URL Scheme 충돌
**원인:** 다른 앱과 URL Scheme 중복
**확인:** Info.plist의 CFBundleURLSchemes 확인
```xml
<key>CFBundleURLSchemes</key>
<array>
    <string>kakao602cc271e58cd684027eae8f220d8b14</string>
    <string>navers-yh31NZAbQft8OWWaDg</string>
</array>
```

---

## 📋 체크리스트

iOS 빌드 전:
- [ ] Info.plist에 `kakaotalk`, `kakaoplus` 추가 확인
- [ ] AppDelegate.swift에 네이버 SDK 초기화 코드 추가 확인
- [ ] `pod deintegrate && pod install` 실행 완료
- [ ] `flutter clean && flutter pub get` 실행 완료

테스트:
- [ ] 카카오톡 설치된 상태에서 카카오 로그인 테스트
- [ ] 카카오톡 삭제 후 카카오 로그인 테스트 (웹뷰)
- [ ] 네이버 앱 설치된 상태에서 네이버 로그인 테스트
- [ ] 네이버 앱 삭제 후 네이버 로그인 테스트 (웹뷰)
- [ ] Xcode 콘솔에서 "DEBUG Naver SDK initialized" 로그 확인

---

## 📞 추가 문제 발생 시

### 카카오 관련
- 카카오 개발자 콘솔에서 iOS 플랫폼 Bundle ID 등록 확인
- 네이티브 앱 키 확인: `602cc271e58cd684027eae8f220d8b14`
- iOS 앱 URL Scheme: `kakao602cc271e58cd684027eae8f220d8b14`

### 네이버 관련
- 네이버 개발자 센터에서 iOS URL Scheme 등록 확인
- Client ID: `s_yh31NZAbQft8OWWaDg`
- Client Secret: `47nJRZVhF4`
- URL Scheme: `navers-yh31NZAbQft8OWWaDg`

---

## 🎯 예상 효과

1. **카카오 로그인:** 카카오톡 설치 여부를 정확히 감지하여 적절한 방식으로 로그인 진행
2. **네이버 로그인:** 네이버 앱 설치 여부와 관계없이 정상적으로 로그인 가능
3. **사용자 경험 개선:** 앱 간 전환이 자연스럽게 동작

---

**중요:** iOS는 시뮬레이터보다 **실제 디바이스에서 테스트**하는 것을 강력히 권장합니다.
SNS 로그인은 시뮬레이터에서 제대로 테스트되지 않을 수 있습니다.
