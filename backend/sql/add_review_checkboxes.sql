-- 리뷰 체크박스 항목 추가
-- job_review 테이블에 체크박스 항목을 저장할 컬럼 추가

-- 컬럼이 이미 존재하는 경우 에러가 발생할 수 있으므로 주의
ALTER TABLE job_review
-- 구매자(기업 → 유저) 평가 항목
ADD COLUMN buyer_kind TINYINT(1) DEFAULT 0 COMMENT '구매자: 친절해요',
ADD COLUMN buyer_response TINYINT(1) DEFAULT 0 COMMENT '구매자: 잇톡 응답이 빨라요',
ADD COLUMN buyer_skilled TINYINT(1) DEFAULT 0 COMMENT '구매자: 일잘러에요',
ADD COLUMN buyer_punctual TINYINT(1) DEFAULT 0 COMMENT '구매자: 근무 시간을 잘 지켜요',
ADD COLUMN buyer_rehire TINYINT(1) DEFAULT 0 COMMENT '구매자: 다음에도 일을 맡기고 싶어요',

-- 판매자(유저 → 기업) 평가 항목
ADD COLUMN seller_detailed TINYINT(1) DEFAULT 0 COMMENT '판매자: 해야할 일에 대해 자세히 설명해줬어요',
ADD COLUMN seller_response TINYINT(1) DEFAULT 0 COMMENT '판매자: 잇톡 응답이 빨라요',
ADD COLUMN seller_payment TINYINT(1) DEFAULT 0 COMMENT '판매자: 페이 지급이 빨라요',
ADD COLUMN seller_kind TINYINT(1) DEFAULT 0 COMMENT '판매자: 친절해요',
ADD COLUMN seller_timekeeping TINYINT(1) DEFAULT 0 COMMENT '판매자: 약속된 시간을 잘 지켜요';

-- 체크박스 의미:
-- 구매자(기업 → 유저) 평가 시:
--   buyer_kind: 친절해요!
--   buyer_response: 잇톡 응답이 빨라요!
--   buyer_skilled: 일잘러에요!
--   buyer_punctual: 근무 시간을 잘 지켜요!
--   buyer_rehire: 다음에도 일을 맡기고 싶어요!

-- 판매자(유저 → 기업) 평가 시:
--   seller_detailed: 해야할 일에 대해 자세히 설명해줬어요!
--   seller_response: 잇톡 응답이 빨라요!
--   seller_payment: 페이 지급이 빨라요!
--   seller_kind: 친절해요!
--   seller_timekeeping: 약속된 시간을 잘 지켜요!
