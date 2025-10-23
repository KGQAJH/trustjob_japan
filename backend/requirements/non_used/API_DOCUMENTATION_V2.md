# 매칭 시스템 API 문서 v2.0

## 개요
새로운 DB 구조에 맞춘 일일 매칭 API입니다.

## Base URL
```
http://15.165.253.125:3000/daily_match_v2
```

---

## 1. 매칭 조건 관리

### 1.1 매칭 조건 등록/수정 (UPSERT)
**Endpoint:** `POST /daily_match_v2/condition`

**Request Body:**
```json
{
  "id": "62",
  "type": "user",
  "name": "신유민",
  "gender": "male",
  "age": 36,
  "region": "서울시",
  "work_type": "미장",
  "career": 24,
  "pay": "15000",
  "summary": "열심히 하겠습니다"
}
```

**Response:**
```json
{
  "message": "매칭 조건이 등록/수정되었습니다."
}
```

### 1.2 매칭 조건 조회
**Endpoint:** `GET /daily_match_v2/condition?id=62&type=user`

**Response:**
```json
{
  "idx": 1,
  "id": "62",
  "type": "user",
  "name": "신유민",
  "gender": "male",
  "age": 36,
  "region": "서울시",
  "work_type": "미장",
  "career": 24,
  "pay": "15000",
  "summary": "열심히 하겠습니다",
  "created_at": "2025-10-12T08:00:00.000Z",
  "updated_at": "2025-10-12T08:00:00.000Z"
}
```

---

## 2. 매칭 시작

### 2.1 구직자 매칭 시작
**Endpoint:** `POST /daily_match_v2/start/user`

**Request Body:**
```json
{
  "userId": 62,
  "selectedJob": "미장",
  "address": "서울시",
  "summary": "열심히 하겠습니다"
}
```

**Response:**
```json
{
  "corpId": "29",
  "corpName": "테스트 기업",
  "corpImage": "https://...",
  "address": "서울 강남구",
  "jobTitle": "미장",
  "pay": "15000",
  "summary": "현장 바로 투입 인력 구해요"
}
```

**Error Responses:**
- `409`: 현재 진행 중인 매칭이 있습니다.
- `404`: 매칭 가능한 기업이 없습니다.

### 2.2 기업 매칭 시작
**Endpoint:** `POST /daily_match_v2/start/corp`

**Request Body:**
```json
{
  "corpId": "29",
  "selectedJob": "미장",
  "locations": "서울시,부산시",
  "summary": "현장 바로 투입 인력 구해요"
}
```

**Response:**
```json
{
  "userId": "62",
  "userName": "신유민",
  "userImage": "https://...",
  "gender": 1,
  "age": 36,
  "careerTitle": "미장",
  "careerDuration": "2년",
  "hopefulJob": "미장",
  "address": "서울시",
  "summary": "열심히 하겠습니다"
}
```

---

## 3. 매칭 응답

### 3.1 매칭 수락/거절
**Endpoint:** `POST /daily_match_v2/respond`

**Request Body (수락):**
```json
{
  "id": "62",
  "type": "user",
  "action": "accept"
}
```

**Response (한쪽만 수락):**
```json
{
  "message": "매칭을 수락했습니다. 상대방의 수락을 기다립니다.",
  "matchState": "waiting"
}
```

**Response (양쪽 모두 수락):**
```json
{
  "message": "매칭이 완료되었습니다!",
  "matchState": "complete"
}
```

**Request Body (거절):**
```json
{
  "id": "62",
  "type": "user",
  "action": "reject"
}
```

**Response:**
```json
{
  "message": "매칭을 거절했습니다.",
  "matchState": "cancel"
}
```

---

## 4. 상태 관리

### 4.1 상태 변경
**Endpoint:** `POST /daily_match_v2/update_status`

**Request Body:**
```json
{
  "id": "62",
  "type": "user",
  "match_type": "work",
  "detail_type": "end"
}
```

**match_type 값:**
- `match`: 매칭 단계
- `work`: 작업 단계
- `pay`: 결제 단계

**detail_type 값:**
- `start`: 시작
- `end`: 종료
- `cancel`: 취소

**Response:**
```json
{
  "message": "상태가 변경되었습니다.",
  "match_type": "work",
  "detail_type": "end"
}
```

**사용 예시:**
```javascript
// 작업 시작
{ "match_type": "work", "detail_type": "start" }

// 작업 종료
{ "match_type": "work", "detail_type": "end" }

// 결제 시작
{ "match_type": "pay", "detail_type": "start" }

// 결제 완료
{ "match_type": "pay", "detail_type": "end" }

// 취소
{ "match_type": "work", "detail_type": "cancel" }
```

### 4.2 상태 확인
**Endpoint:** `GET /daily_match_v2/check_status?id=62&type=user`

**Response (진행 중인 매칭 없음):**
```json
{
  "isInProgress": false,
  "matchState": null,
  "working": null,
  "pay_state": null,
  "matchData": null
}
```

