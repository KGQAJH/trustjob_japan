-- 신고 테이블에 job_post 타입 추가 및 user_id, corp_id 컬럼 추가
-- 실행 날짜: 2025-12

-- 1. reports 테이블의 reported_type에 'job_post' 추가
ALTER TABLE reports
MODIFY COLUMN reported_type ENUM('user', 'corp', 'job_post') NOT NULL COMMENT '신고 대상 타입';

-- 2. reports 테이블에 user_id, corp_id 컬럼 추가 (이미 있으면 무시)
ALTER TABLE reports
ADD COLUMN IF NOT EXISTS user_id VARCHAR(255) NULL COMMENT '관련 유저 ID' AFTER reported_id,
ADD COLUMN IF NOT EXISTS corp_id VARCHAR(255) NULL COMMENT '관련 기업 ID' AFTER user_id;

-- 3. report_counts 테이블의 target_type에 'job_post' 추가
ALTER TABLE report_counts
MODIFY COLUMN target_type ENUM('user', 'corp', 'job_post') NOT NULL COMMENT '대상 타입';

-- 4. report_counts 테이블에 user_id, corp_id 컬럼 추가 (이미 있으면 무시)
ALTER TABLE report_counts
ADD COLUMN IF NOT EXISTS user_id VARCHAR(255) NULL COMMENT '관련 유저 ID' AFTER target_id,
ADD COLUMN IF NOT EXISTS corp_id VARCHAR(255) NULL COMMENT '관련 기업 ID' AFTER user_id;

-- 5. 인덱스 추가
ALTER TABLE reports ADD INDEX IF NOT EXISTS idx_user_id (user_id);
ALTER TABLE reports ADD INDEX IF NOT EXISTS idx_corp_id (corp_id);
ALTER TABLE report_counts ADD INDEX IF NOT EXISTS idx_user_id (user_id);
ALTER TABLE report_counts ADD INDEX IF NOT EXISTS idx_corp_id (corp_id);
