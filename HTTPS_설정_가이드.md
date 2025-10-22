# 🔐 HTTPS 설정 완벽 가이드

> TrustJob 앱 - HTTPS 도메인 적용 및 보안 강화
> 작성일: 2025-10-22
> 작성자: Claude Code

---

## 📋 목차
1. [도메인 및 DNS 설정](#1-도메인-및-dns-설정)
2. [SSL/TLS 인증서](#2-ssltls-인증서)
3. [Nginx 리버스 프록시](#3-nginx-리버스-프록시)
4. [Flutter 앱 설정](#4-flutter-앱-설정)
5. [Backend 서버 설정](#5-backend-서버-설정)
6. [문제 해결 방법](#6-문제-해결-방법)
7. [보안 체크리스트](#7-보안-체크리스트)
8. [유지보수 가이드](#8-유지보수-가이드)
9. [긴급 상황 대응](#9-긴급-상황-대응)
10. [핵심 명령어 요약](#10-핵심-명령어-요약)

---

## 1. 도메인 및 DNS 설정

### 📌 현재 설정된 도메인
```
메인 도메인: itlab.io.kr
API 서브도메인: api.itlab.io.kr
WWW 서브도메인: www.itlab.io.kr
서버 IP: 15.165.253.125
```

### 📌 Gabia DNS 설정 (A 레코드)
| 레코드 타입 | 호스트명 | 값 | TTL |
|------------|---------|-----|-----|
| A | @ | 15.165.253.125 | 3600 |
| A | api | 15.165.253.125 | 3600 |
| A | www | 15.165.253.125 | 3600 |

### ✅ DNS 확인 방법
```bash
# 로컬 터미널에서 실행
nslookup api.itlab.io.kr
# 결과: 15.165.253.125가 나와야 함

dig api.itlab.io.kr
# ANSWER SECTION에 15.165.253.125가 있어야 함

# 웹 브라우저에서 테스트
https://api.itlab.io.kr
```

### ⚠️ 주의사항
- DNS 변경 후 전파되는데 최대 24~48시간 소요 (보통 1~2시간)
- TTL 값이 작을수록 빠르게 전파되지만, DNS 쿼리가 증가함
- 도메인을 변경하면 SSL 인증서를 다시 발급받아야 함

---

## 2. SSL/TLS 인증서

### 📌 현재 인증서 정보
```
발급 기관: Let's Encrypt
도메인: itlab.io.kr, api.itlab.io.kr, www.itlab.io.kr
인증서 경로: /etc/letsencrypt/live/itlab.io.kr/
- fullchain.pem (인증서 + 중간 인증서)
- privkey.pem (개인키)
- cert.pem (인증서만)
- chain.pem (중간 인증서만)

발급일: 2025-10-22
만료일: 2026-01-20 (90일 후)
자동 갱신: 활성화됨
```

### ✅ 인증서 확인 방법
```bash
# 서버에서 실행
sudo certbot certificates

# 인증서 만료일 확인
sudo openssl x509 -in /etc/letsencrypt/live/itlab.io.kr/fullchain.pem -noout -dates

# 인증서 내용 확인
sudo openssl x509 -in /etc/letsencrypt/live/itlab.io.kr/fullchain.pem -noout -text

# 브라우저에서 확인
# https://api.itlab.io.kr 접속
# 자물쇠 아이콘 클릭 → 인증서 정보 확인
```

### 🔄 자동 갱신 설정
```bash
# 자동 갱신 상태 확인
sudo systemctl status certbot-renew.timer
# 결과: active (running)이어야 함

# 자동 갱신 활성화 (이미 활성화되어 있음)
sudo systemctl enable certbot-renew.timer
sudo systemctl start certbot-renew.timer

# 수동 갱신 테스트 (실제로 갱신하지 않음)
sudo certbot renew --dry-run

# 수동 갱신 (만료 30일 전에만 갱신됨)
sudo certbot renew

# 갱신 후 Nginx 재시작
sudo systemctl reload nginx
```

### ⚠️ 인증서 갱신 주의사항
- Let's Encrypt는 **90일마다 갱신** 필요
- 자동 갱신은 **만료 30일 전**부터 시도
- 갱신 후 **Nginx 재시작 필수**: `sudo systemctl reload nginx`
- 갱신 실패 시 이메일 알림 (certbot 설치 시 입력한 이메일)
- 갱신 로그 확인: `sudo journalctl -u certbot-renew`

### 🆕 새 도메인 추가 방법
```bash
# 새 도메인에 대한 인증서 발급
sudo certbot --nginx -d new-domain.com -d www.new-domain.com

# 기존 인증서에 도메인 추가 (확장)
sudo certbot --nginx -d api.itlab.io.kr -d new-api.itlab.io.kr

# 특정 도메인만 갱신
sudo certbot renew --cert-name itlab.io.kr
```

### 🗑️ 인증서 삭제
```bash
# 인증서 삭제 (주의!)
sudo certbot delete --cert-name itlab.io.kr
```

---

## 3. Nginx 리버스 프록시

### 📌 현재 Nginx 설정 파일
```
위치: /etc/nginx/sites-enabled/default
포트: 443 (HTTPS), 80 (HTTP - 자동 리다이렉트)
백엔드: localhost:3000 (Node.js)
프로토콜: HTTP/1.1, HTTP/2
```

### 📌 핵심 설정 내용
```nginx
# HTTPS 서버 블록
server {
    listen 443 ssl http2;
    listen [::]:443 ssl http2;
    server_name itlab.io.kr api.itlab.io.kr www.itlab.io.kr;

    # SSL 인증서 경로
    ssl_certificate /etc/letsencrypt/live/itlab.io.kr/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/itlab.io.kr/privkey.pem;

    # SSL 프로토콜 및 암호화 설정
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;

    # HSTS (HTTP Strict Transport Security) - 권장
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;

    # Node.js 서버로 프록시
    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;

        # WebSocket 지원 (채팅용)
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';

        # 클라이언트 정보 전달
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        # WebSocket 타임아웃 (24시간)
        proxy_read_timeout 86400;
        proxy_cache_bypass $http_upgrade;
    }
}

# HTTP → HTTPS 자동 리다이렉트
server {
    listen 80;
    listen [::]:80;
    server_name itlab.io.kr api.itlab.io.kr www.itlab.io.kr;
    return 301 https://$host$request_uri;
}
```

### ✅ Nginx 설정 확인 및 재시작
```bash
# 설정 파일 문법 검사
sudo nginx -t

# Nginx 재로드 (다운타임 없음)
sudo systemctl reload nginx

# Nginx 재시작
sudo systemctl restart nginx

# Nginx 상태 확인
sudo systemctl status nginx

# Nginx 로그 확인
sudo tail -f /var/log/nginx/access.log
sudo tail -f /var/log/nginx/error.log

# 실시간 로그 모니터링
sudo tail -f /var/log/nginx/access.log | grep -v "health"
```

### 📝 설정 파일 편집
```bash
# Nano 에디터로 편집
sudo nano /etc/nginx/sites-enabled/default

# Vim 에디터로 편집
sudo vim /etc/nginx/sites-enabled/default

# 설정 파일 백업
sudo cp /etc/nginx/sites-enabled/default /etc/nginx/sites-enabled/default.backup.$(date +%Y%m%d)

# 백업에서 복원
sudo cp /etc/nginx/sites-enabled/default.backup.20251022 /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl reload nginx
```

### ⚠️ Nginx 문제 해결
```bash
# Nginx가 시작되지 않을 때
sudo nginx -t  # 오류 메시지 확인
sudo journalctl -u nginx -n 50  # 시스템 로그 확인
sudo journalctl -u nginx --since "1 hour ago"  # 최근 1시간 로그

# 포트 충돌 확인
sudo lsof -i :443
sudo lsof -i :80
sudo netstat -tulpn | grep :443

# Nginx 프로세스 강제 종료 (주의!)
sudo pkill -9 nginx
sudo systemctl start nginx

# 설정 파일 테스트 모드
sudo nginx -T  # 전체 설정 출력
```

### 🔧 성능 최적화 설정
```nginx
# /etc/nginx/nginx.conf에 추가
http {
    # Gzip 압축
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_types text/plain text/css application/json application/javascript text/xml application/xml;

    # 파일 캐싱
    open_file_cache max=1000 inactive=20s;
    open_file_cache_valid 30s;
    open_file_cache_min_uses 2;

    # 버퍼 크기
    client_body_buffer_size 128k;
    client_max_body_size 20M;
}
```

---

## 4. Flutter 앱 설정

### 📌 현재 API 도메인 설정
```dart
// lib/login.dart:60
const baseUrl = String.fromEnvironment('API_BASE_URL',
    defaultValue: 'https://api.itlab.io.kr');

// 모든 API 호출 예시
https://api.itlab.io.kr/login
https://api.itlab.io.kr/fcm_token/register
https://api.itlab.io.kr/chat_rooms
https://api.itlab.io.kr/matching/user/cards
https://api.itlab.io.kr/job_post/list

// 총 사용 횟수: 290회
```

### 📊 주요 파일별 HTTPS 사용 현황
| 파일 | 사용 횟수 | 주요 기능 |
|------|----------|----------|
| SubscriptionPageUser.dart | 15회 | 구독 및 결제 |
| SubscriptionPage.dart | 13회 | 구독 관리 |
| my_info_page.dart | 11회 | 내 정보 조회 |
| noti_page.dart | 9회 | 알림 |
| job_post_detail.dart | 9회 | 공고 상세 |
| chat_detail_page.dart | 9회 | 채팅 (WebSocket) |
| match_card_user.dart | 8회 | 매칭 카드 |

### ✅ HTTPS 적용 검증 방법
```bash
# 프로젝트 루트에서 실행

# HTTP IP 주소가 없는지 확인 (0이어야 함)
grep -r "http://15\.165\.253\.125" lib --include="*.dart" | wc -l

# HTTPS IP 주소가 없는지 확인 (0이어야 함)
grep -r "https://15\.165\.253\.125" lib --include="*.dart" | wc -l

# HTTPS 도메인 사용 확인 (290개 정도)
grep -r "https://api.itlab.io.kr" lib --include="*.dart" | wc -l

# 모든 HTTPS URL 목록 확인
grep -r "https://api.itlab.io.kr" lib --include="*.dart" -h | sort | uniq
```

### 🔍 주요 API 엔드포인트
```dart
// 인증
POST https://api.itlab.io.kr/login
POST https://api.itlab.io.kr/signup
POST https://api.itlab.io.kr/fcm_token/register

// 매칭
GET  https://api.itlab.io.kr/matching/user/cards
POST https://api.itlab.io.kr/matching/like
POST https://api.itlab.io.kr/matching/pass

// 채팅 (WebSocket)
WSS  https://api.itlab.io.kr (Socket.IO)
GET  https://api.itlab.io.kr/chat_rooms
POST https://api.itlab.io.kr/chat/messages

// 구인/구직
GET  https://api.itlab.io.kr/job_posts/list
POST https://api.itlab.io.kr/job_posts/create
GET  https://api.itlab.io.kr/job_posts/:id

// 결제
GET  https://api.itlab.io.kr/purchase/products
POST https://api.itlab.io.kr/purchase/verify
GET  https://api.itlab.io.kr/subscription/status
```

### ⚠️ 빌드 및 배포 시 주의사항
```bash
# Flutter 클린 빌드
flutter clean
flutter pub get

# iOS 빌드
flutter build ios --release

# Android 빌드
flutter build apk --release
flutter build appbundle --release  # Play Store용

# 빌드 후 반드시 테스트할 항목
# 1. 로그인/회원가입
# 2. 채팅 (WebSocket 연결)
# 3. 결제 기능
# 4. 이미지 업로드
# 5. 푸시 알림
# 6. 실시간 매칭
```

### 🔍 iOS ATS (App Transport Security) 확인
```xml
<!-- ios/Runner/Info.plist -->
<!-- ATS 예외 설정이 없어야 함 (HTTPS 사용 시) -->
<!-- 만약 있다면 제거해야 함 -->

<!-- ❌ 이런 설정이 있으면 안 됨 -->
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>

<!-- ✅ 올바른 설정 (특정 도메인만 예외) -->
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSExceptionDomains</key>
    <dict>
        <key>api.itlab.io.kr</key>
        <dict>
            <key>NSIncludesSubdomains</key>
            <true/>
            <key>NSExceptionAllowsInsecureHTTPLoads</key>
            <false/>
        </dict>
    </dict>
</dict>
```

### 🔍 Android Network Security Configuration
```xml
<!-- android/app/src/main/res/xml/network_security_config.xml -->
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <!-- 기본적으로 HTTPS만 허용 -->
    <base-config cleartextTrafficPermitted="false">
        <trust-anchors>
            <certificates src="system" />
        </trust-anchors>
    </base-config>

    <!-- 특정 도메인만 예외 처리 (필요시) -->
    <domain-config cleartextTrafficPermitted="false">
        <domain includeSubdomains="true">api.itlab.io.kr</domain>
    </domain-config>
</network-security-config>
```

---

## 5. Backend 서버 설정

### 📌 데이터베이스 설정
```javascript
// backend/db.js
require('dotenv').config();
const mysql = require('mysql2/promise');

const pool = mysql.createPool({
  host: process.env.DB_HOST,      // AWS RDS 주소
  port: process.env.DB_PORT,      // 3306
  user: process.env.DB_USER,      // strike123
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,  // trustjob_db ✅
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
});

module.exports = pool;
```

### 📌 환경변수 설정 (.env)
```bash
# backend/.env
# ===========================================
# 서버 설정
# ===========================================
NODE_ENV=production
PORT=3000

# ===========================================
# 데이터베이스 설정
# ===========================================
DB_HOST=trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com
DB_PORT=3306
DB_USER=strike123
DB_PASSWORD=Ssibal0708!
DB_NAME=trustjob_db  ✅

# ===========================================
# AWS S3 설정
# ===========================================
AWS_ACCESS_KEY_ID=AKIA4GNBQD42DXJY3UH2
AWS_SECRET_ACCESS_KEY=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
AWS_REGION=ap-northeast-2
S3_BUCKET_NAME=trustjob-user-image

# ===========================================
# API Keys
# ===========================================
OPENAI_API_KEY=sk-proj-...
GOOGLE_VISION_API_KEY=AIzaSy...
```

### ✅ 서버 확인 방법
```bash
# PM2 프로세스 확인
pm2 list

# 서버 로그 실시간 확인
pm2 logs

# 특정 앱 로그만 보기
pm2 logs trustjob-server

# 최근 100줄 로그 보기
pm2 logs trustjob-server --lines 100

# 에러 로그만 보기
pm2 logs trustjob-server --err

# 로그 파일 직접 확인
tail -f /home/ubuntu/.pm2/logs/trustjob-server-out-0.log
tail -f /home/ubuntu/.pm2/logs/trustjob-server-error-0.log

# 로그 검색
grep "error" /home/ubuntu/.pm2/logs/trustjob-server-error-0.log | tail -20
```

### 🔄 서버 재시작
```bash
# 모든 앱 재시작
pm2 restart all

# 특정 앱만 재시작
pm2 restart trustjob-server

# 서버 다운타임 없이 재시작 (클러스터 모드)
pm2 reload trustjob-server

# 서버 중지
pm2 stop trustjob-server

# 서버 시작
pm2 start app.js --name trustjob-server

# 서버 저장 (재부팅 시 자동 시작)
pm2 save

# PM2 자동 시작 설정
pm2 startup
# 출력된 명령어 실행
```

### 📊 서버 모니터링
```bash
# 실시간 모니터링
pm2 monit

# 상세 정보
pm2 show trustjob-server

# CPU/메모리 사용량
pm2 list

# 시스템 리소스 확인
htop
free -h
df -h
```

### ⚠️ 서버 오류 시 대처
```bash
# 1. 로그 확인
pm2 logs --lines 100

# 2. 데이터베이스 연결 확인
mysql -h trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com \
      -u strike123 -p

# 3. .env 파일 확인
cat /home/ubuntu/trustjob_server/.env | grep DB_NAME

# 4. Node.js 버전 확인
node --version
npm --version

# 5. 포트 사용 확인
sudo lsof -i :3000
sudo netstat -tulpn | grep :3000

# 6. 프로세스 강제 종료 (주의!)
pm2 delete trustjob-server
pm2 start app.js --name trustjob-server
```

### 🔧 성능 최적화
```javascript
// app.js에 추가

// 압축 미들웨어
const compression = require('compression');
app.use(compression());

// 요청 제한
const rateLimit = require('express-rate-limit');
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15분
  max: 100 // 최대 100개 요청
});
app.use('/api/', limiter);

// CORS 설정
const cors = require('cors');
app.use(cors({
  origin: ['https://itlab.io.kr', 'https://api.itlab.io.kr'],
  credentials: true
}));
```

---

## 6. 문제 해결 방법

### 🚨 "Unknown database 'trustjob'" 오류
```bash
# 원인: DB 이름이 trustjob_db인데 코드에서 trustjob 사용

# 해결 방법:
cd /home/ubuntu/trustjob_server

# 모든 JS 파일에서 일괄 변경
find . -name "*.js" -type f -not -path "*/node_modules/*" \
  -exec sed -i "s/database: 'trustjob'/database: 'trustjob_db'/g" {} \;

# 큰따옴표 버전도 변경
find . -name "*.js" -type f -not -path "*/node_modules/*" \
  -exec sed -i 's/database: "trustjob"/database: "trustjob_db"/g' {} \;

# 변경 확인
grep -r "database.*'trustjob" . --include="*.js" | grep -v node_modules | grep -v trustjob_db

# PM2 재시작
pm2 restart all
pm2 logs --lines 30
```

### 🚨 "SSL certificate problem" 오류
```bash
# 원인: 인증서 만료 또는 경로 문제

# 해결:
# 1. 인증서 상태 확인
sudo certbot certificates

# 2. 인증서 갱신 시도
sudo certbot renew

# 3. 강제 갱신
sudo certbot renew --force-renewal

# 4. Nginx 재로드
sudo systemctl reload nginx

# 5. 브라우저 캐시 삭제
# Chrome: Ctrl+Shift+Delete

# 6. 인증서 파일 권한 확인
sudo ls -la /etc/letsencrypt/live/itlab.io.kr/
```

### 🚨 "Connection refused" 오류
```bash
# 원인: Node.js 서버가 실행되지 않음

# 해결:
# 1. 프로세스 확인
pm2 list

# 2. 서버가 없으면 시작
cd /home/ubuntu/trustjob_server
pm2 start app.js --name trustjob-server

# 3. 서버가 있으면 재시작
pm2 restart trustjob-server

# 4. 로그 확인
pm2 logs --lines 50

# 5. 포트 확인
sudo lsof -i :3000

# 6. 방화벽 확인
sudo ufw status
```

### 🚨 WebSocket 연결 실패
```bash
# 원인: Nginx 프록시 설정 문제

# 해결:
# 1. Nginx 설정 확인
sudo cat /etc/nginx/sites-enabled/default | grep -A 10 "location /"

# 2. WebSocket 필수 헤더 확인
# proxy_http_version 1.1;
# proxy_set_header Upgrade $http_upgrade;
# proxy_set_header Connection 'upgrade';
# proxy_read_timeout 86400;

# 3. 설정 수정 후 재시작
sudo systemctl reload nginx

# 4. WebSocket 연결 테스트
curl -i -N \
  -H "Connection: Upgrade" \
  -H "Upgrade: websocket" \
  -H "Host: api.itlab.io.kr" \
  -H "Origin: https://api.itlab.io.kr" \
  https://api.itlab.io.kr
```

### 🚨 Flutter 앱에서 HTTP 500 오류
```bash
# 원인: 서버 로직 오류 또는 데이터베이스 문제

# 해결:
# 1. 서버 로그 확인
pm2 logs --lines 50

# 2. 에러 로그 확인
tail -100 /home/ubuntu/.pm2/logs/trustjob-server-error-0.log

# 3. 데이터베이스 연결 확인
mysql -h DB_HOST -u DB_USER -p -e "SHOW DATABASES;"

# 4. Nginx 로그 확인
sudo tail -f /var/log/nginx/error.log

# 5. API 직접 테스트
curl -X POST https://api.itlab.io.kr/login \
  -H "Content-Type: application/json" \
  -d '{"username":"test","password":"test"}'
```

### 🚨 "ERR_CERT_COMMON_NAME_INVALID" 오류
```bash
# 원인: 인증서가 해당 도메인에 발급되지 않음

# 해결:
# 1. 인증서 확인
sudo certbot certificates

# 2. 도메인 목록 확인
sudo openssl x509 -in /etc/letsencrypt/live/itlab.io.kr/fullchain.pem \
  -noout -text | grep DNS

# 3. 도메인이 없으면 재발급
sudo certbot --nginx -d itlab.io.kr -d api.itlab.io.kr -d www.itlab.io.kr

# 4. Nginx 재시작
sudo systemctl reload nginx
```

### 🚨 "Too Many Requests" (429) 오류
```bash
# 원인: Let's Encrypt Rate Limit 초과

# Let's Encrypt Rate Limits:
# - 같은 도메인: 주당 50개 인증서
# - 중복 인증서: 주당 5개
# - 실패 검증: 시간당 5회

# 해결:
# 1. 테스트는 --dry-run 사용
sudo certbot renew --dry-run

# 2. 1주일 기다리기
# 3. Staging 환경 사용 (테스트용)
sudo certbot --staging --nginx -d test.itlab.io.kr
```

---

## 7. 보안 체크리스트

### ✅ SSL/TLS 보안
- [x] TLS 1.2 이상 사용
- [x] 2048비트 이상 RSA 키
- [x] HTTP → HTTPS 자동 리다이렉트
- [x] HSTS 헤더 설정
- [ ] OCSP Stapling (권장)
- [ ] SSL Session Tickets (권장)

```nginx
# HSTS 헤더 추가 (이미 적용됨)
add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;

# OCSP Stapling 추가 (권장)
ssl_stapling on;
ssl_stapling_verify on;
ssl_trusted_certificate /etc/letsencrypt/live/itlab.io.kr/chain.pem;

# 추가 보안 헤더
add_header X-Frame-Options "SAMEORIGIN" always;
add_header X-Content-Type-Options "nosniff" always;
add_header X-XSS-Protection "1; mode=block" always;
```

### ✅ 환경변수 보안
```bash
# .env 파일 권한 확인
ls -la /home/ubuntu/trustjob_server/.env
# 권한: -rw------- (600) 이어야 함

# 권한 수정
chmod 600 /home/ubuntu/trustjob_server/.env

# 소유자 확인
chown ubuntu:ubuntu /home/ubuntu/trustjob_server/.env

# Git에 커밋되지 않도록 확인
cat .gitignore | grep .env
# .env가 포함되어 있어야 함

# .env가 없다면 추가
echo ".env" >> .gitignore
echo "backend/.env" >> .gitignore
```

### ✅ 데이터베이스 보안
```bash
# RDS 보안 그룹 확인 (AWS 콘솔)
# - 3306 포트를 서버 IP(15.165.253.125)에서만 허용
# - 외부 접근 차단

# 강력한 비밀번호 사용 (변경 권장)
# 현재: Ssibal0708!
# 권장: 20자 이상, 대소문자+숫자+특수문자 조합

# MySQL 사용자 권한 확인
mysql -h DB_HOST -u DB_USER -p -e "SHOW GRANTS FOR 'strike123'@'%';"

# 불필요한 권한 제거
# GRANT SELECT, INSERT, UPDATE, DELETE ON trustjob_db.* TO 'strike123'@'%';
```

### ✅ 방화벽 설정
```bash
# UFW 방화벽 설치
sudo apt install ufw

# 기본 정책 설정
sudo ufw default deny incoming
sudo ufw default allow outgoing

# 필요한 포트만 허용
sudo ufw allow 22/tcp    # SSH
sudo ufw allow 80/tcp    # HTTP
sudo ufw allow 443/tcp   # HTTPS

# 방화벽 활성화
sudo ufw enable

# 상태 확인
sudo ufw status verbose

# 특정 IP에서만 SSH 허용 (권장)
sudo ufw delete allow 22/tcp
sudo ufw allow from YOUR_IP_ADDRESS to any port 22
```

### ✅ SSH 보안
```bash
# SSH 설정 파일 편집
sudo nano /etc/ssh/sshd_config

# 권장 설정:
# PermitRootLogin no
# PasswordAuthentication no
# PubkeyAuthentication yes
# Port 22222  # 기본 포트 변경 (선택)

# 설정 적용
sudo systemctl restart sshd

# SSH 키 생성 (로컬)
ssh-keygen -t ed25519 -C "your_email@example.com"

# 공개키 서버에 복사
ssh-copy-id -i ~/.ssh/id_ed25519.pub ubuntu@15.165.253.125
```

### ✅ 서버 보안 업데이트
```bash
# 자동 업데이트 설정
sudo apt install unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades

# 수동 업데이트
sudo apt update
sudo apt upgrade -y

# 보안 패치만 업데이트
sudo apt upgrade -y --security
```

### ✅ Fail2Ban 설정 (권장)
```bash
# Fail2Ban 설치 (브루트포스 공격 방어)
sudo apt install fail2ban

# 설정
sudo cp /etc/fail2ban/jail.conf /etc/fail2ban/jail.local
sudo nano /etc/fail2ban/jail.local

# [sshd] 섹션 수정:
# enabled = true
# maxretry = 3
# bantime = 3600

# Fail2Ban 시작
sudo systemctl enable fail2ban
sudo systemctl start fail2ban

# 상태 확인
sudo fail2ban-client status
sudo fail2ban-client status sshd
```

---

## 8. 유지보수 가이드

### 📅 정기 점검 항목

#### 매일 확인 (자동화 권장)
```bash
# 서버 상태 확인 스크립트
#!/bin/bash
# /home/ubuntu/scripts/daily_check.sh

echo "===== 서버 상태 확인 $(date) ====="

# PM2 프로세스 확인
echo "1. PM2 프로세스:"
pm2 list

# Nginx 상태
echo "2. Nginx 상태:"
sudo systemctl status nginx --no-pager

# 디스크 사용량
echo "3. 디스크 사용량:"
df -h | grep -v tmpfs

# 메모리 사용량
echo "4. 메모리 사용량:"
free -h

# SSL 인증서 만료일
echo "5. SSL 인증서:"
sudo certbot certificates 2>/dev/null | grep "Expiry Date"

# 최근 에러 로그
echo "6. 최근 에러 (10줄):"
tail -10 /home/ubuntu/.pm2/logs/trustjob-server-error-0.log

# crontab에 등록:
# 0 9 * * * /home/ubuntu/scripts/daily_check.sh | mail -s "Daily Server Check" your@email.com
```

#### 매주 확인
```bash
# 1. 서버 로그 확인
pm2 logs --lines 100

# 2. Nginx 로그 분석
sudo tail -1000 /var/log/nginx/access.log | awk '{print $9}' | sort | uniq -c | sort -rn
# HTTP 상태 코드 분포 확인

# 3. 디스크 공간 확인 및 정리
df -h
sudo apt autoremove -y
sudo apt autoclean

# 4. 로그 파일 정리
pm2 flush
sudo find /var/log/nginx -type f -name "*.log" -mtime +30 -delete

# 5. 데이터베이스 백업 확인
ls -lh /home/ubuntu/backups/

# 6. 보안 로그 확인
sudo grep "Failed password" /var/log/auth.log | tail -20
```

#### 매월 확인
```bash
# 1. SSL 인증서 만료일 확인
sudo certbot certificates

# 2. 시스템 보안 업데이트
sudo apt update
sudo apt list --upgradable
sudo apt upgrade -y

# 3. Node.js 및 패키지 업데이트 확인
cd /home/ubuntu/trustjob_server
npm outdated
# 필요시: npm update

# 4. PM2 업데이트
npm install -g pm2@latest
pm2 update

# 5. 데이터베이스 최적화
mysql -h DB_HOST -u DB_USER -p -e "
USE trustjob_db;
OPTIMIZE TABLE users;
OPTIMIZE TABLE job_posts;
OPTIMIZE TABLE messages;
"

# 6. 서버 리소스 분석
# CPU 사용률 높은 프로세스
ps aux --sort=-%cpu | head -10

# 메모리 사용률 높은 프로세스
ps aux --sort=-%mem | head -10
```

#### 분기별 (3개월) 확인
```bash
# 1. 전체 데이터베이스 백업
mysqldump -h DB_HOST -u DB_USER -p trustjob_db > \
  /home/ubuntu/backups/trustjob_backup_$(date +%Y%m%d).sql

# 2. 코드 백업
tar -czf /home/ubuntu/backups/trustjob_server_$(date +%Y%m%d).tar.gz \
  /home/ubuntu/trustjob_server

# 3. 보안 감사
sudo apt install lynis
sudo lynis audit system

# 4. SSL 테스트
# https://www.ssllabs.com/ssltest/analyze.html?d=api.itlab.io.kr
# A+ 등급이 나와야 함

# 5. 성능 테스트
# Apache Bench
ab -n 1000 -c 10 https://api.itlab.io.kr/

# 6. 불필요한 파일 정리
find /home/ubuntu/trustjob_server -name "*.log" -mtime +90 -delete
find /home/ubuntu/backups -name "*.tar.gz" -mtime +90 -delete
```

### 🔄 업데이트 프로세스

#### 1. 코드 변경 시 (Flutter 앱)
```bash
# 로컬에서 작업
cd /Users/jh/Desktop/trustjob_real

# 1. Git 커밋
git add .
git commit -m "HTTPS 적용 및 보안 강화"
git push origin main

# 2. Flutter 빌드
flutter clean
flutter pub get

# iOS 빌드
flutter build ios --release
open ios/Runner.xcworkspace

# Android 빌드
flutter build appbundle --release

# 3. 테스트
flutter run

# 4. 스토어 배포
# App Store Connect 업로드
# Google Play Console 업로드
```

#### 2. 코드 변경 시 (Backend)
```bash
# 서버에서 작업
cd /home/ubuntu/trustjob_server

# 1. 백업
cp -r . ../trustjob_server_backup_$(date +%Y%m%d)

# 2. Git에서 최신 코드 받기
git pull origin main

# 3. 패키지 업데이트 (필요시)
npm install

# 4. 환경변수 확인
cat .env | grep DB_NAME

# 5. 서버 재시작
pm2 restart all

# 6. 로그 확인
pm2 logs --lines 50

# 7. Health Check
curl https://api.itlab.io.kr/health
```

#### 3. Nginx 설정 변경 시
```bash
# 1. 설정 파일 백업
sudo cp /etc/nginx/sites-enabled/default \
  /etc/nginx/sites-enabled/default.backup.$(date +%Y%m%d)

# 2. 설정 파일 수정
sudo nano /etc/nginx/sites-enabled/default

# 3. 문법 검사
sudo nginx -t

# 4. 성공하면 재시작
sudo systemctl reload nginx

# 5. 실패하면 백업 복원
sudo cp /etc/nginx/sites-enabled/default.backup.20251022 \
  /etc/nginx/sites-enabled/default
sudo systemctl reload nginx
```

#### 4. 도메인 변경 시
```bash
# 1. DNS A 레코드 추가 (Gabia)
# new-domain.com → 15.165.253.125

# 2. DNS 전파 확인
nslookup new-domain.com

# 3. SSL 인증서 발급
sudo certbot --nginx -d new-domain.com -d www.new-domain.com

# 4. Nginx 설정 업데이트
sudo nano /etc/nginx/sites-enabled/default
# server_name에 new-domain.com 추가

# 5. Flutter 앱 코드 업데이트
# baseUrl을 https://new-domain.com으로 변경

# 6. 앱 재빌드 및 배포
flutter build ios --release
flutter build appbundle --release
```

### 📊 모니터링 설정 (권장)

#### 1. PM2 Plus (무료 모니터링)
```bash
# PM2 Plus 가입
# https://app.pm2.io/

# 링크 연결
pm2 link YOUR_SECRET_KEY YOUR_PUBLIC_KEY

# 대시보드에서 실시간 모니터링
# - CPU/메모리 사용량
# - 에러 로그
# - 프로세스 상태
```

#### 2. 시스템 모니터링
```bash
# htop 설치 (실시간 리소스 모니터)
sudo apt install htop
htop

# glances 설치 (종합 모니터링)
sudo apt install glances
glances

# nethogs (네트워크 사용량)
sudo apt install nethogs
sudo nethogs
```

#### 3. 로그 분석 도구
```bash
# lnav 설치 (로그 뷰어)
sudo apt install lnav

# 사용
lnav /home/ubuntu/.pm2/logs/trustjob-server-error-0.log
lnav /var/log/nginx/error.log

# GoAccess (Nginx 로그 분석)
sudo apt install goaccess

# 실시간 대시보드
sudo goaccess /var/log/nginx/access.log \
  --log-format=COMBINED \
  --real-time-html \
  --output=/var/www/html/report.html
```

#### 4. 알림 설정
```bash
# 이메일 알림 (ssmtp)
sudo apt install ssmtp mailutils

# /etc/ssmtp/ssmtp.conf 설정
# root=your@email.com
# mailhub=smtp.gmail.com:587
# AuthUser=your@gmail.com
# AuthPass=your_app_password
# UseSTARTTLS=YES

# 테스트
echo "Test email" | mail -s "Test" your@email.com

# 서버 다운 시 알림 (cron)
# */5 * * * * curl -s https://api.itlab.io.kr/health || echo "Server down!" | mail -s "Alert" your@email.com
```

---

## 9. 긴급 상황 대응

### 🚨 서비스 다운 시
```bash
# ===== 1단계: 빠른 진단 (30초) =====
# 프로세스 확인
pm2 list

# Nginx 상태
sudo systemctl status nginx --no-pager

# HTTPS 응답 확인
curl -I https://api.itlab.io.kr

# 포트 확인
sudo lsof -i :3000
sudo lsof -i :443

# ===== 2단계: 서비스 재시작 (1분) =====
# Node.js 재시작
pm2 restart all

# Nginx 재시작
sudo systemctl restart nginx

# ===== 3단계: 로그 확인 (2분) =====
# 최근 에러 확인
pm2 logs --lines 100 --err

# Nginx 에러 확인
sudo tail -100 /var/log/nginx/error.log

# 시스템 로그 확인
sudo journalctl -n 100 -p err

# ===== 4단계: 데이터베이스 확인 (2분) =====
# DB 연결 테스트
mysql -h DB_HOST -u DB_USER -p -e "SELECT 1"

# 프로세스 리스트
mysql -h DB_HOST -u DB_USER -p -e "SHOW PROCESSLIST;"

# ===== 5단계: 서버 리소스 확인 (1분) =====
# 디스크 공간
df -h

# 메모리
free -h

# CPU
top -bn1 | head -20

# ===== 6단계: 복구 불가능 시 재부팅 (최후의 수단) =====
sudo reboot
```

### 🚨 SSL 인증서 만료 시
```bash
# ===== 즉시 갱신 =====
# 강제 갱신
sudo certbot renew --force-renewal

# Nginx 재로드
sudo systemctl reload nginx

# 확인
sudo certbot certificates
openssl s_client -connect api.itlab.io.kr:443 -servername api.itlab.io.kr < /dev/null 2>/dev/null | openssl x509 -noout -dates

# ===== 갱신 실패 시 =====
# 기존 인증서 삭제
sudo certbot delete --cert-name itlab.io.kr

# 재발급
sudo certbot --nginx -d itlab.io.kr -d api.itlab.io.kr -d www.itlab.io.kr

# Nginx 재시작
sudo systemctl restart nginx
```

### 🚨 데이터베이스 연결 실패 시
```bash
# ===== 1. RDS 상태 확인 =====
# AWS 콘솔에서 RDS 인스턴스 상태 확인
# - Available: 정상
# - Backing up: 백업 중 (일시적 지연 가능)
# - Rebooting: 재부팅 중

# ===== 2. 보안 그룹 확인 =====
# AWS 콘솔 → RDS → 보안 그룹
# 인바운드 규칙에 15.165.253.125 허용 확인

# ===== 3. 연결 테스트 =====
# 직접 연결
mysql -h trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com \
  -P 3306 -u strike123 -p

# telnet 테스트
telnet DB_HOST 3306

# ===== 4. .env 파일 확인 =====
cat /home/ubuntu/trustjob_server/.env | grep DB_

# 비밀번호 복사 후 직접 접속 테스트

# ===== 5. 네트워크 확인 =====
ping DB_HOST
traceroute DB_HOST

# ===== 6. 최후의 수단: RDS 재시작 =====
# AWS 콘솔에서 RDS 인스턴스 재부팅
# (5~10분 다운타임 발생)
```

### 🚨 DDoS 공격 감지 시
```bash
# ===== 1. 공격 확인 =====
# 동시 접속 수 확인
sudo netstat -ntu | awk '{print $5}' | cut -d: -f1 | sort | uniq -c | sort -n

# Nginx 접속 로그 분석
sudo tail -1000 /var/log/nginx/access.log | awk '{print $1}' | sort | uniq -c | sort -rn | head -20

# ===== 2. 즉시 차단 =====
# 특정 IP 차단
sudo ufw deny from ATTACKER_IP

# IP 범위 차단
sudo ufw deny from 123.123.0.0/16

# ===== 3. Nginx Rate Limiting 추가 =====
sudo nano /etc/nginx/sites-enabled/default

# http 블록에 추가:
# limit_req_zone $binary_remote_addr zone=mylimit:10m rate=10r/s;
# limit_conn_zone $binary_remote_addr zone=addr:10m;

# location 블록에 추가:
# limit_req zone=mylimit burst=20;
# limit_conn addr 10;

sudo nginx -t
sudo systemctl reload nginx

# ===== 4. Fail2Ban 활성화 =====
sudo systemctl start fail2ban
sudo fail2ban-client status

# ===== 5. CloudFlare 사용 (권장) =====
# 1. CloudFlare 가입
# 2. 도메인 추가
# 3. DNS 네임서버 변경
# 4. DDoS Protection 자동 활성화
```

### 🚨 디스크 공간 부족 시
```bash
# ===== 1. 디스크 사용량 확인 =====
df -h
du -sh /home/ubuntu/* | sort -h

# ===== 2. 큰 파일 찾기 =====
sudo find / -type f -size +100M -exec ls -lh {} \; 2>/dev/null | head -20

# ===== 3. 로그 파일 정리 =====
# PM2 로그 삭제
pm2 flush

# Nginx 로그 정리
sudo find /var/log/nginx -name "*.log" -mtime +7 -delete

# 시스템 로그 정리
sudo journalctl --vacuum-time=7d

# ===== 4. 패키지 캐시 정리 =====
sudo apt autoremove -y
sudo apt autoclean
sudo apt clean

# ===== 5. Docker 정리 (사용 시) =====
docker system prune -a

# ===== 6. 백업 파일 정리 =====
cd /home/ubuntu/backups
ls -lh
# 오래된 백업 수동 삭제

# ===== 7. 디스크 용량 증설 (AWS) =====
# AWS 콘솔 → EC2 → 볼륨 → 수정
```

---

## 10. 핵심 명령어 요약

### 🔑 자주 사용하는 명령어

#### PM2 (프로세스 관리)
```bash
pm2 list                        # 프로세스 목록
pm2 restart all                 # 전체 재시작
pm2 restart trustjob-server     # 특정 앱 재시작
pm2 reload all                  # 무중단 재시작
pm2 stop all                    # 전체 중지
pm2 start app.js                # 앱 시작
pm2 logs                        # 로그 보기
pm2 logs --lines 100            # 최근 100줄
pm2 logs --err                  # 에러만 보기
pm2 monit                       # 실시간 모니터링
pm2 flush                       # 로그 삭제
pm2 save                        # 현재 상태 저장
pm2 startup                     # 자동 시작 설정
```

#### Nginx (웹 서버)
```bash
sudo nginx -t                   # 설정 검사
sudo systemctl reload nginx     # Nginx 재로드 (권장)
sudo systemctl restart nginx    # Nginx 재시작
sudo systemctl status nginx     # 상태 확인
sudo systemctl stop nginx       # Nginx 중지
sudo systemctl start nginx      # Nginx 시작
sudo tail -f /var/log/nginx/access.log  # 접속 로그
sudo tail -f /var/log/nginx/error.log   # 에러 로그
```

#### Certbot (SSL 인증서)
```bash
sudo certbot certificates       # 인증서 목록
sudo certbot renew             # 수동 갱신
sudo certbot renew --dry-run   # 갱신 테스트
sudo certbot renew --force-renewal  # 강제 갱신
sudo certbot delete --cert-name itlab.io.kr  # 인증서 삭제
sudo certbot --nginx -d new.com  # 새 인증서 발급
sudo systemctl status certbot-renew.timer  # 자동 갱신 상태
```

#### MySQL (데이터베이스)
```bash
# 접속
mysql -h DB_HOST -u DB_USER -p

# 자주 사용하는 쿼리
SHOW DATABASES;
USE trustjob_db;
SHOW TABLES;
DESCRIBE users;
SELECT COUNT(*) FROM users;
SHOW PROCESSLIST;
SHOW VARIABLES LIKE 'max_connections';

# 백업
mysqldump -h DB_HOST -u DB_USER -p trustjob_db > backup.sql

# 복원
mysql -h DB_HOST -u DB_USER -p trustjob_db < backup.sql
```

#### 시스템 모니터링
```bash
df -h                          # 디스크 사용량
free -h                        # 메모리 사용량
top                            # 실시간 프로세스
htop                           # 향상된 top
uptime                         # 가동 시간
vmstat 1                       # 시스템 통계
iostat                         # I/O 통계
netstat -tulpn                 # 포트 상태
ss -tulpn                      # 소켓 상태
lsof -i :3000                  # 포트 사용 프로세스
```

#### 로그 확인
```bash
# PM2 로그
pm2 logs                       # 실시간
pm2 logs --lines 100           # 최근 100줄
tail -f /home/ubuntu/.pm2/logs/trustjob-server-error-0.log

# Nginx 로그
sudo tail -f /var/log/nginx/access.log
sudo tail -f /var/log/nginx/error.log
sudo tail -100 /var/log/nginx/access.log | grep "500"

# 시스템 로그
sudo journalctl -u nginx -n 50
sudo journalctl -p err -n 50
sudo tail -f /var/log/syslog
```

#### Git 관리
```bash
git status                     # 상태 확인
git add .                      # 모든 변경사항 추가
git commit -m "message"        # 커밋
git push origin main           # 푸시
git pull origin main           # 풀
git log --oneline -10          # 최근 10개 커밋
git diff                       # 변경사항 확인
```

#### 파일 및 디렉토리
```bash
ls -la                         # 상세 목록
cd /home/ubuntu/trustjob_server
pwd                            # 현재 경로
cat filename                   # 파일 내용
nano filename                  # 파일 편집
grep "error" filename          # 텍스트 검색
find . -name "*.js"           # 파일 찾기
du -sh *                       # 디렉토리 크기
tar -czf backup.tar.gz dir/   # 압축
tar -xzf backup.tar.gz        # 압축 해제
```

#### 네트워크
```bash
curl https://api.itlab.io.kr   # HTTP 요청
curl -I https://api.itlab.io.kr  # 헤더만
wget https://example.com/file  # 파일 다운로드
ping api.itlab.io.kr          # 핑 테스트
nslookup api.itlab.io.kr      # DNS 조회
dig api.itlab.io.kr           # 상세 DNS
traceroute api.itlab.io.kr    # 경로 추적
telnet DB_HOST 3306           # 포트 테스트
nc -zv DB_HOST 3306           # 포트 스캔
```

### 🚀 자주 사용하는 작업 시퀀스

#### 1. 서버 재시작 (무중단)
```bash
pm2 reload all
sudo systemctl reload nginx
pm2 logs --lines 20
```

#### 2. 서버 재시작 (전체)
```bash
pm2 restart all
sudo systemctl restart nginx
pm2 logs --lines 30
curl https://api.itlab.io.kr
```

#### 3. SSL 인증서 갱신
```bash
sudo certbot renew
sudo systemctl reload nginx
sudo certbot certificates
```

#### 4. 로그 정리
```bash
pm2 flush
sudo find /var/log/nginx -name "*.log" -mtime +30 -delete
sudo journalctl --vacuum-time=30d
df -h
```

#### 5. 데이터베이스 백업
```bash
mysqldump -h DB_HOST -u DB_USER -p trustjob_db > \
  ~/backups/trustjob_$(date +%Y%m%d_%H%M%S).sql
ls -lh ~/backups/
```

#### 6. 긴급 복구
```bash
pm2 stop all
pm2 start app.js --name trustjob-server
sudo systemctl restart nginx
pm2 logs --lines 50
curl -I https://api.itlab.io.kr
```

---

## 📞 지원 및 문의

### 주요 링크
- **Let's Encrypt**: https://letsencrypt.org/docs/
- **Nginx**: https://nginx.org/en/docs/
- **PM2**: https://pm2.keymetrics.io/docs/
- **Flutter**: https://flutter.dev/docs
- **Node.js**: https://nodejs.org/docs/
- **MySQL**: https://dev.mysql.com/doc/

### 유용한 도구
- **SSL 테스트**: https://www.ssllabs.com/ssltest/
- **DNS 조회**: https://www.whatsmydns.net/
- **HTTP 테스트**: https://httpstat.us/
- **정규식 테스트**: https://regex101.com/
- **JSON 포맷**: https://jsonformatter.org/

### 문제 발생 시
1. **로그 먼저 확인**: `pm2 logs`, `nginx error.log`
2. **구글 검색**: "오류 메시지 + nginx/node/ssl"
3. **Stack Overflow**: https://stackoverflow.com/
4. **GitHub Issues**: 관련 프로젝트 이슈 검색

---

## 📝 변경 이력

| 날짜 | 버전 | 변경 내용 |
|------|------|----------|
| 2025-10-22 | 1.0 | HTTPS 도메인 적용 및 초기 문서 작성 |

---

## 🎓 추가 학습 자료

### SSL/TLS 이해하기
- TLS 1.3: https://tls13.xargs.org/
- HTTPS 동작 원리: https://howhttps.works/
- SSL/TLS 핸드셰이크: https://www.cloudflare.com/learning/ssl/what-happens-in-a-tls-handshake/

### Nginx 최적화
- Nginx 공식 가이드: https://www.nginx.com/resources/wiki/
- 성능 튜닝: https://www.nginx.com/blog/tuning-nginx/
- 보안 설정: https://www.cyberciti.biz/tips/linux-unix-bsd-nginx-webserver-security.html

### Node.js 보안
- OWASP Top 10: https://owasp.org/www-project-top-ten/
- Node.js 보안 체크리스트: https://blog.risingstack.com/node-js-security-checklist/
- 환경변수 관리: https://12factor.net/config

---

**이 문서는 TrustJob 프로젝트의 HTTPS 설정을 위한 완벽한 가이드입니다.**
**문제 발생 시 이 문서를 참고하여 빠르게 해결하세요!**

© 2025 TrustJob. All rights reserved.
