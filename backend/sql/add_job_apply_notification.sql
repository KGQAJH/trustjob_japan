-- job_apply 알림 타입 추가
INSERT INTO notification_type (type_code, target, default_message, send_fcm) 
VALUES 
('job_apply', 'user', '[{user}]님이 [{postTitle}] 게시물에 지원했습니다! 🙌', 1),
('job_apply', 'corp', '[{user}]님이 [{postTitle}] 게시물에 지원했습니다! 🙌', 1)
ON DUPLICATE KEY UPDATE 
default_message = VALUES(default_message),
send_fcm = VALUES(send_fcm);
