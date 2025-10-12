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
-- Table structure for table `etjob_match_condition`
--

DROP TABLE IF EXISTS `etjob_match_condition`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `etjob_match_condition` (
  `idx` int NOT NULL AUTO_INCREMENT COMMENT '자동 증가 인덱스',
  `id` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '유저 ID 또는 기업 ID',
  `type` enum('user','corp') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '타입 (user/corp)',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '이름 (유저명 또는 기업명)',
  `gender` enum('male','female','none') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'none' COMMENT '성별 (유저만 해당)',
  `age` int DEFAULT NULL COMMENT '나이 (유저만 해당)',
  `region` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '근무 지역',
  `work_type` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '직종',
  `career` int DEFAULT NULL COMMENT '경력 (숫자만, 개월 수)',
  `pay` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '급여',
  `summary` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci COMMENT '매칭 조건 요약',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '조건 생성 시간',
  `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '조건 수정 시간',
  PRIMARY KEY (`idx`),
  UNIQUE KEY `uk_id_type` (`id`,`type`),
  KEY `idx_id` (`id`),
  KEY `idx_type` (`type`),
  KEY `idx_created_at` (`created_at`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='매칭 조건 - 중복 입력 불가능';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `etjob_match_condition`
--

LOCK TABLES `etjob_match_condition` WRITE;
/*!40000 ALTER TABLE `etjob_match_condition` DISABLE KEYS */;
INSERT INTO `etjob_match_condition` VALUES (1,'62','user','신유민','male',36,'서울시,부산시','fdssfdsf',NULL,'15,000',NULL,'2025-10-12 09:10:19','2025-10-12 09:10:19'),(3,'29','corp','권상주의 백두산맥 김치찜','none',NULL,'서울시,부산시','fdssfdsf',NULL,'15,000',NULL,'2025-10-12 08:46:14','2025-10-12 08:51:36');
/*!40000 ALTER TABLE `etjob_match_condition` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `etjob_match_info`
--

DROP TABLE IF EXISTS `etjob_match_info`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `etjob_match_info` (
  `idx` int NOT NULL AUTO_INCREMENT COMMENT '자동 증가 인덱스',
  `id` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '요청자 ID (userid 또는 corpid)',
  `type` enum('user','corp') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '요청자 타입',
  `target_id` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '상대방 ID',
  `target_type` enum('user','corp') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '상대방 타입',
  `match_type` enum('match','work','pay') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '매칭 단계 (match=매칭, work=작업, pay=결제)',
  `detail_type` enum('start','end','cancel') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '상세 상태 (start=시작, end=종료, cancel=취소)',
  `match_time` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '상태 변경 시간 (KST)',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '레코드 생성 시간',
  PRIMARY KEY (`idx`),
  KEY `idx_id` (`id`),
  KEY `idx_type` (`type`),
  KEY `idx_target_id` (`target_id`),
  KEY `idx_target_type` (`target_type`),
  KEY `idx_match_type` (`match_type`),
  KEY `idx_detail_type` (`detail_type`),
  KEY `idx_match_time` (`match_time`),
  KEY `idx_id_target` (`id`,`target_id`),
  KEY `idx_match_detail` (`match_type`,`detail_type`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='매칭 정보 - cancel 상태여야만 중복 입력 가능';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `etjob_match_info`
--

LOCK TABLES `etjob_match_info` WRITE;
/*!40000 ALTER TABLE `etjob_match_info` DISABLE KEYS */;
INSERT INTO `etjob_match_info` VALUES (1,'62','user','29','corp','match','end','2025-10-12 09:10:32','2025-10-12 09:10:19');
/*!40000 ALTER TABLE `etjob_match_info` ENABLE KEYS */;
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
/*!50003 CREATE*/ /*!50017 DEFINER=`strike123`@`%`*/ /*!50003 TRIGGER `trg_match_info_insert` AFTER INSERT ON `etjob_match_info` FOR EACH ROW BEGIN
  INSERT INTO `etjob_match_history` (
    `id`, `type`, `target_id`, `target_type`,
    `match_type`, `detail_type`, `match_time`
  )
  VALUES (
    NEW.id, NEW.type, NEW.target_id, NEW.target_type,
    NEW.match_type, NEW.detail_type, NEW.match_time
  );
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
/*!50003 CREATE*/ /*!50017 DEFINER=`strike123`@`%`*/ /*!50003 TRIGGER `trg_match_info_update` AFTER UPDATE ON `etjob_match_info` FOR EACH ROW BEGIN
  -- match_type 또는 detail_type이 변경되었을 때만 기록
  IF (OLD.match_type != NEW.match_type) OR (OLD.detail_type != NEW.detail_type) THEN
    INSERT INTO `etjob_match_history` (
      `id`, `type`, `target_id`, `target_type`,
      `match_type`, `detail_type`, `match_time`
    )
    VALUES (
      NEW.id, NEW.type, NEW.target_id, NEW.target_type,
      NEW.match_type, NEW.detail_type, NEW.match_time
    );
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `etjob_match_history`
--

DROP TABLE IF EXISTS `etjob_match_history`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `etjob_match_history` (
  `idx` int NOT NULL AUTO_INCREMENT COMMENT '자동 증가 인덱스',
  `id` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '요청자 ID',
  `type` enum('user','corp') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '요청자 타입',
  `target_id` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '상대방 ID',
  `target_type` enum('user','corp') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '상대방 타입',
  `match_type` enum('match','work','pay') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '매칭 단계',
  `detail_type` enum('start','end','cancel') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '상세 상태',
  `match_time` timestamp NOT NULL COMMENT '상태 변경 시간 (KST)',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '히스토리 기록 시간',
  PRIMARY KEY (`idx`),
  KEY `idx_id` (`id`),
  KEY `idx_type` (`type`),
  KEY `idx_target_id` (`target_id`),
  KEY `idx_target_type` (`target_type`),
  KEY `idx_match_type` (`match_type`),
  KEY `idx_detail_type` (`detail_type`),
  KEY `idx_match_time` (`match_time`),
  KEY `idx_id_target` (`id`,`target_id`),
  KEY `idx_created_at` (`created_at`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='매칭 히스토리 - etjob_match_info 변경 시 자동 기록';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `etjob_match_history`
--

LOCK TABLES `etjob_match_history` WRITE;
/*!40000 ALTER TABLE `etjob_match_history` DISABLE KEYS */;
INSERT INTO `etjob_match_history` VALUES (1,'62','user','29','corp','match','start','2025-10-12 09:10:19','2025-10-12 09:10:19'),(2,'62','user','29','corp','match','end','2025-10-12 09:10:32','2025-10-12 09:10:32');
/*!40000 ALTER TABLE `etjob_match_history` ENABLE KEYS */;
UNLOCK TABLES;
SET @@SESSION.SQL_LOG_BIN = @MYSQLDUMP_TEMP_LOG_BIN;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2025-10-12 18:11:11
