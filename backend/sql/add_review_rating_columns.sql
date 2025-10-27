-- job_review 테이블에 세부 평가 항목 컬럼 추가
-- 작성일: 2025-10-26
-- 목적: 친절함, 답변 속도, 설명의 구체성, 일하는 환경 평가 항목 추가

ALTER TABLE `job_review`
ADD COLUMN `rating_kindness` tinyint unsigned DEFAULT 0 COMMENT '친절함 (0-5)',
ADD COLUMN `rating_response_speed` tinyint unsigned DEFAULT 0 COMMENT '답변 속도 (0-5)',
ADD COLUMN `rating_detail` tinyint unsigned DEFAULT 0 COMMENT '설명의 구체성 (0-5)',
ADD COLUMN `rating_environment` tinyint unsigned DEFAULT 0 COMMENT '일하는 환경 (0-5)';

-- 컬럼 추가 확인
DESC job_review;
