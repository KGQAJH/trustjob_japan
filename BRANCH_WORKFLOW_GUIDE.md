# 브랜치 전환 및 환경별 빌드 가이드

## 📋 브랜치 구성

- **main** = Production (실서버)
- **qa** = QA (테스트 서버)

---

## 🔄 브랜치 전환 방법

### 1. QA에서 작업 완료 후 → Real(main)로 푸시

#### 방법 A: Merge (권장)
```bash
# 1. 현재 qa 브랜치에서 작업 완료 및 커밋
git add .
git commit -m "작업 내용"

# 2. qa 브랜치를 원격에 푸시
git push origin qa

# 3. main 브랜치로 전환
git checkout main

# 4. main 브랜치 최신화
git pull origin main

# 5. qa 브랜치를 main에 병합
git merge qa

# 6. main 브랜치를 원격에 푸시
git push origin main
```

#### 방법 B: Pull Request (GitHub 사용 시 권장)
```bash
# 1. qa 브랜치에서 작업 완료 및 푸시
git add .
git commit -m "작업 내용"
git push origin qa

# 2. GitHub에서 Pull Request 생성
# https://github.com/KGQAJH/trustjob_real/compare/main...qa
# → "Create Pull Request" 클릭
# → 리뷰 후 "Merge pull request" 클릭
```

### 2. Real(main)에서 작업 완료 후 → QA로 전환

```bash
# 1. 현재 main 브랜치에서 작업 완료 및 커밋
git add .
git commit -m "작업 내용"

# 2. main 브랜치를 원격에 푸시
git push origin main

# 3. qa 브랜치로 전환
git checkout qa

# 4. qa 브랜치 최신화
git pull origin qa

# 5. main 브랜치의 변경사항을 qa에 병합
git merge main

# 6. qa 브랜치를 원격에 푸시
git push origin qa
```

---

## 🏗️ 환경별 빌드 방법

### 현재 브랜치 확인
```bash
git branch --show-current
```

### Production (main 브랜치) 빌드

#### Android
```bash
# APK 빌드 (Linux/Mac)
flutter build apk --release \
  --dart-define=ENVIRONMENT=prod \
  --dart-define=API_BASE_URL=https://api.itlab.io.kr

# APK 빌드 (Windows PowerShell - 한 줄로)
flutter build apk --release --dart-define=ENVIRONMENT=prod --dart-define=API_BASE_URL=https://api.itlab.io.kr

# AAB 빌드 (Google Play 업로드용 - Linux/Mac)
flutter build appbundle --release \
  --dart-define=ENVIRONMENT=prod \
  --dart-define=API_BASE_URL=https://api.itlab.io.kr

# AAB 빌드 (Windows PowerShell - 한 줄로)
flutter build appbundle --release --dart-define=ENVIRONMENT=prod --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

#### iOS
```bash
# Linux/Mac
flutter build ios --release \
  --dart-define=ENVIRONMENT=prod \
  --dart-define=API_BASE_URL=https://api.itlab.io.kr

# Windows PowerShell (한 줄로)
flutter build ios --release --dart-define=ENVIRONMENT=prod --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

### QA (qa 브랜치) 빌드

#### Android
```bash
# APK 빌드 (Linux/Mac)
flutter build apk --release \
  --dart-define=ENVIRONMENT=qa \
  --dart-define=API_BASE_URL=https://52.79.203.61

# APK 빌드 (Windows PowerShell - 한 줄로)
flutter build apk --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61

# 또는 스크립트 사용 (권장)
scripts\build_qa.bat android
```

#### iOS
```bash
# Linux/Mac
flutter build ios --release \
  --dart-define=ENVIRONMENT=qa \
  --dart-define=API_BASE_URL=https://52.79.203.61

# Windows PowerShell (한 줄로)
flutter build ios --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61

# 또는 스크립트 사용
scripts\build_qa.sh ios
```

---

## 📱 환경별 명령어 사용법

### 1. `flutter run`

#### Production 환경 실행
```bash
# main 브랜치에서
git checkout main

# Linux/Mac
flutter run --release \
  --dart-define=ENVIRONMENT=prod \
  --dart-define=API_BASE_URL=https://api.itlab.io.kr

# Windows PowerShell (한 줄로)
flutter run --release --dart-define=ENVIRONMENT=prod --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

#### QA 환경 실행
```bash
# qa 브랜치에서
git checkout qa

# Linux/Mac
flutter run --release \
  --dart-define=ENVIRONMENT=qa \
  --dart-define=API_BASE_URL=https://52.79.203.61

