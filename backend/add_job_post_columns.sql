-- job_post 테이블에 누락된 컬럼 추가
-- 실행 방법: mysql -u root -p your_database < add_job_post_columns.sql

USE trustjob;

-- 1. image_url 컬럼 추가
ALTER TABLE job_post 
ADD COLUMN IF NOT EXISTS image_url VARCHAR(512) NULL COMMENT '게시글 첨부 이미지 URL';

-- 2. image_key 컬럼 추가
ALTER TABLE job_post 
ADD COLUMN IF NOT EXISTS image_key VARCHAR(256) NULL COMMENT '게시글 첨부 이미지 S3 키';

-- 3. 기존 컬럼 확인 및 수정
-- location_text가 없으면 추가
ALTER TABLE job_post 
ADD COLUMN IF NOT EXISTS location_text VARCHAR(255) NULL COMMENT '위치 정보';

-- pay_unit이 없으면 추가
ALTER TABLE job_post 
ADD COLUMN IF NOT EXISTS pay_unit VARCHAR(50) NULL COMMENT '급여 단위 (시급/일급/건당)';

-- 결과 확인
SELECT 
  TABLE_NAME,
  COLUMN_NAME,
  COLUMN_TYPE,
  IS_NULLABLE,
  COLUMN_DEFAULT,
  COLUMN_COMMENT
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME = 'job_post'
  AND COLUMN_NAME IN ('image_url', 'image_key', 'location_text', 'pay_unit')
ORDER BY COLUMN_NAME;

-- 최근 데이터 확인
SELECT 
  id, 
  title, 
  location_text, 
  pay_amount, 
  pay_unit, 
  image_url,
  created_at
FROM job_post 
ORDER BY created_at DESC 
LIMIT 5;

