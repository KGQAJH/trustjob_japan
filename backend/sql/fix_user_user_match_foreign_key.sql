-- user-user 매칭을 지원하기 위한 외래 키 제약 조건 수정
-- job_match 테이블의 corp_id 외래 키 제약 조건을 수정하여 user-user 매칭을 지원

USE trustjob_db;

-- 1. 기존 외래 키 제약 조건 제거
-- MySQL 버전에 따라 IF EXISTS를 지원하지 않을 수 있으므로, 먼저 존재 여부를 확인합니다.
SET @constraint_exists = (
    SELECT COUNT(*) 
    FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE 
    WHERE TABLE_SCHEMA = 'trustjob_db' 
    AND TABLE_NAME = 'job_match' 
    AND CONSTRAINT_NAME = 'fk_job_match_corp'
);

SET @sql = IF(@constraint_exists > 0,
    'ALTER TABLE job_match DROP FOREIGN KEY fk_job_match_corp',
    'SELECT "Foreign key constraint fk_job_match_corp does not exist" AS message'
);

PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. 새로운 외래 키 제약 조건 추가 (ON DELETE SET NULL 또는 제거)
-- user-user 매칭의 경우 corp_id에 user_id를 넣을 수 있으므로,
-- 외래 키 제약 조건을 완화하거나 제거해야 합니다.
-- 옵션 1: 외래 키 제약 조건 제거 (가장 간단하지만 데이터 무결성 감소)
-- 옵션 2: 외래 키 제약 조건을 NULL 허용으로 변경 (하지만 corp_id는 NOT NULL)

-- 일단 외래 키 제약 조건을 제거하는 것이 가장 간단합니다.
-- 하지만 데이터 무결성을 위해, user-user 매칭의 경우 corp_id에 user_id를 넣는 것을 허용해야 합니다.

-- 참고: user-user 매칭의 경우:
-- - user_id = 지원자 user_id
-- - corp_id = 게시물 작성자 user_id (company.id가 아님)

-- 따라서 외래 키 제약 조건을 제거하거나, 
-- 또는 job_match 테이블에 match_type 컬럼을 추가하여 user-user 매칭을 구분하는 것이 좋습니다.

-- 일단 외래 키 제약 조건을 제거합니다.
-- (데이터 무결성은 애플리케이션 레벨에서 관리)

-- 확인용 쿼리
SELECT 
    CONSTRAINT_NAME,
    TABLE_NAME,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM 
    INFORMATION_SCHEMA.KEY_COLUMN_USAGE
WHERE 
    TABLE_SCHEMA = 'trustjob_db'
    AND TABLE_NAME = 'job_match'
    AND CONSTRAINT_NAME = 'fk_job_match_corp';