**Response (작업 진행 중):**
```json
{
  "isInProgress": true,
  "matchState": "complete",
  "working": "start",
  "pay_state": "none",
  "matchData": {
    "matchId": 1,
    "corpId": "29",
    "corpName": "테스트 기업",
    "corpImage": "https://...",
    "jobTitle": "미장",
    "address": "서울 강남구",
    "pay": "15000",
    "summary": "현장 바로 투입 인력 구해요"
  }
}
```

**Response (작업 종료, 결제 대기):**
```json
{
  "isInProgress": true,
  "matchState": "complete",
  "working": "end",
  "pay_state": "none",
  "matchData": { ... }
}
```

---

## 5. 히스토리 및 취소

### 5.1 매칭 히스토리 조회
**Endpoint:** `GET /daily_match_v2/history?id=62&type=user&limit=10`

**Response:**
```json
{
  "history": [
    {
      "idx": 1,
      "id": "62",
      "type": "user",
      "target_id": "29",
      "target_type": "corp",
      "match_type": "match",
      "detail_type": "start",
      "match_time": "2025-10-12T08:00:00.000Z",
      "created_at": "2025-10-12T08:00:00.000Z"
    },
    {
      "idx": 2,
      "id": "62",
      "type": "user",
      "target_id": "29",
      "target_type": "corp",
      "match_type": "match",
      "detail_type": "end",
      "match_time": "2025-10-12T08:05:00.000Z",
      "created_at": "2025-10-12T08:05:00.000Z"
    },
    {
      "idx": 3,
      "id": "62",
      "type": "user",
      "target_id": "29",
      "target_type": "corp",
      "match_type": "work",
      "detail_type": "start",
      "match_time": "2025-10-12T08:05:30.000Z",
      "created_at": "2025-10-12T08:05:30.000Z"
    }
  ]
}
```

### 5.2 매칭 취소
**Endpoint:** `POST /daily_match_v2/cancel`

**Request Body:**
```json
{
  "id": "62",
  "type": "user"
}
```

**Response:**
```json
{
  "message": "매칭이 취소되었습니다.",
  "matchState": "cancel"
}
```

---

## 매칭 상태 흐름도

```
1. 매칭 시작
   POST /start/user or /start/corp
   → etjob_match_info: match_type='match', detail_type='start'

2. 수락 (한쪽)
   POST /respond (action='accept')
   → etjob_match_info: match_type='match', detail_type='end'
   → 상대방 수락 대기

3. 수락 (양쪽)
   POST /respond (action='accept')
   → etjob_match_info: match_type='work', detail_type='start'
   → 작업 시작

4. 작업 종료
   POST /update_status
   → etjob_match_info: match_type='work', detail_type='end'

5. 결제 시작
   POST /update_status
   → etjob_match_info: match_type='pay', detail_type='start'

6. 결제 완료
   POST /update_status
   → etjob_match_info: match_type='pay', detail_type='end'

언제든지 취소:
   POST /cancel
   → etjob_match_info: detail_type='cancel'
```

---

## 에러 코드

| 코드 | 설명 |
|------|------|
| 400 | 필수 정보 누락 |
| 404 | 리소스를 찾을 수 없음 |
| 409 | 진행 중인 매칭이 이미 있음 (중복) |
| 500 | 서버 오류 |

---

## 주의사항

1. **중복 입력 방지**: 진행 중인 매칭이 있으면 새로운 매칭을 시작할 수 없습니다.
2. **타임존**: 모든 시간은 KST(+09:00)로 자동 변환됩니다.
3. **히스토리 자동 기록**: 상태 변경 시 자동으로 히스토리에 기록됩니다.
4. **양방향 매칭**: 수락 시 양쪽 모두 수락해야 작업 단계로 진행됩니다.

---

## 기존 API와의 차이점

| 항목 | 기존 API | 새로운 API v2.0 |
|------|----------|-----------------|
| 테이블 구조 | `etjob_match_condition` 하나 | 3개 분리 (condition, info, history) |
| 상태 관리 | `match_state`, `working`, `pay_state` | `match_type`, `detail_type` |
| 중복 방지 | 단순 체크 | 스토어드 프로시저 사용 |
| 히스토리 | 트리거 일부만 | 모든 변경 자동 기록 |
| ID 구조 | userid/corpid 분리 | id + type 통합 |

---

## 마이그레이션 방법

1. 기존 API에서 새 API로 전환하려면 엔드포인트 경로만 변경하면 됩니다:
   - `/daily_match/user` → `/daily_match_v2/start/user`
   - `/daily_match/corp` → `/daily_match_v2/start/corp`
   - `/daily_match/check_status` → `/daily_match_v2/check_status`

2. 상태 변경 로직은 `/update_status` 엔드포인트를 사용합니다.

3. DB 마이그레이션은 `lib/db/match_migration_v2.sql`을 실행하세요.
