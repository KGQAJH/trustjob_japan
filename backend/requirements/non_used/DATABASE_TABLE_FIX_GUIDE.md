# 🔧 TrustJob Database Table Fix Guide

**작성일:** 2025년 10월 13일
**목적:** uploaded_shortforms_corp 테이블 누락 오류 해결
**우선순위:** 🔴 **긴급** (프로덕션 에러 발생 중)

---

## 📋 문제 요약

### 발생한 오류
```
Error: ER_NO_SUCH_TABLE
Table 'trustjob_db.uploaded_shortforms_corp' doesn't exist
```

**발생 위치:** `backend/matching_user_corp.js:213`
**발생 함수:** `getFirstCorpShortform(corpId)`
**영향 범위:** 유저 입장에서 기업 매칭 기능 (GET /matching_user_corp)

### 오류 원인
- **uploaded_shortforms** 테이블은 존재 (유저 숏폼용)
- **uploaded_shortforms_corp** 테이블은 누락 (기업 숏폼용)
- 코드에서는 기업 숏폼 테이블을 조회하지만 데이터베이스에 테이블이 없음

---

## ✅ 완료된 로컬 수정 사항

### 1. SQL 마이그레이션 파일 생성
**파일:** `DATABASE_FIX_uploaded_shortforms_corp.sql`

**내용:**
- `uploaded_shortforms_corp` 테이블 생성 SQL
- `uploaded_shortforms` (유저용) 구조 기반으로 `corp_id` 컬럼으로 변경
- 인덱스 추가 (corp_id, upload_date)
- 상세 주석 및 배포 절차 포함

### 2. 에러 핸들링 개선
**파일:** `backend/matching_user_corp.js`

**변경 내용:**
```javascript
async function getFirstCorpShortform(corpId) {
  try {
    // ... 기존 쿼리 ...
  } catch (err) {
    // 테이블이 존재하지 않는 경우 상세 로깅
    if (err.code === 'ER_NO_SUCH_TABLE') {
      console.error("❌ [ERROR] uploaded_shortforms_corp 테이블이 존재하지 않습니다.");
      console.error("❌ [ERROR] DATABASE_FIX_uploaded_shortforms_corp.sql 파일을 실행해주세요.");
      console.error("❌ [ERROR] SQL 에러 코드:", err.code);
      console.error("❌ [ERROR] SQL 상태:", err.sqlState);
      console.error("❌ [ERROR] SQL 메시지:", err.sqlMessage);
    } else {
      console.error("❌ [ERROR] 기업 숏폼 가져오기 실패:", err.message);
      console.error("❌ [ERROR] 에러 스택:", err.stack);
      console.error("❌ [ERROR] 에러 코드:", err.code);
    }
    return null;
  }
}
```

**효과:**
- 테이블 누락 시 명확한 에러 메시지 출력
- PM2 로그에서 즉시 원인 파악 가능
- null 반환으로 앱이 크래시하지 않고 계속 실행 (graceful degradation)

---

## 🚀 서버 배포 절차

### 1단계: 로컬 파일 서버 업로드

```bash
# 로컬 터미널에서 실행
cd /Users/jh/Desktop/trustjob_real

# 1. SQL 마이그레이션 파일 업로드
scp DATABASE_FIX_uploaded_shortforms_corp.sql ubuntu@15.165.253.125:/home/ubuntu/

# 2. 개선된 매칭 파일 업로드
scp backend/matching_user_corp.js ubuntu@15.165.253.125:/home/ubuntu/trustjob_server/

# 3. 서버 접속
ssh ubuntu@15.165.253.125
```

---

### 2단계: 데이터베이스 테이블 생성 (서버에서 실행)

```bash
# 서버에 접속한 상태에서

# 1. MySQL 접속
mysql -h trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com \
  -u strike123 -p trustjob_db

# 패스워드 입력: Ssibal0708!
```

#### MySQL 접속 후 실행:

```sql
-- 1. SQL 파일 실행 (방법 A: source 명령어)
source /home/ubuntu/DATABASE_FIX_uploaded_shortforms_corp.sql;

-- 또는 (방법 B: 직접 복사-붙여넣기)
-- DATABASE_FIX_uploaded_shortforms_corp.sql 파일 내용을 복사해서 붙여넣기
```

#### 테이블 생성 확인:

```sql
-- 테이블 목록 확인
SHOW TABLES LIKE 'uploaded_shortforms%';

-- 예상 출력:
-- +------------------------------------------+
-- | Tables_in_trustjob_db (uploaded_shortforms%) |
-- +------------------------------------------+
-- | uploaded_shortforms                      |
-- | uploaded_shortforms_corp                 |  ← 이게 있어야 함!
-- +------------------------------------------+

-- 테이블 구조 확인
DESCRIBE uploaded_shortforms_corp;

-- 예상 출력:
-- +---------------------+--------------+------+-----+-------------------+
-- | Field               | Type         | Null | Key | Default           |
-- +---------------------+--------------+------+-----+-------------------+
-- | id                  | int          | NO   | PRI | NULL              |
-- | corp_id             | int          | NO   | MUL | NULL              |
-- | original_name       | varchar(255) | NO   |     | NULL              |
-- | s3_key              | varchar(255) | NO   |     | NULL              |
-- | s3_url              | varchar(2083)| NO   |     | NULL              |
-- | compressed_s3_key   | varchar(255) | NO   |     | NULL              |
-- | compressed_s3_url   | varchar(2083)| NO   |     | NULL              |
-- | thumbnail_key       | varchar(255) | NO   |     | NULL              |
-- | thumbnail_url       | varchar(2083)| NO   |     | NULL              |
-- | duration_sec        | smallint     | NO   |     | NULL              |
-- | saved_name          | varchar(255) | NO   |     | NULL              |
-- | upload_date         | timestamp    | YES  | MUL | CURRENT_TIMESTAMP |
-- +---------------------+--------------+------+-----+-------------------+

-- 데이터 확인 (현재는 비어있음)
SELECT COUNT(*) FROM uploaded_shortforms_corp;
-- 예상: 0

-- MySQL 종료
exit;
```

---

### 3단계: PM2 재시작 및 검증

```bash
# PM2 재시작
pm2 restart trustjob-server

# 로그 실시간 확인 (30초)
timeout 30 pm2 logs trustjob-server

# 또는 최근 로그 확인
pm2 logs trustjob-server --lines 50
```

#### 확인 포인트:
✅ **성공 시:** ER_NO_SUCH_TABLE 에러가 더 이상 나타나지 않음
✅ **성공 시:** "❌ [ERROR] uploaded_shortforms_corp 테이블이 존재하지 않습니다." 메시지 없음
❌ **실패 시:** 여전히 ER_NO_SUCH_TABLE 에러 발생 → 아래 "문제 해결 가이드" 참조

---

### 4단계: API 테스트

```bash
# 유저 입장에서 기업 매칭 API 테스트
curl -X GET "http://15.165.253.125:3000/matching_user_corp/?userId=59&badge_points=0"

# 예상 결과:
# - HTTP 200 OK
# - JSON 배열 반환 (기업 목록)
# - corpShortformUrl 필드가 null이거나 URL (에러 없이 처리됨)

# 예시 응답:
# [
#   {
#     "corpId": 1,
#     "corpName": "테스트 기업",
#     "corpShortformUrl": null,   ← 숏폼이 없으면 null (에러 아님)
#     "matchScore": { "total": 42, "detail": {...} },
#     ...
#   }
# ]
```

---

## 📋 전체 배포 체크리스트

### ✅ 로컬 작업 (완료)
- [x] SQL 마이그레이션 파일 생성
- [x] matching_user_corp.js 에러 핸들링 개선
- [x] 배포 가이드 작성

### 🔄 서버 작업 (실행 필요)
- [ ] SQL 파일 서버 업로드
- [ ] matching_user_corp.js 파일 서버 업로드
- [ ] MySQL 접속
- [ ] uploaded_shortforms_corp 테이블 생성
- [ ] 테이블 생성 확인 (SHOW TABLES, DESCRIBE)
- [ ] PM2 재시작
- [ ] PM2 로그 확인 (에러 없음)
- [ ] API 테스트 (matching_user_corp)

---

## 🔍 배포 후 확인 사항

### 1. PM2 로그 모니터링

```bash
# 에러 검색 (ER_NO_SUCH_TABLE이 없어야 함)
pm2 logs trustjob-server --lines 100 | grep -i "ER_NO_SUCH_TABLE"

# 숏폼 관련 로그 확인
pm2 logs trustjob-server --lines 100 | grep -i "shortform"

# 전체 에러 확인
pm2 logs trustjob-server --lines 100 | grep -i "error\|❌"
```

### 2. 데이터베이스 확인