# Windows PowerShell (한 줄로)
flutter run --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61
```

#### VS Code에서 실행
- 디버그 패널에서 "Production (Android)" 또는 "QA (Android)" 선택
- 또는 `.vscode/launch.json`에 설정된 환경 선택

### 2. `flutter pub get`

**환경과 무관하게 동일하게 사용:**
```bash
# 어떤 브랜치에서든 동일
flutter pub get
```

**주의사항:**
- 브랜치 전환 후 의존성 변경이 있을 수 있으므로 실행 권장
```bash
git checkout qa
flutter pub get  # 브랜치 전환 후 실행 권장
```

### 3. `flutter clean`

**환경과 무관하게 동일하게 사용:**
```bash
# 어떤 브랜치에서든 동일
flutter clean
```

**사용 시점:**
- 빌드 오류 발생 시
- 브랜치 전환 후 빌드 문제 발생 시
- 의존성 충돌 시

**사용 순서:**
```bash
flutter clean
flutter pub get
flutter run
```

### 4. `flutter build apk`

#### Production 빌드
```bash
# main 브랜치에서
git checkout main

# Linux/Mac
flutter build apk --release \
  --dart-define=ENVIRONMENT=prod \
  --dart-define=API_BASE_URL=https://api.itlab.io.kr

# Windows PowerShell (한 줄로)
flutter build apk --release --dart-define=ENVIRONMENT=prod --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

#### QA 빌드
```bash
# qa 브랜치에서
git checkout qa

# Linux/Mac
flutter build apk --release \
  --dart-define=ENVIRONMENT=qa \
  --dart-define=API_BASE_URL=https://52.79.203.61

# Windows PowerShell (한 줄로)
flutter build apk --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61

# 또는 스크립트 사용 (권장)
scripts\build_qa.bat android
```

---

## 🔧 실전 워크플로우 예시

### 시나리오 1: QA에서 기능 개발 후 Production 배포

```bash
# 1. qa 브랜치에서 작업
git checkout qa
# ... 코드 작성 ...

# 2. QA 환경에서 테스트
flutter run --release \
  --dart-define=ENVIRONMENT=qa \
  --dart-define=API_BASE_URL=https://52.79.203.61

# 3. QA 빌드 및 테스트
flutter build apk --release \
  --dart-define=ENVIRONMENT=qa \
  --dart-define=API_BASE_URL=https://52.79.203.61

# 4. 커밋 및 푸시
git add .
git commit -m "새 기능 추가"
git push origin qa

# 5. main 브랜치로 전환 및 병합
git checkout main
git pull origin main
git merge qa
git push origin main

# 6. Production 빌드
flutter build apk --release \
  --dart-define=ENVIRONMENT=prod \
  --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

### 시나리오 2: Production 버그 수정 후 QA에도 반영

```bash
# 1. main 브랜치에서 버그 수정
git checkout main
# ... 버그 수정 ...

# 2. Production 테스트
flutter run --release \
  --dart-define=ENVIRONMENT=prod \
  --dart-define=API_BASE_URL=https://api.itlab.io.kr

# 3. 커밋 및 푸시
git add .
git commit -m "버그 수정"
git push origin main

# 4. qa 브랜치로 전환 및 병합
git checkout qa
git pull origin qa
git merge main
git push origin qa

# 5. QA 환경에서도 테스트
flutter run --release \
  --dart-define=ENVIRONMENT=qa \
  --dart-define=API_BASE_URL=https://52.79.203.61
```

---

## ⚠️ 주의사항

### 1. 브랜치 전환 전 확인
```bash
# 현재 변경사항 확인
git status

# 변경사항이 있다면 커밋 또는 stash
git add .
git commit -m "작업 내용"
# 또는
git stash
```

### 2. 브랜치 전환 후 필수 작업
```bash
# 브랜치 전환 후
git checkout qa  # 또는 main

# 1. 최신 코드 가져오기
git pull origin qa  # 또는 main

# 2. 의존성 업데이트 (변경사항이 있을 수 있음)
flutter pub get

# 3. 필요시 클린 빌드
flutter clean
flutter pub get
```

### 3. 환경 변수 확인
- **Production**: `API_BASE_URL=https://api.itlab.io.kr`
- **QA**: `API_BASE_URL=https://52.79.203.61`

빌드 시 환경 변수를 반드시 지정하세요!

---

## 🚀 빠른 참조

### 현재 브랜치 확인
```bash
git branch --show-current
```

### 브랜치 전환
```bash
git checkout main  # Production
git checkout qa    # QA
```

### QA 빌드 (빠른 명령어)
```bash
# Windows
scripts\build_qa.bat android

# Linux/Mac
./scripts/build_qa.sh android
```

### Production 빌드 (빠른 명령어)
```bash
flutter build apk --release \
  --dart-define=ENVIRONMENT=prod \
  --dart-define=API_BASE_URL=https://api.itlab.io.kr
```

