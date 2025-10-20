-- job_apply 알림 타입 추가
-- 실행 방법: 원격 서버에서 mysql -u root -p trustjob < add_job_apply_notification_type.sql

USE trustjob;

-- job_apply 알림 타입 추가 (중복 방지)
INSERT IGNORE INTO notification_type (type_code, target, default_message, send_fcm) 
VALUES 
('job_apply', 'user', '[{user}]님이 [{postTitle}] 게시물에 지원했습니다! 🙌', 1),
('job_apply', 'corp', '[{user}]님이 [{postTitle}] 게시물에 지원했습니다! 🙌', 1);

-- 추가 확인
SELECT * FROM notification_type WHERE type_code = 'job_apply';
