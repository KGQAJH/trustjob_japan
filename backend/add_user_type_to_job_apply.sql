-- job_apply 테이블에 user_type 컬럼 추가
ALTER TABLE `job_apply` 
ADD COLUMN `user_type` ENUM('user', 'corp') NOT NULL DEFAULT 'user' AFTER `user_id`;

-- 기존 데이터 업데이트 (모든 기존 데이터를 'user'로 설정)
UPDATE `job_apply` SET `user_type` = 'user' WHERE `user_type` IS NULL;

-- 인덱스 추가 (성능 최적화)
ALTER TABLE `job_apply` 
ADD INDEX `idx_job_apply_user_type` (`user_type`);

-- 복합 인덱스 추가 (post_id, user_id, user_type)
ALTER TABLE `job_apply` 
ADD INDEX `idx_job_apply_post_user_type` (`post_id`, `user_id`, `user_type`);
