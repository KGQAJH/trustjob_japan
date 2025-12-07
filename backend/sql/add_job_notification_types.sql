-- 직잡 관련 알림 타입 추가 (누락된 타입 포함)
-- 실행 방법: mysql -u root -p trustjob_db < add_job_notification_types.sql

USE trustjob_db;

-- =====================================================
-- 1. job_apply: 지원 알림
-- =====================================================
INSERT IGNORE INTO notification_type (type_code, target, default_message, send_fcm)
VALUES
  ('job_apply', 'user', '[{user}]님이 [{postTitle}] 게시물에 지원했습니다!', 1),
  ('job_apply', 'corp', '[{user}]님이 [{postTitle}] 게시물에 지원했습니다!', 1);

-- =====================================================
-- 2. payment_requested: 페이 요청 알림
-- =====================================================
INSERT IGNORE INTO notification_type (type_code, target, default_message, send_fcm)
VALUES
  ('payment_requested', 'user', '{senderName}님이 [{post_title}] 게시물의 페이 지급을 요청하였습니다!', 1),
  ('payment_requested', 'corp', '{senderName}님이 [{post_title}] 게시물의 페이 지급을 요청하였습니다!', 1);

-- =====================================================
-- 3. payment_confirmed: 페이 지급 확인 알림
-- =====================================================
INSERT IGNORE INTO notification_type (type_code, target, default_message, send_fcm)
VALUES
  ('payment_confirmed', 'user', '{senderName}님이 [{post_title}] 게시물의 페이 지급을 확인하였습니다!', 1),
  ('payment_confirmed', 'corp', '{senderName}님이 [{post_title}] 게시물의 페이 지급을 확인하였습니다!', 1);

-- =====================================================
-- 4. transaction_completed: 거래 완료 알림 (NEW)
-- =====================================================
INSERT IGNORE INTO notification_type (type_code, target, default_message, send_fcm)
VALUES
  ('transaction_completed', 'user', '[{post_title}] 거래가 완료되었습니다! 리뷰를 작성해주세요.', 1),
  ('transaction_completed', 'corp', '[{post_title}] 거래가 완료되었습니다! 리뷰를 작성해주세요.', 1);

-- =====================================================
-- 5. cancel_requested: 취소 요청 알림 (NEW)
-- =====================================================
INSERT IGNORE INTO notification_type (type_code, target, default_message, send_fcm)
VALUES
  ('cancel_requested', 'user', '[{post_title}] 거래 취소가 요청되었습니다.', 1),
  ('cancel_requested', 'corp', '[{post_title}] 거래 취소가 요청되었습니다.', 1);

-- =====================================================
-- 확인용 쿼리
-- =====================================================
SELECT type_code, target, default_message, send_fcm
FROM notification_type
WHERE type_code IN ('job_apply', 'payment_requested', 'payment_confirmed', 'transaction_completed', 'cancel_requested')
ORDER BY type_code, target;
