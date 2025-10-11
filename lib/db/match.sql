-- MySQL dump 10.13  Distrib 8.0.19, for Win64 (x86_64)
--
-- Host: trustjob-database-instance-1.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com    Database: trustjob_db
-- ------------------------------------------------------
-- Server version	8.0.39

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;
SET @MYSQLDUMP_TEMP_LOG_BIN = @@SESSION.SQL_LOG_BIN;
SET @@SESSION.SQL_LOG_BIN= 0;

--
-- GTID state at the beginning of the backup 
--

SET @@GLOBAL.GTID_PURGED=/*!80000 '+'*/ '';

--
-- Table structure for table `etjob_match_history`
--

DROP TABLE IF EXISTS `etjob_match_history`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `etjob_match_history` (
  `id` int NOT NULL AUTO_INCREMENT COMMENT '고유 ID',
  `userid` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '유저 ID',
  `corpid` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '기업 ID',
  `state` enum('ing','pay','end') COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '히스토리 상태 (근무중/급여대기/완료)',
  `time` timestamp NOT NULL COMMENT '해당 상태 시간',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '레코드 생성 시간',
  PRIMARY KEY (`id`),
  KEY `idx_userid` (`userid`),
  KEY `idx_corpid` (`corpid`),
  KEY `idx_state` (`state`),
  KEY `idx_time` (`time`),
  KEY `idx_user_corp` (`userid`,`corpid`),
  KEY `idx_user_state_time` (`userid`,`state`,`time`),
  KEY `idx_corp_state_time` (`corpid`,`state`,`time`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='일일 매칭 히스토리';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `etjob_match_history`
--

LOCK TABLES `etjob_match_history` WRITE;
/*!40000 ALTER TABLE `etjob_match_history` DISABLE KEYS */;
/*!40000 ALTER TABLE `etjob_match_history` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `etjob_match_condition`
--

DROP TABLE IF EXISTS `etjob_match_condition`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `etjob_match_condition` (
  `id` int NOT NULL AUTO_INCREMENT COMMENT '고유 ID',
  `type` enum('user','corp') COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '매칭 타입 (유저/기업)',
  `userid` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '유저 ID (type이 corp일 경우 NULL)',
  `corpid` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '기업 ID (type이 user일 경우 NULL)',
  `name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '이름 (유저명 또는 기업명)',
  `gender` enum('male','female','none') COLLATE utf8mb4_unicode_ci DEFAULT 'none' COMMENT '성별 (유저만 해당)',
  `age` int DEFAULT NULL COMMENT '나이 (유저만 해당)',
  `region` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '근무 지역',
  `work_type` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '근무 형태 (정규직, 계약직, 알바 등)',
  `pay` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '급여',
  `summary` text COLLATE utf8mb4_unicode_ci COMMENT '매칭 조건 요약',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '조건 입력 날짜',
  `match_state` enum('none','start','complete') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'none' COMMENT '매칭 상태',
  `match_time` timestamp NULL DEFAULT NULL COMMENT '매칭 완료 시간 (start → complete)',
  `working` enum('none','start','end') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'none' COMMENT '근무 상태',
  `work_start_time` timestamp NULL DEFAULT NULL COMMENT '근무 시작 시간 (none → start)',
  `work_end_time` timestamp NULL DEFAULT NULL COMMENT '근무 종료 시간 (start → end)',
  `pay_state` enum('none','complete') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'none' COMMENT '급여 지급 상태',
  `payment_complete_time` timestamp NULL DEFAULT NULL COMMENT '급여 지급 완료 시간 (none → complete)',
  `cancel_type` enum('none','true') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'none' COMMENT '취소 여부',
  `cancel_time` timestamp NULL DEFAULT NULL COMMENT '취소 시간 (none → true)',
  PRIMARY KEY (`id`),
  KEY `idx_userid` (`userid`),
  KEY `idx_corpid` (`corpid`),
  KEY `idx_type` (`type`),
  KEY `idx_match_state` (`match_state`),
  KEY `idx_working` (`working`),
  KEY `idx_pay_state` (`pay_state`),
  KEY `idx_created_at` (`created_at`),
  KEY `idx_match_working_state` (`match_state`,`working`,`pay_state`),
  KEY `idx_user_created` (`userid`,`created_at`),
  KEY `idx_corp_created` (`corpid`,`created_at`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='일일 매칭 조건 및 상태 관리';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `etjob_match_condition`
--

LOCK TABLES `etjob_match_condition` WRITE;
/*!40000 ALTER TABLE `etjob_match_condition` DISABLE KEYS */;
INSERT INTO `etjob_match_condition` VALUES (1,'user','62','29','테스트 유저','male',25,'서울 강남구','알바','시급 15,000원','주말 알바 희망','2025-10-10 14:56:24','none',NULL,'none',NULL,NULL,'none',NULL,'none',NULL),(2,'corp','62','29','테스트 기업','none',NULL,'서울 강남구','알바','시급 15,000원','주말 근무자 모집','2025-10-10 14:56:24','none',NULL,'none',NULL,NULL,'none',NULL,'none',NULL),(3,'user','62','8','신유민','male',36,'서울시,부산시','정규직,계약직','상관없음','fdssfdsf 매칭 (점수: 80)','2025-10-10 18:40:36','complete','2025-10-10 18:40:36','none',NULL,NULL,'none',NULL,'none',NULL),(4,'user','62','8','신유민','male',36,'서울시,부산시','정규직,계약직','상관없음','fdssfdsf 매칭 (점수: 80)','2025-10-10 18:59:49','complete','2025-10-10 18:59:49','none',NULL,NULL,'none',NULL,'none',NULL),(5,'user','62','36','신유민','male',36,'서울시,부산시','정규직,계약직','최저시급 이상',NULL,'2025-10-10 19:10:04','complete','2025-10-10 19:10:04','none',NULL,NULL,'none',NULL,'none',NULL),(6,'user','62','36','신유민','male',36,'서울시,부산시','정규직,계약직','최저시급 이상',NULL,'2025-10-10 19:16:07','complete','2025-10-10 19:16:07','none',NULL,NULL,'none',NULL,'none',NULL),(7,'user','62','8','신유민','male',36,'서울시,부산시','정규직,계약직','상관없음',NULL,'2025-10-10 19:39:51','complete','2025-10-10 19:39:51','none',NULL,NULL,'none',NULL,'none',NULL),(8,'user','62','36','신유민','male',36,'서울시,부산시','정규직,계약직','최저시급 이상',NULL,'2025-10-11 04:48:27','','2025-10-11 04:48:27','none',NULL,NULL,'none',NULL,'none',NULL);
/*!40000 ALTER TABLE `etjob_match_condition` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'STRICT_TRANS_TABLES' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`strike123`@`%`*/ /*!50003 TRIGGER `trg_match_work_start` AFTER UPDATE ON `etjob_match_condition` FOR EACH ROW BEGIN
  DECLARE v_userid VARCHAR(50);
  DECLARE v_corpid VARCHAR(50);

  -- working이 none에서 start로 변경되었을 때
  IF OLD.working = 'none' AND NEW.working = 'start' THEN
    -- userid와 corpid 설정
    SET v_userid = COALESCE(NEW.userid, '');
    SET v_corpid = COALESCE(NEW.corpid, '');

    -- userid와 corpid가 모두 있을 때만 히스토리 추가
    IF v_userid != '' AND v_corpid != '' THEN
      INSERT INTO `etjob_match_history` (`userid`, `corpid`, `state`, `time`)
      VALUES (v_userid, v_corpid, 'ing', NEW.work_start_time);
    END IF;
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'STRICT_TRANS_TABLES' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`strike123`@`%`*/ /*!50003 TRIGGER `trg_match_work_end` AFTER UPDATE ON `etjob_match_condition` FOR EACH ROW BEGIN
  DECLARE v_userid VARCHAR(50);
  DECLARE v_corpid VARCHAR(50);

  -- working이 start에서 end로 변경되었을 때
  IF OLD.working = 'start' AND NEW.working = 'end' THEN
    -- userid와 corpid 설정
    SET v_userid = COALESCE(NEW.userid, '');
    SET v_corpid = COALESCE(NEW.corpid, '');

    -- userid와 corpid가 모두 있을 때만 히스토리 추가
    IF v_userid != '' AND v_corpid != '' THEN
      INSERT INTO `etjob_match_history` (`userid`, `corpid`, `state`, `time`)
      VALUES (v_userid, v_corpid, 'pay', NEW.work_end_time);
    END IF;
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'STRICT_TRANS_TABLES' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`strike123`@`%`*/ /*!50003 TRIGGER `trg_match_payment_complete` AFTER UPDATE ON `etjob_match_condition` FOR EACH ROW BEGIN
  DECLARE v_userid VARCHAR(50);
  DECLARE v_corpid VARCHAR(50);

  -- pay_state가 none에서 complete로 변경되었을 때
  IF OLD.pay_state = 'none' AND NEW.pay_state = 'complete' THEN
    -- userid와 corpid 설정
    SET v_userid = COALESCE(NEW.userid, '');
    SET v_corpid = COALESCE(NEW.corpid, '');

    -- userid와 corpid가 모두 있을 때만 히스토리 추가
    IF v_userid != '' AND v_corpid != '' THEN
      INSERT INTO `etjob_match_history` (`userid`, `corpid`, `state`, `time`)
      VALUES (v_userid, v_corpid, 'end', NEW.payment_complete_time);
    END IF;
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
SET @@SESSION.SQL_LOG_BIN = @MYSQLDUMP_TEMP_LOG_BIN;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2025-10-11 13:49:35
