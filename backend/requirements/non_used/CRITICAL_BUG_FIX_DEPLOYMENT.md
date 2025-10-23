# 🚨 카카오/네이버 로그인 500 에러 긴급 수정 배포 가이드

**생성일시:** 2025-10-14
**심각도:** CRITICAL
**영향:** 기존 사용자의 카카오/네이버 로그인 완전 차단

---

## 📋 문제 요약

### 발견된 버그
- **파일:** `backend/login_kakao.js` (라인 137-145)
- **파일:** `backend/login_naver.js` (라인 76-84)
- **증상:** HTTP 500 Internal Server Error
- **원인:** MySQL2 쿼리 결과 구조 분해(destructuring) 패턴 오류

### 기술적 원인
```javascript
// ❌ 잘못된 코드 (기존)
const [[{ eduCount }]] = await pool.query(...);

// MySQL2 pool.query()는 [rows, fields]를 반환
// rows = [{ eduCount: 0 }]
// rows[0][0]을 시도하면 undefined → TypeError
```

---

## 🔧 수정된 파일 (로컬)

### 1. backend/login_kakao.js
- **수정 라인:** 137-147
- **변경 내용:** 쿼리 결과 destructuring 패턴 수정
- **상태:** ✅ 로컬 수정 완료

### 2. backend/login_naver.js
- **수정 라인:** 76-86
- **변경 내용:** 동일한 패턴 수정
- **상태:** ✅ 로컬 수정 완료

### 3. backend/matching_user_corp.js
- **수정 내용:** 기업용 숏폼 기능 비활성화 (테이블 없음)
- **상태:** ✅ 로컬 수정 완료

---

## 🚀 배포 절차

### Step 1: 서버 접속
```bash
ssh ubuntu@15.165.253.125
cd /home/ubuntu/trustjob_server
```

### Step 2: 백업 생성 (중요!)
```bash
# 현재 파일들 백업
cp backend/login_kakao.js backend/login_kakao.js.backup_$(date +%Y%m%d_%H%M%S)
cp backend/login_naver.js backend/login_naver.js.backup_$(date +%Y%m%d_%H%M%S)
cp backend/matching_user_corp.js backend/matching_user_corp.js.backup_$(date +%Y%m%d_%H%M%S)
```

### Step 3: 파일 업로드

**방법 A: 로컬에서 SCP 사용 (추천)**
```bash
# 로컬 터미널에서 실행 (/Users/jh/Desktop/trustjob_real 디렉토리에서)
scp backend/login_kakao.js ubuntu@15.165.253.125:/home/ubuntu/trustjob_server/backend/
scp backend/login_naver.js ubuntu@15.165.253.125:/home/ubuntu/trustjob_server/backend/
scp backend/matching_user_corp.js ubuntu@15.165.253.125:/home/ubuntu/trustjob_server/backend/
```

**방법 B: 서버에서 직접 수정**
```bash
# 서버 터미널에서
nano /home/ubuntu/trustjob_server/backend/login_kakao.js

# 136-145 라인을 찾아서 아래와 같이 수정:
```

```javascript
// 수정 전 (삭제)
    const [[{ eduCount }]] = await pool.query(
      `SELECT COUNT(*) AS eduCount FROM user_education WHERE user_id = ?`,
      [userId]
    );

    const [[{ careerCount }]] = await pool.query(
      `SELECT COUNT(*) AS careerCount FROM user_career WHERE user_id = ?`,
      [userId]
    );

// 수정 후 (입력)
    const [eduRows] = await pool.query(
      `SELECT COUNT(*) AS eduCount FROM user_education WHERE user_id = ?`,
      [userId]
    );
    const eduCount = eduRows[0]?.eduCount || 0;

    const [careerRows] = await pool.query(
      `SELECT COUNT(*) AS careerCount FROM user_career WHERE user_id = ?`,
      [userId]
    );
    const careerCount = careerRows[0]?.careerCount || 0;
```

**login_naver.js도 동일하게 수정 (75-86 라인)**

### Step 4: PM2 재시작
```bash
pm2 restart trustjob-server

# 로그 확인
pm2 logs trustjob-server --lines 50
```

### Step 5: 배포 확인
```bash
# 에러 로그 확인
tail -f /home/ubuntu/.pm2/logs/trustjob-server-error-0.log

# 프로세스 상태 확인
pm2 status
```

---

## ✅ 테스트 절차

