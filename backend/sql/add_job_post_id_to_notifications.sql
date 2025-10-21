-- notifications 테이블에 job_post_id 컬럼 추가
ALTER TABLE notifications 
ADD COLUMN job_post_id INT NULL AFTER link_url;

-- 인덱스 추가 (성능 향상)
CREATE INDEX idx_notifications_job_post_id ON notifications(job_post_id);
