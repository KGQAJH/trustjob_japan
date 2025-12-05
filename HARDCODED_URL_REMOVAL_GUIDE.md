# 하드코딩된 API URL 제거 가이드

## 📋 개요

프로젝트 전체에서 하드코딩된 API URL을 `AppConfig.apiBaseUrl`로 변경해야 합니다.

**대상 URL:**
- `https://api.itlab.io.kr` (Production)
- `52.79.203.61` (QA)

**변경 방법:**
```dart
// 변경 전
Uri.parse('https://api.itlab.io.kr/ping')

// 변경 후
import '../config/app_config.dart';
Uri.parse('${AppConfig.apiBaseUrl}/ping')
```

---

## 🔍 검색 방법

### Windows PowerShell
```powershell
# 하드코딩된 Production URL 찾기
Select-String -Path "lib\**\*.dart" -Pattern "https://api\.itlab\.io\.kr" -Recurse

# 하드코딩된 QA URL 찾기
Select-String -Path "lib\**\*.dart" -Pattern "52\.79\.203\.61" -Recurse
```

### Linux/Mac
```bash
# 하드코딩된 Production URL 찾기
grep -r "https://api.itlab.io.kr" lib --include="*.dart"

# 하드코딩된 QA URL 찾기
grep -r "52.79.203.61" lib --include="*.dart"
```

---

## ✅ 이미 수정된 파일

1. `lib/config/app_config.dart` - 환경별 URL 자동 설정
2. `lib/services/socket_service.dart` - AppConfig 사용
3. `lib/ads/ads_repository.dart` - AppConfig 사용
4. `lib/main_common.dart` - AppConfig 사용

---

## 📝 수정이 필요한 주요 파일 (예시)

### 1. lib/main.dart
```dart
// 변경 전
Uri.parse('https://api.itlab.io.kr/ping')
Uri.parse('https://api.itlab.io.kr/fcm_token/register')

// 변경 후
import 'config/app_config.dart';
Uri.parse('${AppConfig.apiBaseUrl}/ping')
Uri.parse('${AppConfig.apiBaseUrl}/fcm_token/register')
```

### 2. API 서비스 파일들
- `lib/api/services/ocr_service.dart`
- `lib/api/naverlogin.dart`
- `lib/api/applelogin.dart`
- `lib/api/googlelogin.dart`
- `lib/api/kakaologin.dart`

### 3. 페이지 파일들
- `lib/option/my_info_page.dart`
- `lib/cash/SubscriptionPage.dart`
- `lib/cash/SubscriptionPageUser.dart`
- `lib/comunity/chat_detail_page.dart`
- `lib/comunity/chat_main_page.dart`
- 기타 모든 API 호출하는 파일

---

## 🔧 수정 패턴

### 패턴 1: Uri.parse
```dart
// 변경 전
final url = Uri.parse('https://api.itlab.io.kr/endpoint');

// 변경 후
import '../config/app_config.dart';
final url = Uri.parse('${AppConfig.apiBaseUrl}/endpoint');
```

### 패턴 2: 문자열 연결
```dart
// 변경 전
final url = 'https://api.itlab.io.kr/endpoint';

// 변경 후
import '../config/app_config.dart';
final url = '${AppConfig.apiBaseUrl}/endpoint';
```

### 패턴 3: 상수 정의
```dart
// 변경 전
const String kApiBase = 'https://api.itlab.io.kr';

// 변경 후
import '../config/app_config.dart';
final String kApiBase = AppConfig.apiBaseUrl;
```

---

## ⚠️ 주의사항

1. **Import 추가**: `AppConfig`를 사용하는 파일에는 반드시 import 추가
   ```dart
   import '../config/app_config.dart';
   // 또는 상대 경로에 맞게 조정
   ```

2. **const → final**: `const String`을 사용하던 경우 `final String`으로 변경
   - `AppConfig.apiBaseUrl`은 런타임에 결정되므로 const 불가

3. **테스트**: 수정 후 각 환경에서 테스트 필수
   - QA 환경: `flutter run --flavor=qa -t lib/main_qa.dart`
   - Real 환경: `flutter run --flavor=real -t lib/main_real.dart`

---

## 📊 진행 상황

- **총 파일 수**: 115개
- **수정 완료**: 4개
- **남은 작업**: 111개

---

## 🚀 빠른 수정 스크립트 (참고용)

### PowerShell (Windows)
```powershell
# 주의: 백업 후 실행
Get-ChildItem -Path lib -Filter *.dart -Recurse | ForEach-Object {
    $content = Get-Content $_.FullName -Raw
    if ($content -match 'https://api\.itlab\.io\.kr') {
        Write-Host "Found in: $($_.FullName)"
    }
}
```

### Linux/Mac
```bash
# 주의: 백업 후 실행
find lib -name "*.dart" -exec grep -l "https://api.itlab.io.kr" {} \;
```

---

## ✅ 체크리스트

각 파일 수정 시:
- [ ] `AppConfig` import 추가
- [ ] 하드코딩된 URL을 `AppConfig.apiBaseUrl`로 변경
- [ ] `const` → `final` 변경 (필요시)
- [ ] 컴파일 오류 확인
- [ ] QA/Real 환경에서 테스트


