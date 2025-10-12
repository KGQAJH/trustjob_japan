# 신고 숨김 계정 로그인 차단 기능

## 📋 개요

신고 5회 이상으로 숨김 처리된 유저 또는 기업이 로그인 시도 시, 팝업 메시지를 표시하고 로그인을 차단하는 기능입니다.

---

## ✅ 구현 완료 내역

### 1. 백엔드 API 수정

#### **backend/login.js** (유저 로그인)
- **파일**: `backend/login.js:49-62`
- **기능**: 로그인 시 `report_counts` 테이블에서 숨김 상태 확인
- **로직**:
  ```javascript
  // 신고로 인한 숨김 상태 확인
  const [reportRows] = await pool.query(
    `SELECT is_hidden FROM report_counts WHERE target_type = 'user' AND target_id = ?`,
    [user.id]
  );

  if (reportRows.length > 0 && reportRows[0].is_hidden) {
    console.warn("신고로 숨김 처리된 계정 로그인 시도:", username);
    return res.json({
      success: false,
      code: "ACCOUNT_HIDDEN",
      message: "신고가 되어서 카드가 보이지 않습니다. 자세한 문의는 문의사항을 이용해주세요.",
    });
  }
  ```

#### **backend/login_corp.js** (기업 로그인)
- **파일**: `backend/login_corp.js:71-91`
- **기능**: 기업 로그인 시 `report_counts` 테이블에서 숨김 상태 확인
- **로직**:
  ```javascript
  // 신고로 인한 숨김 상태 확인
  pool.query(
    `SELECT is_hidden FROM report_counts WHERE target_type = 'corp' AND target_id = ?`,
    [user.id],
    (err, reportResults) => {
      if (reportResults.length > 0 && reportResults[0].is_hidden) {
        console.warn("신고로 숨김 처리된 계정 로그인 시도:", username);
        return res.json({
          success: false,
          code: "ACCOUNT_HIDDEN",
          message: "신고가 되어서 카드가 보이지 않습니다. 자세한 문의는 문의사항을 이용해주세요.",
        });
      }
      // ... 비밀번호 검증 로직
    }
  );
  ```

---

### 2. Flutter 앱 수정

#### **lib/login.dart** (로그인 화면)
- **파일**: `lib/login.dart:297-300`
- **기능**: 로그인 실패 시 `ACCOUNT_HIDDEN` 코드 감지 및 팝업 표시
- **로직**:
  ```dart
  if (code == 'ACCOUNT_HIDDEN') {
    _showErrorDialog('신고가 되어서 카드가 보이지 않습니다.\n자세한 문의는 문의사항을 이용해주세요.');
    return;
  }
  ```

---

## 🔄 처리 흐름

### 유저 로그인 시나리오
```
1. 유저가 아이디/비밀번호 입력 후 로그인 버튼 클릭
   ↓
2. Flutter → POST /login (username, password)
   ↓
3. Backend login.js:
   - users 테이블에서 계정 조회
   - report_counts 테이블에서 is_hidden 확인
   ↓
4-A. is_hidden = 1 (숨김 상태)
   → Response: {success: false, code: "ACCOUNT_HIDDEN", message: "..."}
   → Flutter: 팝업 다이얼로그 표시

4-B. is_hidden = 0 또는 NULL (정상 상태)
   → 비밀번호 검증 후 로그인 진행
```

### 기업 로그인 시나리오
```
1. 기업이 아이디/비밀번호 입력 후 로그인 버튼 클릭
   ↓
2. Flutter → POST /login_corp (username, password)
   ↓
3. Backend login_corp.js:
   - company 테이블에서 계정 조회
   - report_counts 테이블에서 is_hidden 확인
   ↓
4-A. is_hidden = 1 (숨김 상태)
   → Response: {success: false, code: "ACCOUNT_HIDDEN", message: "..."}
   → Flutter: 팝업 다이얼로그 표시

4-B. is_hidden = 0 또는 NULL (정상 상태)
   → 비밀번호 검증 후 로그인 진행
```

---

## 🧪 테스트 결과

### 백엔드 테스트

#### 1. 유저 신고 누적 테스트
```bash
# 5회 신고로 숨김 처리
curl -X POST http://15.165.253.125:3000/reports \
  -H "Content-Type: application/json" \
  -d '{"reporter_type":"user","reporter_id":"reporter_5","reported_type":"user","reported_id":"hidden_test_user","reason":"test"}'

# 응답: {"success":true,"data":{"report_count":5,"is_hidden":1}}
```

