-- job_post 테이블에 누락된 컬럼 안전하게 추가
-- MySQL 5.7 이상 호환
-- 실행 방법: 
-- 1. MySQL 접속: mysql -u root -p
-- 2. 데이터베이스 선택: USE trustjob;
-- 3. 이 파일 실행: source /path/to/add_job_post_columns_safe.sql

-- 현재 테이블 구조 확인
DESCRIBE job_post;

-- image_url 컬럼 추가 (에러 무시)
SET @query = (
  SELECT IF(
    COUNT(*) = 0,
    'ALTER TABLE job_post ADD COLUMN image_url VARCHAR(512) NULL COMMENT "게시글 첨부 이미지 URL"',
    'SELECT "image_url 컬럼이 이미 존재합니다" AS message'
  )
  FROM INFORMATION_SCHEMA.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'job_post'
    AND COLUMN_NAME = 'image_url'
);
PREPARE stmt FROM @query;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- image_key 컬럼 추가 (에러 무시)
SET @query = (
  SELECT IF(
    COUNT(*) = 0,
    'ALTER TABLE job_post ADD COLUMN image_key VARCHAR(256) NULL COMMENT "게시글 첨부 이미지 S3 키"',
    'SELECT "image_key 컬럼이 이미 존재합니다" AS message'
  )
  FROM INFORMATION_SCHEMA.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'job_post'
    AND COLUMN_NAME = 'image_key'
);
PREPARE stmt FROM @query;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- location_text 컬럼 확인 및 추가
SET @query = (
  SELECT IF(
    COUNT(*) = 0,
    'ALTER TABLE job_post ADD COLUMN location_text VARCHAR(255) NULL COMMENT "위치 정보"',
    'SELECT "location_text 컬럼이 이미 존재합니다" AS message'
  )
  FROM INFORMATION_SCHEMA.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'job_post'
    AND COLUMN_NAME = 'location_text'
);
PREPARE stmt FROM @query;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- pay_unit 컬럼 확인 및 추가
SET @query = (
  SELECT IF(
    COUNT(*) = 0,
    'ALTER TABLE job_post ADD COLUMN pay_unit VARCHAR(50) NULL COMMENT "급여 단위 (시급/일급/건당)"',
    'SELECT "pay_unit 컬럼이 이미 존재합니다" AS message'
  )
  FROM INFORMATION_SCHEMA.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'job_post'
    AND COLUMN_NAME = 'pay_unit'
);
PREPARE stmt FROM @query;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 결과 확인
SELECT '=== 컬럼 추가 완료 ===' AS status;

SELECT 
  COLUMN_NAME AS '컬럼명',
  COLUMN_TYPE AS '데이터타입',
  IS_NULLABLE AS 'NULL허용',
  COLUMN_DEFAULT AS '기본값',
  COLUMN_COMMENT AS '설명'
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME = 'job_post'
  AND COLUMN_NAME IN ('image_url', 'image_key', 'location_text', 'pay_unit')
ORDER BY COLUMN_NAME;

-- 테이블 전체 구조 확인
SELECT '=== job_post 테이블 전체 구조 ===' AS status;
DESCRIBE job_post;

