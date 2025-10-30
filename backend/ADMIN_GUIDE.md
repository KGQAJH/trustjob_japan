# 🎯 Trustjob 관리자 페이지 사용 가이드

> 애플리케이션 운영을 위한 웹 기반 관리자 도구

---

## 📑 목차

1. [소개](#소개)
2. [설치 및 설정](#설치-및-설정)
3. [서버 시작](#서버-시작)
4. [접속 방법](#접속-방법)
5. [주요 기능](#주요-기능)
6. [문제 해결](#문제-해결)
7. [보안 설정](#보안-설정)

---

## 소개

Trustjob 관리자 페이지는 다음과 같은 기능을 제공합니다:

- 📊 **실시간 통계**: 유저/기업 수, 매칭 현황, 채팅 통계
- 🌐 **동시접속자 모니터링**: 실시간 접속자 수 확인
- 📢 **푸시 알림 전송**: 전체 또는 특정 그룹에게 푸시 발송
- 🎨 **광고 이미지 관리**: Big Ads 배너 이미지 업로드/삭제
- 👥 **유저/기업 관리**: 최근 가입자 목록 및 상태 확인
- 📋 **로그 조회**: 서버 에러 및 출력 로그 확인

---

## 설치 및 설정

### 1단계: 필수 패키지 설치

백엔드 디렉토리로 이동하여 필요한 npm 패키지를 설치합니다.

```bash
cd /Users/jh/Desktop/trustjob_real/backend

# 누락된 패키지 설치
npm install multer aws-sdk fluent-ffmpeg @ffmpeg-installer/ffmpeg \
            @ffprobe-installer/ffprobe uuid bcrypt cors
```

### 2단계: 환경변수 설정

`.env` 파일에 IP 화이트리스트를 추가합니다.

```bash
# .env 파일 끝에 추가
echo "" >> .env
echo "# 관리자 페이지 IP 화이트리스트" >> .env
echo "ADMIN_WHITELIST_IPS=127.0.0.1,::1" >> .env
```

또는 직접 `.env` 파일을 열어 다음 내용을 추가:

```env
# 관리자 페이지 IP 화이트리스트
ADMIN_WHITELIST_IPS=127.0.0.1,::1
```

**IP 주소 설정 방법**:
- `127.0.0.1` - 로컬호스트 (IPv4)
- `::1` - 로컬호스트 (IPv6)
- 여러 IP는 쉼표로 구분: `127.0.0.1,::1,192.168.1.100,203.123.45.67`

**내 IP 주소 확인 방법**:
```bash
# Mac/Linux
curl ifconfig.me

# 또는
ipconfig getifaddr en0
```

### 3단계: 디렉토리 생성 확인

관리자 페이지 파일이 올바른 위치에 있는지 확인합니다.

```bash
# 확인해야 할 파일들
ls -la backend/middleware/ip_whitelist.js
ls -la backend/admin.js
ls -la backend/public/admin/index.html
```

---

## 서버 시작

### PM2 사용 (권장)

```bash
# 서버 재시작
npx pm2 restart trustjob-backend

# 서버 상태 확인
npx pm2 status

# 로그 확인
npx pm2 logs trustjob-backend --lines 50
```

### Node.js 직접 실행

```bash
cd backend
node app.js
```

### 서버 정상 작동 확인

```bash
# 서버 응답 테스트
curl http://localhost:3000/ping

# 관리자 페이지 접근 테스트
curl http://localhost:3000/admin/
```

---

## 접속 방법

### 1. 브라우저에서 접속

```
http://localhost:3000/admin
```

또는 서버 IP를 사용:

```
http://YOUR_SERVER_IP:3000/admin
```

### 2. IP 차단 시

만약 "Access Denied" 메시지가 나타나면:

1. `.env` 파일의 `ADMIN_WHITELIST_IPS`에 현재 접속 중인 IP가 포함되어 있는지 확인
2. 서버를 재시작하여 환경변수 변경사항 반영
3. 개발 중이라면 임시로 개발 모드 활성화:

```env
# .env 파일에 추가 (운영 환경에서는 제거!)
NODE_ENV=development
```

---

## 주요 기능

### 📊 1. 대시보드

![대시보드 화면]

**제공 정보**:
- 총 유저 수
- 총 기업 수
- 오늘 가입한 유저 수
- 오늘 가입한 기업 수
- 진행 중인 매칭 수
- 오늘 생성된 채팅방 수
- **실시간 동시접속자 수** (Socket.io 기반)

**사용 방법**:
1. 대시보드 탭 클릭
2. 자동으로 통계 로드 (30초마다 자동 갱신)
3. 우측 상단 "🔄 새로고침" 버튼으로 수동 갱신 가능

---

### 📢 2. 푸시 알림 전송

앱 사용자들에게 푸시 알림을 전송합니다.

**사용 방법**:

1. **푸시 알림 탭** 클릭
2. **수신 대상 선택**:
   - `전체 (유저 + 기업)` - 모든 사용자
   - `유저만` - 개인 유저만
   - `기업만` - 기업 회원만
3. **제목 입력**: 푸시 알림 제목
4. **내용 입력**: 푸시 알림 본문
5. **전송하기 버튼** 클릭

**예시**:
```
제목: 시스템 점검 안내
내용: 2025년 10월 31일 23:00~24:00 시스템 점검이 진행됩니다.
      서비스 이용에 불편을 드려 죄송합니다.
```

**전송 결과**:
- 성공: 전송된 토큰 수, 성공/실패 건수 표시
- 실패: 에러 메시지 표시

**주의사항**:
- 푸시는 FCM 토큰이 등록된 사용자에게만 전송됩니다
- 한 번에 최대 500개씩 배치로 전송됩니다
- 전송 후 취소할 수 없으므로 신중하게 사용하세요

---

### 🎨 3. 광고 이미지 관리

Big Ads 배너 이미지를 관리합니다.

**이미지 업로드**:

1. **광고 관리 탭** 클릭
2. **파일 선택** 버튼 클릭
3. 이미지 파일 선택 (JPG, PNG, GIF, SVG 지원)
4. **업로드 버튼** 클릭

**지원 형식**:
- JPEG/JPG
- PNG
- GIF
- SVG

**파일 크기 제한**: 최대 10MB

**이미지 삭제**:

1. 광고 이미지 카드에서 **🗑️ 삭제** 버튼 클릭
2. 확인 대화상자에서 **확인** 클릭

**저장 위치**:
```
/Users/jh/Desktop/trustjob_real/assets/ads/big/
```

**앱에서 사용 방법**:
업로드된 이미지는 다음 경로로 접근 가능:
```
https://api.itlab.io.kr/assets/ads/big/파일명.jpg
```

---

### 👥 4. 유저 관리

최근 가입한 유저 목록을 확인합니다.

**표시 정보**:
- ID
- 이름
- 전화번호
- 이메일
- 가입일
- 상태 (활성/숨김)

**사용 방법**:
1. **유저 관리 탭** 클릭
2. 최근 가입자 50명 자동 로드
3. 우측 상단 **🔄 새로고침** 으로 목록 갱신

---

### 🏢 5. 기업 관리

최근 가입한 기업 목록을 확인합니다.

**표시 정보**:
- ID
- 기업명
- 전화번호
- 이메일
- 가입일
- 상태 (활성/숨김)

**사용 방법**:
1. **기업 관리 탭** 클릭
2. 최근 가입 기업 50개 자동 로드
3. 우측 상단 **🔄 새로고침** 으로 목록 갱신

---

### 📋 6. 로그 조회

서버 로그를 실시간으로 확인합니다.

**로그 타입**:
- **에러 로그**: 서버에서 발생한 오류
- **출력 로그**: 일반 출력 메시지

**사용 방법**:
1. **로그 탭** 클릭
2. 드롭다운에서 로그 타입 선택
3. 최근 100줄 자동 표시
4. **🔄 새로고침** 으로 최신 로그 불러오기

**로그 파일 위치**:
```bash
# 에러 로그
/Users/jh/.pm2/logs/trustjob-backend-error.log

# 출력 로그
/Users/jh/.pm2/logs/trustjob-backend-out.log
```

---

## 문제 해결

### 1. "Access Denied" 에러

**원인**: IP가 화이트리스트에 없음

**해결 방법**:

1. 현재 IP 확인:
```bash
curl ifconfig.me
```

2. `.env` 파일에 IP 추가:
```env
ADMIN_WHITELIST_IPS=127.0.0.1,::1,YOUR_IP_ADDRESS
```

3. 서버 재시작:
```bash
npx pm2 restart trustjob-backend
```

---

### 2. 서버가 시작되지 않음

**원인**: 누락된 npm 패키지

**해결 방법**:

1. 에러 로그 확인:
```bash
tail -50 /Users/jh/.pm2/logs/trustjob-backend-error.log
```

2. 누락된 패키지 찾아서 설치:
```bash
# 예: MODULE_NOT_FOUND 'module-name' 에러 발생 시
npm install module-name
```

3. 서버 재시작:
```bash
npx pm2 restart trustjob-backend
```

---

### 3. 관리자 페이지가 로드되지 않음

**확인 사항**:

1. 서버 상태 확인:
```bash
npx pm2 status
```

2. 서버가 `online` 상태인지 확인

3. 포트 3000이 열려있는지 확인:
```bash
lsof -i :3000
```

4. 파일 경로 확인:
```bash
ls -la backend/public/admin/index.html
```

---

### 4. 푸시 전송이 실패함

**원인**: FCM 토큰이 없거나 만료됨

**확인 방법**:

1. 데이터베이스에서 FCM 토큰 확인:
```sql
SELECT COUNT(*) FROM users WHERE fcm_token IS NOT NULL;
SELECT COUNT(*) FROM company WHERE fcm_token IS NOT NULL;
```

2. FCM 설정 확인:
```bash
# Firebase 서비스 계정 키 파일 확인
ls -la backend/config/firebase.js
```

---

### 5. 광고 이미지 업로드 실패

**원인**: 디렉토리 권한 또는 파일 크기 문제

**해결 방법**:

1. 디렉토리 생성:
```bash
mkdir -p /Users/jh/Desktop/trustjob_real/assets/ads/big
```

2. 권한 설정:
```bash
chmod 755 /Users/jh/Desktop/trustjob_real/assets/ads/big
```

3. 파일 크기 확인 (10MB 이하)

---

## 보안 설정

### IP 화이트리스트 관리

**추천 설정**:

```env
# 개발 환경 - 로컬호스트만 허용
ADMIN_WHITELIST_IPS=127.0.0.1,::1

# 운영 환경 - 관리자 사무실 IP만 허용
ADMIN_WHITELIST_IPS=203.123.45.67,210.98.76.54

# 다수의 관리자 - 여러 IP 허용
ADMIN_WHITELIST_IPS=127.0.0.1,::1,203.123.45.67,210.98.76.54,192.168.1.100
```

### 개발 모드 비활성화

운영 환경에서는 반드시 개발 모드를 비활성화하세요:

```env
# .env 파일에서 제거 또는 주석 처리
# NODE_ENV=development
```

### HTTPS 사용 (권장)

운영 환경에서는 HTTPS를 사용하여 통신을 암호화하세요.

```bash
# Nginx 리버스 프록시 설정 예시
server {
    listen 443 ssl;
    server_name admin.yourdomain.com;

    ssl_certificate /path/to/cert.pem;
    ssl_certificate_key /path/to/key.pem;

    location /admin {
        proxy_pass http://localhost:3000/admin;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
    }
}
```

---

## API 엔드포인트 레퍼런스

관리자 페이지는 다음 API를 사용합니다:

| 엔드포인트 | 메소드 | 설명 |
|-----------|--------|------|
| `/admin/` | GET | 관리자 페이지 HTML |
| `/admin/stats` | GET | 전체 통계 조회 |
| `/admin/online` | GET | 동시접속자 수 |
| `/admin/push` | POST | 푸시 알림 전송 |
| `/admin/ads` | GET | 광고 이미지 목록 |
| `/admin/ads/upload` | POST | 광고 이미지 업로드 |
| `/admin/ads/:filename` | DELETE | 광고 이미지 삭제 |
| `/admin/users` | GET | 유저 목록 조회 |
| `/admin/companies` | GET | 기업 목록 조회 |
| `/admin/logs` | GET | 로그 조회 |

**공통 헤더**:
```
Content-Type: application/json
```

**푸시 전송 요청 예시**:
```bash
curl -X POST http://localhost:3000/admin/push \
  -H "Content-Type: application/json" \
  -d '{
    "type": "all",
    "title": "공지사항",
    "body": "새로운 기능이 추가되었습니다!"
  }'
```

---

## 자주 묻는 질문 (FAQ)

### Q1. 관리자 페이지에 비밀번호를 추가할 수 있나요?

현재는 IP 화이트리스트만 지원합니다. 비밀번호 인증을 추가하려면 `admin.js`에 인증 미들웨어를 추가해야 합니다.

### Q2. 여러 명의 관리자가 동시에 접속할 수 있나요?

네, IP 화이트리스트에 여러 IP를 등록하면 동시에 접속 가능합니다.

### Q3. 모바일에서도 사용할 수 있나요?

네, 반응형 디자인으로 구현되어 모바일 브라우저에서도 사용 가능합니다.

### Q4. 통계가 실시간으로 업데이트되나요?

대시보드는 30초마다 자동으로 갱신됩니다. 수동 갱신도 가능합니다.

### Q5. 삭제한 광고 이미지를 복구할 수 있나요?

삭제는 즉시 실행되며 복구할 수 없습니다. 중요한 이미지는 백업해두세요.

---

## 추가 기능 확장

관리자 페이지에 기능을 추가하려면:

1. **backend/admin.js**에 새로운 라우트 추가
2. **backend/public/admin/index.html**에 UI 추가
3. 필요시 새로운 탭 추가

**예시: 신규 기능 추가**

```javascript
// backend/admin.js
router.get('/custom-feature', async (req, res) => {
  try {
    // 데이터 조회 로직
    const data = await db.query('SELECT * FROM your_table');
    res.json({ data });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});
```

---

## 지원 및 문의

문제가 발생하거나 도움이 필요한 경우:

1. **로그 확인**: `/admin` 로그 탭에서 에러 확인
2. **PM2 로그**: `npx pm2 logs` 명령어로 상세 로그 확인
3. **GitHub Issues**: 버그 리포트 및 기능 요청

---

## 버전 정보

- **버전**: 1.0.0
- **최종 업데이트**: 2025-10-31
- **호환성**: Node.js 14.x 이상

---

## 라이선스

이 관리자 페이지는 Trustjob 프로젝트의 일부입니다.

---

**문서 끝** - 안전하고 효율적인 운영 되시길 바랍니다! 🎯
