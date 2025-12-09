# 브랜치 푸시/풀 가이드

## 📋 브랜치 구성

- **main** = Real (Production) 브랜치
- **qa** = QA (테스트) 브랜치

---

## 🔄 Real(main) 브랜치 작업

### 현재 브랜치 확인
```bash
git branch --show-current
```

### Real 브랜치로 전환
```bash
git checkout main
```

### Real 브랜치 최신화 (Pull)
```bash
# 1. Real 브랜치로 전환
git checkout main

# 2. 원격 저장소에서 최신 코드 가져오기
git pull origin main
```

### Real 브랜치에 푸시 (Push)
```bash
# 1. 변경사항 확인
git status

# 2. 변경사항 추가
git add .

# 3. 커밋
git commit -m "작업 내용 설명"

# 4. 원격 저장소에 푸시
git push origin main
```

---

## 🔄 QA 브랜치 작업

### QA 브랜치로 전환
```bash
git checkout qa
```

### QA 브랜치 최신화 (Pull)
```bash
# 1. QA 브랜치로 전환
git checkout qa

# 2. 원격 저장소에서 최신 코드 가져오기
git pull origin qa
```

### QA 브랜치에 푸시 (Push)
```bash
# 1. 변경사항 확인
git status

# 2. 변경사항 추가
git add .

# 3. 커밋
git commit -m "작업 내용 설명"

# 4. 원격 저장소에 푸시
git push origin qa
```

---

## 🔀 브랜치 간 변경사항 전달

### QA → Real(main)로 전달

#### 방법 1: Merge (직접 병합)
```bash
# 1. QA에서 작업 완료 및 푸시
git checkout qa
git add .
git commit -m "QA 작업 완료"
git push origin qa

# 2. Real(main) 브랜치로 전환
git checkout main

# 3. Real 브랜치 최신화
git pull origin main

# 4. QA 브랜치를 Real에 병합
git merge qa

# 5. Real 브랜치에 푸시
git push origin main
```

#### 방법 2: Pull Request (GitHub 사용 시 권장)
```bash
# 1. QA에서 작업 완료 및 푸시
git checkout qa
git add .
git commit -m "QA 작업 완료"
git push origin qa

# 2. GitHub에서 Pull Request 생성
# https://github.com/KGQAJH/trustjob_real/compare/main...qa
# → "Create Pull Request" 클릭
# → 리뷰 후 "Merge pull request" 클릭
```

### Real(main) → QA로 전달

```bash
# 1. Real에서 작업 완료 및 푸시
git checkout main
git add .
git commit -m "Real 작업 완료"
git push origin main

# 2. QA 브랜치로 전환
git checkout qa

# 3. QA 브랜치 최신화
git pull origin qa

# 4. Real 브랜치를 QA에 병합
git merge main

# 5. QA 브랜치에 푸시
git push origin qa
```

---

## 📝 실전 예시

### 시나리오 1: QA에서 기능 개발 후 Real에 반영

```bash
# 1. QA 브랜치에서 작업
git checkout qa
# ... 코드 작성 ...

# 2. QA에 커밋 및 푸시
git add .
git commit -m "새 기능 추가"
git push origin qa

# 3. Real 브랜치로 전환 및 병합
git checkout main
git pull origin main
git merge qa
git push origin main
```

### 시나리오 2: Real에서 버그 수정 후 QA에도 반영

```bash
# 1. Real 브랜치에서 버그 수정
git checkout main
# ... 버그 수정 ...

# 2. Real에 커밋 및 푸시
git add .
git commit -m "버그 수정"
git push origin main

# 3. QA 브랜치로 전환 및 병합
git checkout qa
git pull origin qa
git merge main
git push origin qa
```

---

## ⚠️ 주의사항

### 브랜치 전환 전 확인
```bash
# 현재 변경사항 확인
git status

# 변경사항이 있다면:
# 1. 커밋하기
git add .
git commit -m "작업 내용"

# 또는 2. 임시 저장 (stash)
git stash
```

### 브랜치 전환 후 필수 작업
```bash
# 브랜치 전환 후
git checkout qa  # 또는 main

# 1. 최신 코드 가져오기
git pull origin qa  # 또는 main

# 2. 의존성 업데이트 (변경사항이 있을 수 있음)
flutter pub get
```

---

## 🚀 빠른 참조

### 현재 브랜치 확인
```bash
git branch --show-current
```

### Real 브랜치 작업
```bash
git checkout main
git pull origin main    # 최신화
git push origin main    # 푸시
```

### QA 브랜치 작업
```bash
git checkout qa
git pull origin qa      # 최신화
git push origin qa      # 푸시
```

### QA → Real 병합
```bash
git checkout main
git pull origin main
git merge qa
git push origin main
```

### Real → QA 병합
```bash
git checkout qa
git pull origin qa
git merge main
git push origin qa
```

---

## 💡 팁

1. **항상 Pull 먼저**: 브랜치 전환 후 `git pull`로 최신화
2. **작업 전 확인**: `git status`로 현재 상태 확인
3. **커밋 메시지**: 명확한 커밋 메시지 작성
4. **충돌 해결**: 병합 시 충돌 발생 시 해결 후 커밋

