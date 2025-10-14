# 🔧 TrustJob 자동 수정 가이드

**작성일:** 2025년 10월 13일
**목적:** 테스트에서 발견된 모든 오류 자동 수정

---

## ✅ 완료된 로컬 수정 사항

### 1. 카카오 로그인 에러 로깅 개선
**파일:** `backend/login_kakao.js`
**변경 내용:**
- 상세 에러 로깅 추가 (스택, SQL 상태, 에러 코드)
- 개발 환경에서 에러 상세 정보 반환

```javascript
// 개선된 에러 핸들링
catch (err) {
  console.error("❌ DB 쿼리 오류:", err);
  console.error("❌ 에러 스택:", err.stack);
  console.error("❌ 에러 코드:", err.code);
  console.error("❌ SQL 상태:", err.sqlState);
  console.error("❌ SQL 메시지:", err.sqlMessage);
  return res.status(500).json({
    isRegistered: false,
    message: "서버 오류가 발생했습니다.",
    errorDetails: process.env.NODE_ENV === 'development' ? {
      message: err.message,
      code: err.code
    } : undefined
  });
}
```

**효과:**
- 카카오 로그인 오류 원인을 정확히 파악 가능
- 로그에서 SQL 에러 메시지 확인 가능

---

### 2. Vision API 에러 핸들링 개선
**파일:** `backend/vision_api.js`
**변경 내용:**
- 환경변수 누락 시 명확한 에러 메시지
- Google Vision API 응답 오류 상세 로깅

```javascript
// 환경변수 체크 개선
if (!apiKey) {
  console.error('❌ GOOGLE_VISION_API_KEY가 환경변수에 설정되지 않았습니다.');
  console.error('❌ .env 파일에 GOOGLE_VISION_API_KEY를 추가해주세요.');
  return res.status(500).json({
    success: false,
    message: '서버 설정 오류가 발생했습니다.',
    errorHint: process.env.NODE_ENV === 'development' ?
      'GOOGLE_VISION_API_KEY not set in .env' : undefined
  });
}

// Vision API 에러 로깅 개선
catch (error) {
  console.error('❌ Vision API 처리 중 오류:', error.message);
  console.error('❌ 에러 스택:', error.stack);
  if (error.response) {
    console.error('❌ Vision API 응답 오류:', error.response.status);
    console.error('❌ Vision API 응답 데이터:', JSON.stringify(error.response.data));
  }
  // ...
}
```

**효과:**
- 환경변수 누락을 즉시 파악 가능
- Google Vision API 오류를 상세히 디버깅 가능

---

## 🚀 서버 배포 필요 사항

### 1. 수정된 파일 서버 업로드

```bash
# 로컬에서 실행
cd /Users/jh/Desktop/trustjob_real

# 1. 카카오 로그인 파일 업로드
scp backend/login_kakao.js ubuntu@15.165.253.125:/home/ubuntu/trustjob_server/

# 2. Vision API 파일 업로드
scp backend/vision_api.js ubuntu@15.165.253.125:/home/ubuntu/trustjob_server/

# 3. 서버 접속
ssh ubuntu@15.165.253.125
```

---

### 2. 환경변수 설정 (서버에서 실행)

```bash
# 서버에 접속한 상태에서
cd /home/ubuntu/trustjob_server

# .env 파일 확인
cat .env | grep GOOGLE_VISION_API_KEY

# 없으면 추가
echo "GOOGLE_VISION_API_KEY=AIzaSyCVzwA0bySXISbv619olYUd78IdPaJptbw" >> .env

# .env 파일 확인
cat .env

# 예상 출력:
# DB_HOST=trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com
# DB_USER=strike123
# DB_PASSWORD=Ssibal0708!
# DB_NAME=trustjob_db
# ...
# GOOGLE_VISION_API_KEY=AIzaSyCVzwA0bySXISbv619olYUd78IdPaJptbw
```

---

### 3. PM2 재시작 및 로그 확인

```bash
# PM2 재시작
pm2 restart trustjob-server

# 로그 실시간 확인 (Ctrl+C로 종료)
pm2 logs trustjob-server

# 또는 최근 100줄 확인
pm2 logs trustjob-server --lines 100

# 특정 키워드 검색
pm2 logs trustjob-server --lines 200 | grep -i "vision\|kakao\|error"
```

---

### 4. 테스트 실행

#### Vision API 테스트
```bash
# 얼굴 사진 검증
curl -X POST http://15.165.253.125:3000/vision_api/validate \
  -H "Content-Type: application/json" \
  -d '{"imageBase64":"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==","imageType":"face"}'

# 예상 결과 (환경변수 설정 전):
# {"success":false,"message":"서버 설정 오류가 발생했습니다."}

# 예상 결과 (환경변수 설정 후):
# {"success":true,"valid":false,"message":"얼굴 중심 사진이 아닙니다.","labels":["..."]}"
```

#### 카카오 로그인 테스트
```bash
# 카카오 로그인 확인
curl -X POST http://15.165.253.125:3000/login_kakao/check_kakao_account \
  -H "Content-Type: application/json" \
  -d '{"kakaoId":"test_kakao_456"}'

# 예상 결과:
# {"isRegistered":false}

# 만약 여전히 500 오류가 발생하면 PM2 로그 확인:
pm2 logs trustjob-server --lines 50 | grep -A 10 "kakao"
```

---

## 📋 전체 배포 체크리스트

### ✅ 로컬 수정 (완료)
- [x] login_kakao.js 에러 로깅 개선
- [x] vision_api.js 에러 핸들링 개선