```bash
# MySQL 재접속
mysql -h trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com \
  -u strike123 -p trustjob_db
```

```sql
-- 테이블 존재 확인
SELECT TABLE_NAME, TABLE_ROWS, CREATE_TIME
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'trustjob_db'
  AND TABLE_NAME LIKE 'uploaded_shortforms%';

-- 인덱스 확인
SHOW INDEX FROM uploaded_shortforms_corp;

-- 예상 출력:
-- +---------------------------+------------+-----------------+
-- | Table                     | Key_name   | Column_name     |
-- +---------------------------+------------+-----------------+
-- | uploaded_shortforms_corp  | PRIMARY    | id              |
-- | uploaded_shortforms_corp  | idx_corp_id| corp_id         |
-- | uploaded_shortforms_corp  | idx_upload_date | upload_date|
-- +---------------------------+------------+-----------------+
```

### 3. API 동작 확인

```bash
# 여러 유저 ID로 테스트
curl -X GET "http://15.165.253.125:3000/matching_user_corp/?userId=59&badge_points=0"
curl -X GET "http://15.165.253.125:3000/matching_user_corp/?userId=61&badge_points=5"
curl -X GET "http://15.165.253.125:3000/matching_user_corp/?userId=62&badge_points=0"

# 모두 HTTP 200 OK 반환해야 함
```

---

## 🚨 문제 해결 가이드

### 문제 1: 테이블이 생성되지 않음

**증상:**
```
ERROR 1064 (42000): You have an error in your SQL syntax
```

**해결:**
```bash
# 1. SQL 파일 경로 확인
ls -la /home/ubuntu/DATABASE_FIX_uploaded_shortforms_corp.sql

# 2. SQL 파일 내용 확인
cat /home/ubuntu/DATABASE_FIX_uploaded_shortforms_corp.sql | head -20

# 3. MySQL 접속 후 수동 실행
mysql -h trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com \
  -u strike123 -p trustjob_db

# 4. SQL 파일 내용을 복사-붙여넣기로 직접 실행
```

---

### 문제 2: PM2 재시작 후에도 에러 지속

**증상:**
```
❌ [ERROR] uploaded_shortforms_corp 테이블이 존재하지 않습니다.
```

**해결:**
```bash
# 1. 테이블 재확인
mysql -h trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com \
  -u strike123 -p trustjob_db -e "SHOW TABLES LIKE 'uploaded_shortforms%';"

# 2. PM2 완전 재시작
pm2 delete trustjob-server
pm2 start /home/ubuntu/trustjob_server/app.js --name trustjob-server

# 3. 로그 확인
pm2 logs trustjob-server --lines 50
```

---

### 문제 3: SQL 파일 업로드 실패

**증상:**
```
scp: No such file or directory
```

**해결:**
```bash
# 1. 로컬 파일 존재 확인
ls -la /Users/jh/Desktop/trustjob_real/DATABASE_FIX_uploaded_shortforms_corp.sql

# 2. 절대 경로로 업로드
scp /Users/jh/Desktop/trustjob_real/DATABASE_FIX_uploaded_shortforms_corp.sql \
  ubuntu@15.165.253.125:/home/ubuntu/

# 3. 업로드 확인
ssh ubuntu@15.165.253.125 "ls -la /home/ubuntu/DATABASE_FIX_uploaded_shortforms_corp.sql"
```

---

### 문제 4: MySQL 접속 실패

**증상:**
```
ERROR 2003 (HY000): Can't connect to MySQL server
```

**해결:**
```bash
# 1. RDS 엔드포인트 확인
nslookup trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com

# 2. 보안 그룹 확인 (AWS Console)
# - RDS 보안 그룹에서 서버 IP 허용 여부 확인

# 3. 다른 방법: 로컬에서 직접 실행
# 로컬 터미널에서:
mysql -h trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com \
  -u strike123 -p trustjob_db < DATABASE_FIX_uploaded_shortforms_corp.sql
```

---

## 📊 예상 개선 효과

### 현재 상태 (배포 전)
| 항목 | 점수 |
|------|------|
| 유저→기업 매칭 API | ❌ 0/10 (ER_NO_SUCH_TABLE 에러) |
| 에러 로그 품질 | ⚠️ 5/10 (스택만 출력) |
| 시스템 안정성 | ❌ 6/10 (프로덕션 에러) |
| **전체 점수** | **75/100** |

