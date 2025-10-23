-- MySQL 시간대를 KST(한국 시간)로 설정하는 SQL 스크립트

-- 1. 현재 시간대 확인
SELECT @@global.time_zone, @@session.time_zone;

-- 2. 세션 시간대를 KST로 설정 (현재 세션만)
SET time_zone = '+09:00';

-- 3. 전역 시간대를 KST로 설정 (서버 재시작 후에도 유지)
-- 주의: 이 설정은 MySQL 서버 재시작 후에도 유지되려면 my.cnf 파일에 추가해야 함
-- SET GLOBAL time_zone = '+09:00';

-- 4. 시간대 설정 확인
SELECT @@global.time_zone, @@session.time_zone;

-- 5. 현재 시간 확인 (KST 기준)
SELECT NOW() as current_time_kst;