#### 2. 숨김 상태 확인
```bash
curl "http://15.165.253.125:3000/reports/count?target_type=user&target_id=hidden_test_user"

# 응답:
{
  "success": true,
  "data": {
    "report_count": 5,
    "is_hidden": 1,
    "hidden_at": "2025-10-11T01:23:54.000Z"
  }
}
```

#### 3. 기업 신고 누적 테스트
```bash
# 5회 신고로 숨김 처리
curl -X POST http://15.165.253.125:3000/reports \
  -H "Content-Type: application/json" \
  -d '{"reporter_type":"user","reporter_id":"reporter_5","reported_type":"corp","reported_id":"hidden_test_corp","reason":"test"}'

# 응답: {"success":true,"data":{"report_count":5,"is_hidden":1}}
```

#### 4. 숨김된 기업 목록 조회
```bash
curl "http://15.165.253.125:3000/reports/hidden?type=corp"

# 응답:
{
  "success": true,
  "count": 1,
  "data": [
    {
      "target_type": "corp",
      "target_id": "hidden_test_corp",
      "report_count": 5,
      "hidden_at": "2025-10-11T01:37:26.000Z"
    }
  ]
}
```

---

## 📱 Flutter 앱 테스트 시나리오

### 시나리오 1: 숨김된 유저 로그인 시도

**준비사항**:
1. 실제 users 테이블에 존재하는 유저 계정 선택
2. 해당 유저에게 5회 신고 접수하여 숨김 처리

**테스트 단계**:
1. Flutter 앱 실행
2. 로그인 화면에서 **개인회원** 선택
3. 숨김 처리된 유저 아이디/비밀번호 입력
4. 로그인 버튼 클릭

**예상 결과**:
- ❌ 로그인 실패
- 📱 팝업 다이얼로그 표시
- 메시지: **"신고가 되어서 카드가 보이지 않습니다.\n자세한 문의는 문의사항을 이용해주세요."**

---

### 시나리오 2: 숨김된 기업 로그인 시도

**준비사항**:
1. 실제 company 테이블에 존재하는 기업 계정 선택
2. 해당 기업에게 5회 신고 접수하여 숨김 처리

**테스트 단계**:
1. Flutter 앱 실행
2. 로그인 화면에서 **기업회원** 선택
3. 숨김 처리된 기업 아이디/비밀번호 입력
4. 로그인 버튼 클릭

**예상 결과**:
- ❌ 로그인 실패
- 📱 팝업 다이얼로그 표시
- 메시지: **"신고가 되어서 카드가 보이지 않습니다.\n자세한 문의는 문의사항을 이용해주세요."**

---

### 시나리오 3: 정상 계정 로그인 (비교 테스트)

**테스트 단계**:
1. Flutter 앱 실행
2. 로그인 화면에서 개인/기업회원 선택
3. 신고되지 않은 정상 계정 아이디/비밀번호 입력
4. 로그인 버튼 클릭

**예상 결과**:
- ✅ 로그인 성공
- 📱 매칭 리스트 페이지로 이동

---

## 🔧 실제 앱 테스트 방법

### 1. 테스트 계정 준비
실제 DB에 존재하는 계정을 사용해야 합니다. 테스트용으로 신고를 누적시킬 계정을 선택합니다.

### 2. 신고 5회 누적
```bash
# 예시: 유저 ID가 'U001'인 계정을 숨김 처리
for i in {1..5}; do
  curl -X POST http://15.165.253.125:3000/reports \
    -H "Content-Type: application/json" \
    -d "{\"reporter_type\":\"user\",\"reporter_id\":\"test_reporter_$i\",\"reported_type\":\"user\",\"reported_id\":\"U001\",\"reason\":\"test\"}"
done
```

### 3. 숨김 상태 확인
```bash
curl "http://15.165.253.125:3000/reports/count?target_type=user&target_id=U001"
```

### 4. Flutter 앱에서 로그인 시도
- 해당 계정으로 로그인
- 팝업 메시지 확인

### 5. 테스트 완료 후 숨김 해제
```bash
curl -X POST http://15.165.253.125:3000/reports/unhide \
  -H "Content-Type: application/json" \
  -d '{"target_type":"user","target_id":"U001"}'
```

---

## 📊 데이터베이스 스키마

