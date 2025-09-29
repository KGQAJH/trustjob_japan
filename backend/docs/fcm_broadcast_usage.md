# FCM 전체 공지 시스템 사용법

## 개요
TrustJob 앱의 모든 회원(개인/기업)에게 공지사항을 푸시 알림으로 일괄 발송할 수 있는 시스템입니다.

## 설치 및 설정

### 1. DB 테이블 생성
```sql
-- sql/broadcast_logs.sql 파일 실행
source /path/to/backend/sql/broadcast_logs.sql;
```

### 2. 서버 재시작
```bash
pm2 restart all
# 또는
npm restart
```

## API 엔드포인트

### 1. 전체 공지 발송
**POST** `/fcm/broadcast`

#### 요청 예시:
```bash
curl -X POST http://localhost:3000/fcm/broadcast \
  -H "Content-Type: application/json" \
  -d '{
    "target_type": "all",
    "title": "[공지] 시스템 점검 안내",
    "body": "2024년 1월 15일 오전 2시-4시까지 시스템 점검이 진행됩니다. 서비스 이용에 참고해주세요.",
    "admin_id": "admin_001",
    "data": {
      "type": "notice",
      "priority": "high"
    }
  }'
```

#### 파라미터:
- `target_type`: 발송 대상
  - `"all"`: 전체 회원 (개인 + 기업)
  - `"user"`: 개인 회원만
  - `"corp"`: 기업 회원만
- `title`: 푸시 알림 제목 (필수)
- `body`: 푸시 알림 내용 (필수)
- `admin_id`: 관리자 ID (필수, 로그 추적용)
- `data`: 추가 데이터 (선택사항)

#### 응답 예시:
```json
{
  "success": true,
  "message": "전체 공지가 발송되었습니다.",
  "result": {
    "target_type": "all",
    "total_members": 15420,
    "total_tokens": 12350,
    "success_count": 12180,
    "fail_count": 170,
    "success_rate": "98.6%"
  }
}
```

### 2. 발송 통계 조회
**GET** `/fcm/broadcast/stats`

#### 요청 예시:
```bash
curl http://localhost:3000/fcm/broadcast/stats
```

#### 응답 예시:
```json
{
  "success": true,
  "data": {
    "members": {
      "total": 15420,
      "users": 13200,
      "companies": 2220
    },
    "fcm_tokens": {
      "total": 12350,
      "users": 10100,
      "companies": 2250,
      "coverage": {
        "users": "76.5%",
        "companies": "101.4%",
        "total": "80.1%"
      }
    }
  }
}
```

### 3. 발송 내역 조회
**GET** `/fcm/broadcast/logs?page=1&limit=20`

#### 요청 예시:
```bash
curl "http://localhost:3000/fcm/broadcast/logs?page=1&limit=10"
```

#### 응답 예시:
```json
{
  "success": true,
  "data": {
    "logs": [
      {
        "id": 15,
        "admin_id": "admin_001",
        "target_type": "all",
        "title": "[공지] 시스템 점검 안내",
        "body": "2024년 1월 15일 오전 2시-4시까지...",
        "total_tokens": 12350,
        "success_count": 12180,
        "fail_count": 170,
        "success_rate": 98.6,
        "created_at": "2024-01-14T15:30:00.000Z"
      }
    ],
    "pagination": {
      "current_page": 1,
      "total_pages": 8,
      "total_count": 78,
      "per_page": 10
    }
  }
}
```

## 사용 시나리오

### 1. 전체 회원 공지
```javascript
// 모든 회원에게 중요 공지 발송
const response = await fetch('/fcm/broadcast', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    target_type: 'all',
    title: '[긴급] 서비스 이용 안내',
    body: '현재 일부 지역에서 서비스 접속이 지연되고 있습니다.',
    admin_id: 'admin_001'
  })
});
```

### 2. 개인 회원만 타겟팅
```javascript
// 개인 구직자들에게만 공지
const response = await fetch('/fcm/broadcast', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    target_type: 'user',
    title: '[구직자] 새로운 채용 정보',
    body: '이번 주 신규 등록된 채용공고 500건을 확인해보세요!',
    admin_id: 'admin_001',
    data: {
      type: 'job_notification',
      category: 'new_jobs'
    }
  })
});
```

### 3. 기업 회원만 타겟팅
```javascript
// 기업 회원들에게만 공지
const response = await fetch('/fcm/broadcast', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    target_type: 'corp',
    title: '[기업] 채용공고 작성 팁',
    body: '더 많은 지원자를 유치하는 채용공고 작성법을 알려드립니다.',
    admin_id: 'admin_001',
    data: {
      type: 'corp_tips',
      category: 'recruitment'
    }
  })
});
```

## 주의사항

### 1. 관리자 권한
- `admin_id`는 필수 파라미터입니다
- 실제 운영 시에는 관리자 인증 로직을 추가해야 합니다

### 2. 발송 제한
- 현재 배치 크기: 100개 토큰씩 처리
- 배치 간 대기 시간: 100ms
- 대량 발송 시 시간이 소요될 수 있습니다

### 3. 실패 처리
- 개별 토큰 전송 실패는 로그에 기록됩니다
- 토큰 만료, 앱 삭제 등으로 인한 실패는 정상적인 현상입니다

### 4. 모니터링
- `/fcm/broadcast/stats`로 정기적으로 FCM 토큰 커버리지를 확인하세요
- `/fcm/broadcast/logs`로 발송 내역과 성공률을 모니터링하세요

## 문제 해결

### 1. 발송률이 낮은 경우
- FCM 토큰이 만료되었을 가능성
- 사용자가 앱을 삭제했을 가능성
- 디바이스가 오프라인 상태일 가능성

### 2. 전송이 안 되는 경우
```bash
# FCM 프록시 서버 상태 확인
curl https://fcm-proxy-grm5ks25ga-du.a.run.app/health

# 서버 로그 확인
pm2 logs [app-name]
```

### 3. 성능 최적화
- 대량 발송 시 서버 리소스 모니터링 필요
- 필요시 배치 크기나 대기 시간 조정 가능

## 보안 고려사항

1. **관리자 인증**: 실제 운영 환경에서는 JWT 토큰 등을 통한 관리자 인증 구현 필요
2. **IP 제한**: 관리자 페이지에서만 접근 가능하도록 IP 화이트리스트 설정
3. **로그 보안**: 민감한 정보가 로그에 기록되지 않도록 주의
4. **Rate Limiting**: API 호출 빈도 제한 설정 권장