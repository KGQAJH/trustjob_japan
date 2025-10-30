-- 거래 진행 상태 관리를 위한 컬럼 추가
-- job_apply 테이블에 거래 관련 상태 컬럼 추가

ALTER TABLE job_apply
ADD COLUMN payment_requested_by_worker TINYINT(1) DEFAULT 0 COMMENT '지원자가 페이 요청했는지 여부',
ADD COLUMN payment_confirmed_by_employer TINYINT(1) DEFAULT 0 COMMENT '구매자가 페이 지급 확인했는지 여부',
ADD COLUMN cancel_requested_by_worker TINYINT(1) DEFAULT 0 COMMENT '지원자가 거래 취소 요청했는지 여부',
ADD COLUMN cancel_requested_by_employer TINYINT(1) DEFAULT 0 COMMENT '구매자가 거래 취소 요청했는지 여부',
ADD COLUMN transaction_status ENUM('in_progress', 'completed', 'cancelled') DEFAULT 'in_progress' COMMENT '거래 상태',
ADD COLUMN completed_at DATETIME(3) DEFAULT NULL COMMENT '거래 완료 시간';

-- 거래 상태별 설명:
-- in_progress: 수락 후 거래 진행 중
-- completed: 양측이 페이 요청/지급 확인 완료
-- cancelled: 양측이 거래 취소 동의

-- 거래 완료 조건:
--   payment_requested_by_worker = 1 AND payment_confirmed_by_employer = 1

-- 거래 취소 조건:
--   cancel_requested_by_worker = 1 AND cancel_requested_by_employer = 1