### 1. 카카오 로그인 테스트 (기존 사용자)
```bash
curl -X POST http://15.165.253.125:3000/login_kakao/check_kakao_account \
  -H "Content-Type: application/json" \
  -d '{
    "kakaoId": "3876593892",
    "nickname": "테스트유저"
  }'
```

**기대 결과:**
```json
{
  "isRegistered": true,
  "user": {
    "userId": 123,
    "name": "테스트유저",
    "hasEducation": true,
    "hasCareer": true
  }
}
```

### 2. 네이버 로그인 테스트 (기존 사용자)
```bash
curl -X POST http://15.165.253.125:3000/login_naver/check_naver_account \
  -H "Content-Type: application/json" \
  -d '{
    "naverId": "test_user_123",
    "name": "테스트"
  }'
```

### 3. 매칭 API 테스트 (숏폼 에러 수정 확인)
```bash
curl -X POST http://15.165.253.125:3000/matching/user_corp \
  -H "Content-Type: application/json" \
  -d '{"userId": 64}'
```

**확인 사항:**
- `ER_NO_SUCH_TABLE: uploaded_shortforms_corp` 에러가 더 이상 발생하지 않음
- corp_shortform_url 필드가 null로 반환됨

---

## 📊 변경 내용 상세

### login_kakao.js 변경사항
```diff
- Line 137-145 (기존):
-     const [[{ eduCount }]] = await pool.query(
-       `SELECT COUNT(*) AS eduCount FROM user_education WHERE user_id = ?`,
-       [userId]
-     );
-
-     const [[{ careerCount }]] = await pool.query(
-       `SELECT COUNT(*) AS careerCount FROM user_career WHERE user_id = ?`,
-       [userId]
-     );

+ Line 137-147 (수정):
+     const [eduRows] = await pool.query(
+       `SELECT COUNT(*) AS eduCount FROM user_education WHERE user_id = ?`,
+       [userId]
+     );
+     const eduCount = eduRows[0]?.eduCount || 0;
+
+     const [careerRows] = await pool.query(
+       `SELECT COUNT(*) AS careerCount FROM user_career WHERE user_id = ?`,
+       [userId]
+     );
+     const careerCount = careerRows[0]?.careerCount || 0;
```

### login_naver.js 변경사항
동일한 패턴으로 76-86 라인 수정

### matching_user_corp.js 변경사항
```javascript
// 기업 숏폼 조회 함수를 항상 null 반환하도록 수정
async function getFirstCorpShortform(corpId) {
  return null;  // 기업용 숏폼 기능 비활성화
}
```

---

## 🔍 배포 전 체크리스트

- [ ] 서버 백업 생성 완료
- [ ] login_kakao.js 파일 업로드/수정 완료
- [ ] login_naver.js 파일 업로드/수정 완료
- [ ] matching_user_corp.js 파일 업로드/수정 완료
- [ ] PM2 재시작 완료
- [ ] 에러 로그에 새로운 오류 없음 확인
- [ ] 카카오 로그인 API 테스트 통과 (200 OK)
- [ ] 네이버 로그인 API 테스트 통과 (200 OK)
- [ ] 매칭 API 숏폼 에러 해결 확인

---

## 📞 문제 발생 시

### 배포 후 새로운 에러 발생 시
```bash
# 백업 파일로 즉시 복구
cp backend/login_kakao.js.backup_YYYYMMDD_HHMMSS backend/login_kakao.js
cp backend/login_naver.js.backup_YYYYMMDD_HHMMSS backend/login_naver.js
pm2 restart trustjob-server
```

### 일반적인 PM2 명령어
```bash
pm2 list              # 프로세스 목록
pm2 restart all       # 모든 프로세스 재시작
pm2 logs --lines 100  # 최근 100줄 로그
pm2 flush             # 로그 초기화
```

---

## 📈 예상 효과

1. **카카오 로그인 500 에러 완전 해결** → 기존 사용자 로그인 가능
2. **네이버 로그인 잠재적 버그 사전 제거** → 향후 에러 방지
3. **매칭 API 숏폼 에러 제거** → PM2 로그 깨끗해짐
4. **전체 시스템 안정성 향상**

---

**배포 시간:** 약 5분
**다운타임:** 없음 (PM2 재시작 시 순간적 연결 끊김만 발생)
**롤백 가능 여부:** ✅ 백업 파일로 즉시 복구 가능
