-- job_apply 테이블의 외래 키 제약 조건 수정
-- user_type이 'corp'인 경우 user_id에 corp_id가 들어가므로
-- users 테이블을 참조하는 외래 키 제약 조건을 제거해야 함

USE trustjob_test_db;

-- 1. 기존 외래 키 제약 조건 제거
SET @constraint_exists = (
    SELECT COUNT(*) 
    FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE 
    WHERE TABLE_SCHEMA = 'trustjob_test_db' 
    AND TABLE_NAME = 'job_apply' 
    AND CONSTRAINT_NAME = 'fk_job_apply_user'
);

SET @sql = IF(@constraint_exists > 0,
    'ALTER TABLE job_apply DROP FOREIGN KEY fk_job_apply_user',
    'SELECT "Foreign key constraint fk_job_apply_user does not exist" AS message'
);

PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. 확인용 쿼리
SELECT 
    CONSTRAINT_NAME,
    TABLE_NAME,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'trustjob_test_db'
AND TABLE_NAME = 'job_apply'
AND CONSTRAINT_NAME LIKE 'fk_%';




