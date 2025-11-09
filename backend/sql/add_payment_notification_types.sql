-- 페이 요청/지급 확인 알림 타입 추가
-- 실행 방법: 원격 서버에서 mysql -u root -p trustjob_db < add_payment_notification_types.sql
-- 또는 MySQL 클라이언트에서 직접 실행

USE trustjob_db;

-- payment_requested: 페이 요청 알림 (지원자가 작성자에게)
INSERT IGNORE INTO notification_type (type_code, target, default_message, send_fcm) 
VALUES 
  ('payment_requested', 'user', '{senderName}님이 [{post_title}] 게시물의 페이 지급을 요청하였습니다!', 1),
  ('payment_requested', 'corp', '{senderName}님이 [{post_title}] 게시물의 페이 지급을 요청하였습니다!', 1);

-- payment_confirmed: 페이 지급 확인 알림 (작성자가 지원자에게)
INSERT IGNORE INTO notification_type (type_code, target, default_message, send_fcm) 
VALUES 
  ('payment_confirmed', 'user', '{senderName}님이 [{post_title}] 게시물의 페이 지급을 확인하였습니다!', 1),
  ('payment_confirmed', 'corp', '{senderName}님이 [{post_title}] 게시물의 페이 지급을 확인하였습니다!', 1);

-- 확인용 쿼리
SELECT * FROM notification_type WHERE type_code IN ('payment_requested', 'payment_confirmed');

