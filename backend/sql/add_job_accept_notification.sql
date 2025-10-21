-- job_accept 알림 타입 추가
INSERT INTO notification_type (type_code, target, default_message, send_fcm) 
VALUES 
('job_accept', 'user', '[{postTitle}] 작업을 [{senderName}]님과 함께 하게되었어요! 😎', 1),
('job_accept', 'corp', '[{postTitle}] 작업을 [{senderName}]님과 함께 하게되었어요! 😎', 1)
ON DUPLICATE KEY UPDATE 
default_message = VALUES(default_message),
send_fcm = VALUES(send_fcm);