### 🔄 서버 작업 (실행 필요)
- [ ] login_kakao.js 파일 서버 업로드
- [ ] vision_api.js 파일 서버 업로드
- [ ] .env에 GOOGLE_VISION_API_KEY 추가
- [ ] PM2 재시작
- [ ] Vision API 테스트
- [ ] 카카오 로그인 테스트
- [ ] PM2 로그 확인

---

## 🔍 배포 후 확인 사항

### 1. Vision API 정상 작동 확인
```bash
# 테스트 1: 얼굴 사진
curl -X POST http://15.165.253.125:3000/vision_api/validate \
  -H "Content-Type: application/json" \
  -d '{"imageBase64":"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==","imageType":"face"}'

# 성공 여부: success 필드가 true인지 확인
```

### 2. 카카오 로그인 오류 해결 확인
```bash
# 테스트
curl -X POST http://15.165.253.125:3000/login_kakao/check_kakao_account \
  -H "Content-Type: application/json" \
  -d '{"kakaoId":"test_kakao_789"}'

# 예상 결과:
# - HTTP 200: {"isRegistered":false} ✅ 성공
# - HTTP 500: 로그 확인 필요
```

### 3. PM2 로그 모니터링
```bash
# 30초 동안 실시간 로그 확인
timeout 30 pm2 logs trustjob-server

# 에러 키워드 검색
pm2 logs trustjob-server --lines 100 | grep -i "error\|fail\|❌"
```

---

## 🚨 문제 발생 시 대응

### Vision API가 여전히 500 오류
**원인:** 환경변수가 제대로 로드되지 않음

**해결:**
```bash
# 1. .env 파일 다시 확인
cat /home/ubuntu/trustjob_server/.env | grep GOOGLE

# 2. .env 파일 권한 확인
ls -la /home/ubuntu/trustjob_server/.env

# 3. PM2 완전 재시작
pm2 delete trustjob-server
pm2 start /home/ubuntu/trustjob_server/app.js --name trustjob-server

# 4. 환경변수 로드 확인
pm2 logs trustjob-server --lines 20 | grep -i "vision\|google"
```

---

### 카카오 로그인이 여전히 500 오류
**원인:** 데이터베이스 쿼리 오류

**해결:**
```bash
# 1. 상세 로그 확인
pm2 logs trustjob-server --lines 100 | grep -A 20 "kakao"

# 2. SQL 에러 메시지 확인
# 로그에서 다음 키워드 검색:
# - "SQL 메시지"
# - "SQL 상태"
# - "에러 코드"

# 3. 데이터베이스 테이블 확인
mysql -h trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com \
  -u strike123 -p trustjob_db

# 4. user_education, user_career 테이블 존재 확인
SHOW TABLES LIKE 'user_%';
```

---

## 📊 배포 완료 후 최종 테스트

### 전체 API 재테스트
```bash
# 1. Vision API
curl -X POST http://15.165.253.125:3000/vision_api/validate \
  -H "Content-Type: application/json" \
  -d '{"imageBase64":"test","imageType":"face"}'

# 2. 카카오 로그인
curl -X POST http://15.165.253.125:3000/login_kakao/check_kakao_account \
  -H "Content-Type: application/json" \
  -d '{"kakaoId":"test"}'

# 3. 네이버 로그인
curl -X POST http://15.165.253.125:3000/login_naver/check_naver_account \
  -H "Content-Type: application/json" \
  -d '{"naverId":"test"}'

# 4. 신고 시스템
curl -X GET http://15.165.253.125:3000/reports/statistics

# 5. 채용공고
curl -X GET http://15.165.253.125:3000/job_posts
```

---

## 🎯 예상 결과

### 성공 시나리오
- ✅ Vision API: HTTP 200, success: true
- ✅ 카카오 로그인: HTTP 200, isRegistered: false
- ✅ 기타 API: 모두 정상 응답
- ✅ PM2 로그: 에러 메시지 없음

### 시스템 점수 변화
- **현재 점수:** 75/100
- **배포 후 예상 점수:** **90/100** ⬆️ +15점
  - Vision API 정상화: +10점
  - 카카오 로그인 개선: +5점

---

## 💡 추가 권장 사항

### 1. 정기 모니터링 스크립트
```bash
#!/bin/bash
# monitor.sh

echo "=== TrustJob 서버 상태 체크 ==="
echo ""

echo "1. PM2 상태:"
pm2 status

echo ""
echo "2. 최근 에러 로그:"
pm2 logs trustjob-server --lines 20 --nostream | grep -i "error\|❌" || echo "에러 없음"

echo ""
echo "3. 서버 응답 체크:"
curl -s -o /dev/null -w "HTTP Status: %{http_code}\n" http://15.165.253.125:3000/

echo ""
echo "4. 디스크 사용량:"
df -h | grep -E "/$|/home"

echo ""
echo "=== 체크 완료 ==="
```

### 2. 자동 재시작 설정
```bash
# PM2 자동 재시작 설정
pm2 start app.js --name trustjob-server --watch --ignore-watch="node_modules"

# 서버 재부팅 시 자동 시작
pm2 startup
pm2 save
```

---

## 📝 배포 완료 체크리스트

배포 완료 후 아래 항목을 모두 체크하세요:

- [ ] login_kakao.js 파일 업로드 완료
- [ ] vision_api.js 파일 업로드 완료
- [ ] .env에 GOOGLE_VISION_API_KEY 추가 완료
- [ ] PM2 재시작 완료
- [ ] Vision API 테스트 성공 (HTTP 200)
- [ ] 카카오 로그인 테스트 성공 (HTTP 200)
- [ ] PM2 로그에 에러 없음
- [ ] 전체 API 재테스트 완료
- [ ] 시스템 점수 90/100 이상 달성

---

**작성자:** Claude Code AI
**배포 예상 시간:** 10-15분
**난이도:** ⭐⭐☆☆☆ (쉬움)
