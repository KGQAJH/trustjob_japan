# 빌드 및 실행 가이드

## 📋 환경별 실행 방법

### QA 환경 실행

#### Android
```bash
flutter run --flavor=qa -t lib/main_qa.dart
```

#### iOS
```bash
flutter run --flavor=qa -t lib/main_qa.dart
```

#### Windows PowerShell (한 줄로)
```powershell
flutter run --flavor=qa -t lib/main_qa.dart
```

---

### Real(Production) 환경 실행

#### Android
```bash
flutter run --flavor=real -t lib/main_real.dart
```

#### iOS
```bash
flutter run --flavor=real -t lib/main_real.dart
```

#### Windows PowerShell (한 줄로)
```powershell
flutter run --flavor=real -t lib/main_real.dart
```

---

## 🏗️ 환경별 빌드 방법

### QA 환경 빌드

#### Android APK
```bash
flutter build apk --release --flavor=qa -t lib/main_qa.dart
```

#### Android AAB (Google Play 업로드용)
```bash
flutter build appbundle --release --flavor=qa -t lib/main_qa.dart
```

#### iOS
```bash
flutter build ios --release --flavor=qa -t lib/main_qa.dart
```

#### 스크립트 사용 (권장)
```bash
# Windows
scripts\build_qa.bat android

# Linux/Mac
./scripts/build_qa.sh android
```

---

### Real(Production) 환경 빌드

#### Android APK
```bash
flutter build apk --release --flavor=real -t lib/main_real.dart
```

#### Android AAB (Google Play 업로드용)
```bash
flutter build appbundle --release --flavor=real -t lib/main_real.dart
```

#### iOS
```bash
flutter build ios --release --flavor=real -t lib/main_real.dart
```

---

## 🚀 빠른 참조

### QA 실행 (가장 간단)
```bash
flutter run --flavor=qa -t lib/main_qa.dart
```

### Real 실행 (가장 간단)
```bash
flutter run --flavor=real -t lib/main_real.dart
```

### QA 빌드 (가장 간단)
```bash
# Windows
scripts\build_qa.bat android

# Linux/Mac
./scripts/build_qa.sh android
```

### Real 빌드 (가장 간단)
```bash
flutter build apk --release --flavor=real -t lib/main_real.dart
```

---

## 📱 디버그 모드 실행

### QA 디버그 모드
```bash
flutter run --flavor=qa -t lib/main_qa.dart --debug
```

### Real 디버그 모드
```bash
flutter run --flavor=real -t lib/main_real.dart --debug
```

---

## 🔧 빌드 옵션

### 특정 디바이스 선택
```bash
# 연결된 디바이스 목록 확인
flutter devices

# 특정 디바이스에 실행
flutter run --flavor=qa -t lib/main_qa.dart -d <device-id>
```

### 프로파일 모드 실행
```bash
flutter run --flavor=qa -t lib/main_qa.dart --profile
```

---

## ⚠️ 중요 사항

### 1. Flavor 필수
- `--flavor=qa` 또는 `--flavor=real` 반드시 지정
- Flavor에 따라 자동으로 API URL이 설정됨

### 2. Target 파일 필수
- QA: `-t lib/main_qa.dart`
- Real: `-t lib/main_real.dart`

### 3. 기존 명령어 사용 금지
```bash
# ❌ 이렇게 하면 안 됨
flutter run --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=...

# ✅ 올바른 방법
flutter run --flavor=qa -t lib/main_qa.dart
```

---

## 📝 VS Code에서 실행

### Launch Configuration 설정

`.vscode/launch.json` 파일에 다음 설정 추가:

```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "QA (Android)",
      "request": "launch",
      "type": "dart",
      "args": [
        "--flavor=qa",
        "-t",
        "lib/main_qa.dart"
      ]
    },
    {
      "name": "QA (iOS)",
      "request": "launch",
      "type": "dart",
      "args": [
        "--flavor=qa",
        "-t",
        "lib/main_qa.dart"
      ]
    },
    {
      "name": "Real (Android)",
      "request": "launch",
      "type": "dart",
      "args": [
        "--flavor=real",
        "-t",
        "lib/main_real.dart"
      ]
    },
    {
      "name": "Real (iOS)",
      "request": "launch",
      "type": "dart",
      "args": [
        "--flavor=real",
        "-t",
        "lib/main_real.dart"
      ]
    }
  ]
}
```

### 사용 방법
1. VS Code에서 F5 키 누르기
2. 또는 디버그 패널에서 원하는 환경 선택

---

## 🎯 Android Studio에서 실행

### Run Configuration 설정

1. **Run → Edit Configurations...**
2. **+ 버튼 클릭 → Flutter**
3. 설정:
   - **Name**: QA (Android)
   - **Dart entrypoint**: `lib/main_qa.dart`
   - **Additional run args**: `--flavor=qa`
4. **Apply → OK**

### 사용 방법
- Run Configuration 드롭다운에서 선택 후 실행

---

## 🔍 문제 해결

### 오류: "No flavors found"
```bash
# Android 프로젝트 동기화
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
```

### 오류: "Target file not found"
```bash
# 파일 존재 확인
ls lib/main_qa.dart
ls lib/main_real.dart

# 파일이 없다면 생성 확인
```

### 빌드 실패 시
```bash
# 클린 빌드
flutter clean
flutter pub get
flutter build apk --release --flavor=qa -t lib/main_qa.dart
```

---

## 📊 환경별 설정 자동 적용

### QA 환경
- API URL: `https://52.79.203.61`
- 앱 이름: "사잇 QA"
- 패키지명: `com.itlab.saet.qa`

### Real 환경
- API URL: `https://api.itlab.io.kr`
- 앱 이름: "사잇"
- 패키지명: `com.itlab.saet`

---

## 💡 팁

1. **빠른 실행**: 스크립트 사용 권장
   ```bash
   scripts\build_qa.bat android
   ```

2. **환경 확인**: 앱 실행 시 로그에서 환경 확인
   ```
   ===== 앱 시작 [QA] =====
   API URL: https://52.79.203.61
   ```

3. **동시 설치**: QA와 Real 앱을 동시에 설치 가능 (패키지명이 다름)


