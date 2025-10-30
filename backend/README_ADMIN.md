# 🎯 관리자 페이지 빠른 시작 가이드

## 🚀 빠른 시작 (5분 완성)

### 1. 패키지 설치
```bash
cd backend
npm install multer aws-sdk fluent-ffmpeg @ffmpeg-installer/ffmpeg @ffprobe-installer/ffprobe uuid bcrypt cors
```

### 2. IP 허용 목록 설정
`.env` 파일에 추가:
```env
ADMIN_WHITELIST_IPS=127.0.0.1,::1
```

### 3. 서버 시작
```bash
npx pm2 restart trustjob-backend
```

### 4. 접속
브라우저에서 접속:
```
http://localhost:3000/admin
```

---

## 📋 주요 기능

| 기능 | 설명 | 경로 |
|-----|------|------|
| 📊 대시보드 | 실시간 통계 및 접속자 수 | `/admin` - 대시보드 탭 |
| 📢 푸시 알림 | 전체/유저/기업에게 푸시 전송 | `/admin` - 푸시 알림 탭 |
| 🎨 광고 관리 | Big Ads 이미지 업로드/삭제 | `/admin` - 광고 관리 탭 |
| 👥 유저 관리 | 최근 가입 유저 조회 | `/admin` - 유저 관리 탭 |
| 🏢 기업 관리 | 최근 가입 기업 조회 | `/admin` - 기업 관리 탭 |
| 📋 로그 조회 | 서버 로그 실시간 확인 | `/admin` - 로그 탭 |

---

## ⚡ 사용 예시

### 푸시 알림 전송
1. 푸시 알림 탭 클릭
2. 수신 대상 선택 (전체/유저/기업)
3. 제목과 내용 입력
4. 전송하기 클릭

### 광고 이미지 업로드
1. 광고 관리 탭 클릭
2. 파일 선택 (JPG, PNG, GIF, SVG - 최대 10MB)
3. 업로드 버튼 클릭
4. 업로드된 이미지는 `/assets/ads/big/` 경로에 저장

---

## 🔒 보안 설정

### IP 화이트리스트
```env
# 로컬호스트만 허용
ADMIN_WHITELIST_IPS=127.0.0.1,::1

# 특정 IP 추가
ADMIN_WHITELIST_IPS=127.0.0.1,::1,203.123.45.67

# 여러 IP 허용
ADMIN_WHITELIST_IPS=127.0.0.1,::1,203.123.45.67,192.168.1.100
```

### 개발 모드 (모든 IP 허용)
```env
NODE_ENV=development
```
⚠️ **운영 환경에서는 절대 사용하지 마세요!**

---

## 🛠️ 문제 해결

### "Access Denied" 에러
```bash
# 1. 내 IP 확인
curl ifconfig.me

# 2. .env 파일에 IP 추가
echo "ADMIN_WHITELIST_IPS=127.0.0.1,::1,YOUR_IP" >> .env

# 3. 서버 재시작
npx pm2 restart trustjob-backend
```

### 서버 시작 실패
```bash
# 에러 로그 확인
tail -50 /Users/jh/.pm2/logs/trustjob-backend-error.log

# 누락된 패키지 설치
npm install [패키지명]

# 서버 재시작
npx pm2 restart trustjob-backend
```

### 페이지가 로드되지 않음
```bash
# 서버 상태 확인
npx pm2 status

# 포트 확인
lsof -i :3000

# 파일 존재 확인
ls -la backend/public/admin/index.html
```

---

## 📊 API 엔드포인트

```bash
# 통계 조회
GET http://localhost:3000/admin/stats

# 동시접속자 수
GET http://localhost:3000/admin/online

# 푸시 전송
POST http://localhost:3000/admin/push
Content-Type: application/json
{
  "type": "all",
  "title": "공지사항",
  "body": "내용"
}

# 광고 목록
GET http://localhost:3000/admin/ads

# 광고 업로드
POST http://localhost:3000/admin/ads/upload
Content-Type: multipart/form-data
[image file]

# 유저 목록
GET http://localhost:3000/admin/users?limit=50

# 기업 목록
GET http://localhost:3000/admin/companies?limit=50

# 로그 조회
GET http://localhost:3000/admin/logs?type=error&lines=100
```

---

## 📁 파일 구조

```
backend/
├── middleware/
│   └── ip_whitelist.js          # IP 화이트리스트 미들웨어
├── public/
│   └── admin/
│       └── index.html            # 관리자 웹 UI
├── admin.js                      # 관리자 API 라우터
├── app.js                        # 메인 서버 (관리자 라우트 연결)
├── .env                          # 환경변수 (IP 화이트리스트 설정)
├── ADMIN_GUIDE.md               # 상세 사용 가이드
└── README_ADMIN.md              # 빠른 시작 가이드 (이 파일)
```

---

## 💡 팁

1. **자동 갱신**: 대시보드는 30초마다 자동으로 통계를 갱신합니다
2. **수동 갱신**: 각 탭의 우측 상단 "🔄 새로고침" 버튼 사용
3. **광고 백업**: 광고 이미지 삭제 전 백업 권장
4. **푸시 테스트**: 소규모 그룹으로 먼저 테스트 후 전체 전송
5. **로그 모니터링**: 정기적으로 에러 로그 확인

---

## 📚 더 자세한 정보

상세한 사용법은 [ADMIN_GUIDE.md](./ADMIN_GUIDE.md) 문서를 참고하세요.

---

**빠른 시작 가이드 끝** 🎉
