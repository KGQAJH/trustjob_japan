-- ===============================================
-- TrustJob Database Fix: uploaded_shortforms_corp 테이블 생성
-- ===============================================
--
-- 목적: matching_user_corp.js에서 발생하는 ER_NO_SUCH_TABLE 오류 해결
-- 오류: Table 'trustjob_db.uploaded_shortforms_corp' doesn't exist
-- 발생 위치: matching_user_corp.js:213 (getFirstCorpShortform 함수)
--
-- 작성일: 2025-10-13
-- 작성자: Claude Code AI
--
-- ===============================================

-- 1. 기존 테이블 삭제 (있을 경우)
DROP TABLE IF EXISTS `uploaded_shortforms_corp`;

-- 2. uploaded_shortforms_corp 테이블 생성
-- uploaded_shortforms (유저용) 테이블 구조를 기반으로 corp_id로 변경
CREATE TABLE `uploaded_shortforms_corp` (
  `id` int NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL COMMENT '기업 ID (company 테이블 참조)',
  `original_name` varchar(255) NOT NULL COMMENT '원본 파일명',
  `s3_key` varchar(255) NOT NULL COMMENT 'S3 원본 파일 키',
  `s3_url` varchar(2083) NOT NULL COMMENT 'S3 원본 파일 URL',
  `compressed_s3_key` varchar(255) NOT NULL COMMENT 'S3 압축 파일 키',
  `compressed_s3_url` varchar(2083) NOT NULL COMMENT 'S3 압축 파일 URL',
  `thumbnail_key` varchar(255) NOT NULL COMMENT 'S3 썸네일 키',
  `thumbnail_url` varchar(2083) NOT NULL COMMENT 'S3 썸네일 URL',
  `duration_sec` smallint NOT NULL COMMENT '영상 길이 (초)',
  `saved_name` varchar(255) NOT NULL COMMENT '저장된 파일명',
  `upload_date` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '업로드 일시',
  PRIMARY KEY (`id`),
  KEY `idx_corp_id` (`corp_id`),
  KEY `idx_upload_date` (`upload_date`)
) ENGINE=InnoDB AUTO_INCREMENT=1 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='기업 숏폼 업로드 관리';

-- 3. 테이블 생성 확인
SELECT
  TABLE_NAME,
  TABLE_ROWS,
  CREATE_TIME,
  TABLE_COMMENT
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'trustjob_db'
  AND TABLE_NAME = 'uploaded_shortforms_corp';

-- ===============================================
-- 배포 후 확인 쿼리
-- ===============================================

-- 테이블 구조 확인
-- DESCRIBE uploaded_shortforms_corp;

-- 테이블 존재 여부 확인
-- SHOW TABLES LIKE 'uploaded_shortforms%';

-- 예상 출력:
-- +----------------------------------+
-- | Tables_in_trustjob_db (uploaded_shortforms%) |
-- +----------------------------------+
-- | uploaded_shortforms              |
-- | uploaded_shortforms_corp         |
-- +----------------------------------+

-- ===============================================
-- 테스트 데이터 삽입 (선택 사항)
-- ===============================================

-- 테스트용 샘플 데이터 (corp_id = 1 기준)
-- INSERT INTO uploaded_shortforms_corp
-- (corp_id, original_name, s3_key, s3_url, compressed_s3_key, compressed_s3_url,
--  thumbnail_key, thumbnail_url, duration_sec, saved_name)
-- VALUES
-- (1, 'test_corp_video.mp4',
--  'corp/1/test-original.mp4',
--  'https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/corp/1/test-original.mp4',
--  'corp/1/test-compressed.mp4',
--  'https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/corp/1/test-compressed.mp4',
--  'corp/1/test-thumb.jpg',
--  'https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/corp/1/test-thumb.jpg',
--  15,
--  'corp-1-test-video');

-- ===============================================
-- 롤백 방법 (문제 발생 시)
-- ===============================================

-- 테이블 삭제
-- DROP TABLE IF EXISTS `uploaded_shortforms_corp`;

-- ===============================================
-- 참고 사항
-- ===============================================

-- 1. uploaded_shortforms (유저용)와 동일한 구조로 생성
-- 2. corp_id는 company 테이블의 id를 참조
-- 3. 인덱스는 조회 성능을 위해 corp_id와 upload_date에 생성
-- 4. AUTO_INCREMENT는 1부터 시작
-- 5. 기존 데이터가 없으므로 데이터 마이그레이션 불필요

-- ===============================================
-- 서버 배포 절차
-- ===============================================

-- 1. 서버 접속
--    ssh ubuntu@15.165.253.125

-- 2. MySQL 접속
--    mysql -h trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com \
--      -u strike123 -p trustjob_db

-- 3. SQL 파일 실행
--    source /path/to/DATABASE_FIX_uploaded_shortforms_corp.sql;
--    또는 복사-붙여넣기로 직접 실행

-- 4. 테이블 생성 확인
--    SHOW TABLES LIKE 'uploaded_shortforms%';
--    DESCRIBE uploaded_shortforms_corp;

-- 5. PM2 재시작
--    exit  (MySQL 종료)
--    pm2 restart trustjob-server

-- 6. 에러 로그 확인
--    pm2 logs trustjob-server --lines 50 | grep -i "uploaded_shortforms_corp"
--    (에러가 사라져야 함)

-- ===============================================
