-- job_post 테이블에 이미지 관련 컬럼 추가
-- 이미 존재하는 경우 에러가 발생하지 않도록 처리

-- image_url 컬럼 추가 (이미 존재하면 무시)
SET @sql = CONCAT('ALTER TABLE job_post ADD COLUMN image_url VARCHAR(512) NULL');
SET @check = (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS 
              WHERE TABLE_SCHEMA = DATABASE() 
              AND TABLE_NAME = 'job_post' 
              AND COLUMN_NAME = 'image_url');

SET @sql = IF(@check = 0, @sql, 'SELECT ''image_url already exists''');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- image_key 컬럼 추가 (이미 존재하면 무시)
SET @sql = CONCAT('ALTER TABLE job_post ADD COLUMN image_key VARCHAR(256) NULL');
SET @check = (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS 
              WHERE TABLE_SCHEMA = DATABASE() 
              AND TABLE_NAME = 'job_post' 
              AND COLUMN_NAME = 'image_key');

SET @sql = IF(@check = 0, @sql, 'SELECT ''image_key already exists''');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 결과 확인
SELECT 
  COLUMN_NAME,
  COLUMN_TYPE,
  IS_NULLABLE,
  COLUMN_DEFAULT
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME = 'job_post'
  AND COLUMN_NAME IN ('image_url', 'image_key', 'pay_unit')
ORDER BY COLUMN_NAME;

