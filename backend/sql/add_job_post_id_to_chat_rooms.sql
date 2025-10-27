-- chat_rooms 테이블에 job_post_id 컬럼 추가
-- 게시물 기반 채팅방과 매칭 기반 채팅방을 구분하기 위한 필드

ALTER TABLE chat_rooms 
ADD COLUMN job_post_id INT NULL AFTER user_id,
ADD INDEX idx_chat_rooms_job_post_id (job_post_id);

-- 기존 채팅방은 모두 매칭 기반(job_post_id = NULL)으로 유지됨
-- 게시물 기반 채팅방은 job_post_id에 게시물 ID가 저장됨