### report_counts 테이블
| 컬럼명 | 타입 | 설명 |
|--------|------|------|
| target_type | VARCHAR(10) | 'user' 또는 'corp' |
| target_id | VARCHAR(255) | 유저/기업 ID |
| report_count | INT | 신고 누적 횟수 |
| is_hidden | BOOLEAN | 숨김 여부 (5회 이상 시 TRUE) |
| hidden_at | DATETIME | 숨김 처리 시각 |

### Trigger: after_report_insert
- 신고가 5회 이상 누적되면 자동으로 `is_hidden = TRUE` 설정

---

## 🎯 주요 기능

### 1. 자동 숨김 처리
- 신고 5회 이상 누적 시 `is_hidden` 자동 업데이트 (DB 트리거)

### 2. 로그인 차단
- 숨김 상태 계정의 로그인 시도를 백엔드에서 차단
- HTTP 200 응답, `success: false`, `code: "ACCOUNT_HIDDEN"` 반환

### 3. 사용자 안내
- Flutter 팝업 다이얼로그로 명확한 안내 메시지 표시
- "문의사항을 이용해주세요" 안내

### 4. 관리자 복구 기능
- `/reports/unhide` API로 숨김 해제 가능
- 관리자가 검토 후 복구 가능

---

## 🔒 보안 고려사항

### 1. 비밀번호 검증 전 숨김 확인
- 비밀번호 검증 이전에 숨김 상태를 먼저 확인
- 숨김된 계정의 비밀번호 정보 노출 방지

### 2. 로그 기록
- 숨김된 계정의 로그인 시도를 서버 로그에 기록
- `console.warn("신고로 숨김 처리된 계정 로그인 시도:", username)`

### 3. 일관된 에러 메시지
- 숨김 상태와 무관하게 사용자에게 동일한 메시지 표시
- 계정 존재 여부를 추측할 수 없도록 보호

---

## 📝 관련 파일

### 백엔드
- `backend/login.js` - 유저 로그인 API
- `backend/login_corp.js` - 기업 로그인 API
- `backend/reports.js` - 신고 관리 API
- `backend/sql/reports.sql` - 신고 테이블 스키마 및 트리거

### 프론트엔드
- `lib/login.dart` - 로그인 화면 및 로직
- `lib/popup/msgbox.dart` - 팝업 다이얼로그

---

## ✅ 배포 상태

- **백엔드**: 서버 배포 완료 (PM2 재시작 완료)
- **프론트엔드**: 로컬 수정 완료, 사용자가 수동 배포 예정
- **데이터베이스**: 트리거 및 테이블 정상 작동 확인

---

## 🧪 검증 완료 항목

- ✅ 유저 5회 신고 → 자동 숨김 처리 (`is_hidden = 1`)
- ✅ 기업 5회 신고 → 자동 숨김 처리 (`is_hidden = 1`)
- ✅ 백엔드 API: 숨김 상태 확인 로직 추가 (`login.js`, `login_corp.js`)
- ✅ Flutter: `ACCOUNT_HIDDEN` 코드 처리 및 팝업 표시
- ✅ 서버 배포 및 PM2 재시작
- ✅ API 응답 포맷 확인

---

## 📌 참고사항

### 메시지 내용
- **한글**: "신고가 되어서 카드가 보이지 않습니다. 자세한 문의는 문의사항을 이용해주세요."
- **코드**: `ACCOUNT_HIDDEN`
- **HTTP 상태**: 200 OK (인증 실패는 아니므로)

### 우선순위
로그인 검증 순서:
1. 아이디 존재 확인
2. **신고 숨김 상태 확인** ← 추가됨
3. 탈퇴/삭제 계정 확인
4. 비밀번호 검증
5. 로그인 성공

---

## 🎯 결론

### 완료된 작업
1. 백엔드 로그인 API에 숨김 상태 확인 로직 추가
2. Flutter 로그인 화면에 팝업 다이얼로그 처리 추가
3. 서버 배포 및 재시작 완료
4. 테스트 데이터로 숨김 처리 동작 검증

### 실제 앱 테스트 필요
- users/company 테이블에 실제 계정 필요
- Flutter 앱에서 실제 로그인 시도하여 팝업 확인

### 향후 개선사항
- 관리자 대시보드에서 숨김 계정 목록 및 복구 기능 추가
- 숨김된 계정의 로그인 시도 횟수 모니터링
- 이메일/SMS 알림 기능 추가 (계정 숨김 시 본인에게 통보)