### 배포 후 예상
| 항목 | 점수 |
|------|------|
| 유저→기업 매칭 API | ✅ 10/10 (정상 작동) |
| 에러 로그 품질 | ✅ 10/10 (상세 정보) |
| 시스템 안정성 | ✅ 10/10 (안정적) |
| **전체 점수** | **85/100** ⬆️ +10점 |

---

## 💡 추가 권장 사항

### 1. 기업 숏폼 업로드 API 구현

현재 `uploaded_shortforms_corp` 테이블은 비어있습니다. 향후 다음 기능을 추가하면 좋습니다:

```javascript
// 예시: 기업 숏폼 업로드 API
router.post("/corp_shortform/upload", async (req, res) => {
  const { corpId, originalName, s3Key, s3Url, compressedS3Key,
          compressedS3Url, thumbnailKey, thumbnailUrl, durationSec, savedName } = req.body;

  await db.query(
    `INSERT INTO uploaded_shortforms_corp
     (corp_id, original_name, s3_key, s3_url, compressed_s3_key,
      compressed_s3_url, thumbnail_key, thumbnail_url, duration_sec, saved_name)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [corpId, originalName, s3Key, s3Url, compressedS3Key,
     compressedS3Url, thumbnailKey, thumbnailUrl, durationSec, savedName]
  );

  res.json({ success: true });
});
```

### 2. 데이터 모니터링 쿼리

```sql
-- 기업별 숏폼 개수 확인
SELECT corp_id, COUNT(*) as shortform_count
FROM uploaded_shortforms_corp
GROUP BY corp_id;

-- 최근 업로드된 숏폼
SELECT corp_id, original_name, upload_date
FROM uploaded_shortforms_corp
ORDER BY upload_date DESC
LIMIT 10;

-- 용량 큰 숏폼 찾기
SELECT corp_id, saved_name, duration_sec
FROM uploaded_shortforms_corp
ORDER BY duration_sec DESC
LIMIT 10;
```

### 3. 정기 백업 스크립트

```bash
#!/bin/bash
# backup_shortforms.sh

DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="/home/ubuntu/backups"
BACKUP_FILE="$BACKUP_DIR/uploaded_shortforms_corp_$DATE.sql"

mkdir -p $BACKUP_DIR

mysqldump -h trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com \
  -u strike123 -p'Ssibal0708!' trustjob_db uploaded_shortforms_corp > $BACKUP_FILE

echo "백업 완료: $BACKUP_FILE"

# 30일 이상 된 백업 삭제
find $BACKUP_DIR -name "uploaded_shortforms_corp_*.sql" -mtime +30 -delete
```

---

## 📝 결론

### ✅ 완료 사항
- uploaded_shortforms_corp 테이블 SQL 생성
- matching_user_corp.js 에러 핸들링 대폭 개선
- 상세한 배포 가이드 작성
- 문제 해결 가이드 포함

### ⏳ 남은 작업
- SQL 파일 서버 업로드 (1분)
- matching_user_corp.js 파일 서버 업로드 (1분)
- 데이터베이스 테이블 생성 (3분)
- PM2 재시작 및 테스트 (2분)

**예상 소요 시간:** 7-10분
**난이도:** ⭐⭐☆☆☆ (쉬움)
**우선순위:** 🔴 긴급 (프로덕션 에러)

---

**작업 완료 일시:** 2025년 10월 13일
**작업자:** Claude Code AI
**다음 작업:** 서버 배포 및 검증

**참고 문서:**
- `DATABASE_FIX_uploaded_shortforms_corp.sql` - SQL 마이그레이션 파일
- `DATABASE_TABLE_FIX_GUIDE.md` (현재 문서) - 배포 가이드
- `backend/matching_user_corp.js` - 개선된 에러 핸들링 코드

---

## 🎯 배포 완료 후 최종 체크

배포 완료 후 아래 항목을 모두 체크하세요:

- [ ] uploaded_shortforms_corp 테이블 생성 완료
- [ ] SHOW TABLES로 테이블 존재 확인
- [ ] DESCRIBE로 테이블 구조 확인
- [ ] matching_user_corp.js 파일 업로드 완료
- [ ] PM2 재시작 완료
- [ ] PM2 로그에 ER_NO_SUCH_TABLE 에러 없음
- [ ] matching_user_corp API 테스트 성공 (HTTP 200)
- [ ] 3개 이상 다른 userId로 테스트 완료
- [ ] 시스템 점수 85/100 이상 달성

**모두 체크되면 배포 성공!** ✅

---
