# Windows PowerShell 사용 가이드

## ⚠️ 중요: PowerShell에서 명령어 사용법

PowerShell에서는 백슬래시(`\`)가 줄바꿈이 아닌 이스케이프 문자로 해석됩니다.
따라서 **모든 명령어를 한 줄로 작성**해야 합니다.

---

## ✅ 올바른 사용법

### Production 환경

#### 실행
```powershell
flutter run --release --dart-define=ENVIRONMENT=prod --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

#### 빌드
```powershell
flutter build apk --release --dart-define=ENVIRONMENT=prod --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

### QA 환경

#### 실행
```powershell
flutter run --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61
```

#### 빌드
```powershell
flutter build apk --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61
```

#### 빌드 (스크립트 사용 - 권장)
```powershell
scripts\build_qa.bat android
```

---

## ❌ 잘못된 사용법 (PowerShell에서 오류 발생)

```powershell
# 이렇게 하면 오류 발생!
flutter run --release \
  --dart-define=ENVIRONMENT=qa \
  --dart-define=API_BASE_URL=https://52.79.203.61
```

**오류 메시지:**
```
단항 연산자 '--' 뒤에 식이 없습니다.
```

---

## 💡 PowerShell에서 여러 줄로 작성하는 방법

PowerShell에서 여러 줄로 명령어를 작성하려면 **백틱(`)**을 사용합니다:

```powershell
flutter run --release `
  --dart-define=ENVIRONMENT=qa `
  --dart-define=API_BASE_URL=https://52.79.203.61
```

하지만 **한 줄로 작성하는 것이 더 간단하고 안전**합니다.

---

## 🚀 빠른 참조

### QA 실행 (가장 간단)
```powershell
flutter run --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61
```

### QA 빌드 (가장 간단)
```powershell
scripts\build_qa.bat android
```

### Production 실행
```powershell
flutter run --release --dart-define=ENVIRONMENT=prod --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

### Production 빌드
```powershell
flutter build apk --release --dart-define=ENVIRONMENT=prod --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

---

## 📝 공통 명령어 (PowerShell에서도 동일)

```powershell
# 의존성 설치
flutter pub get

# 클린 빌드
flutter clean
flutter pub get

# 현재 상태 확인
git status

# 브랜치 전환
git checkout main
git checkout qa
```


