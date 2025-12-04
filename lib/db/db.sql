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
-- Table structure for table `99.non_use_employee_affiliations`
--

DROP TABLE IF EXISTS `99.non_use_employee_affiliations`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `99.non_use_employee_affiliations` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `corp_id` int NOT NULL,
  `affiliation_code` varchar(50) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  KEY `corp_id` (`corp_id`),
  CONSTRAINT `99.non_use_employee_affiliations_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `99.non_use_employee_affiliations_ibfk_2` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `99.non_use_employee_affiliations`
--

LOCK TABLES `99.non_use_employee_affiliations` WRITE;
/*!40000 ALTER TABLE `99.non_use_employee_affiliations` DISABLE KEYS */;
/*!40000 ALTER TABLE `99.non_use_employee_affiliations` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `99.non_use_employee_roles`
--

DROP TABLE IF EXISTS `99.non_use_employee_roles`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `99.non_use_employee_roles` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `corp_id` int NOT NULL,
  `role` enum('일반','매니저','관리자') NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  KEY `corp_id` (`corp_id`),
  CONSTRAINT `99.non_use_employee_roles_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `99.non_use_employee_roles_ibfk_2` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `99.non_use_employee_roles`
--

LOCK TABLES `99.non_use_employee_roles` WRITE;
/*!40000 ALTER TABLE `99.non_use_employee_roles` DISABLE KEYS */;
/*!40000 ALTER TABLE `99.non_use_employee_roles` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `99.non_use_employee_salary`
--

DROP TABLE IF EXISTS `99.non_use_employee_salary`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `99.non_use_employee_salary` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `corp_id` int NOT NULL,
  `salary_type` enum('시급','일급','연봉') CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL,
  `salary_amount` int NOT NULL,
  `incentive` int DEFAULT '0',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  KEY `corp_id` (`corp_id`),
  CONSTRAINT `99.non_use_employee_salary_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `99.non_use_employee_salary_ibfk_2` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `99.non_use_employee_salary`
--

LOCK TABLES `99.non_use_employee_salary` WRITE;
/*!40000 ALTER TABLE `99.non_use_employee_salary` DISABLE KEYS */;
/*!40000 ALTER TABLE `99.non_use_employee_salary` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `99.non_use_employee_salary_allowances`
--

DROP TABLE IF EXISTS `99.non_use_employee_salary_allowances`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `99.non_use_employee_salary_allowances` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `corp_id` int NOT NULL,
  `name` varchar(100) NOT NULL,
  `amount` int NOT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `ux_esa_user_corp_name` (`user_id`,`corp_id`,`name`),
  KEY `idx_user_company` (`user_id`,`corp_id`),
  KEY `fk_esa_corp` (`corp_id`),
  CONSTRAINT `fk_esa_corp` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_esa_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `99.non_use_employee_salary_allowances`
--

LOCK TABLES `99.non_use_employee_salary_allowances` WRITE;
/*!40000 ALTER TABLE `99.non_use_employee_salary_allowances` DISABLE KEYS */;
/*!40000 ALTER TABLE `99.non_use_employee_salary_allowances` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `99.non_use_hrm_events`
--

DROP TABLE IF EXISTS `99.non_use_hrm_events`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `99.non_use_hrm_events` (
  `id` int NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL,
  `user_id` int DEFAULT NULL,
  `username` varchar(50) DEFAULT NULL,
  `title` varchar(100) NOT NULL,
  `event_type` enum('출근','일반','휴가','휴직') CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci DEFAULT '일반',
  `event_date` date NOT NULL,
  `start_time` time DEFAULT NULL,
  `end_time` time DEFAULT NULL,
  `is_all_day` tinyint(1) DEFAULT '0',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  KEY `corp_id` (`corp_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `99.non_use_hrm_events_ibfk_1` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`),
  CONSTRAINT `99.non_use_hrm_events_ibfk_2` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=331 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `99.non_use_hrm_events`
--

LOCK TABLES `99.non_use_hrm_events` WRITE;
/*!40000 ALTER TABLE `99.non_use_hrm_events` DISABLE KEYS */;
/*!40000 ALTER TABLE `99.non_use_hrm_events` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `99.non_use_hrm_events_requests`
--

DROP TABLE IF EXISTS `99.non_use_hrm_events_requests`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `99.non_use_hrm_events_requests` (
  `id` int NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL,
  `user_id` int DEFAULT NULL,
  `username` varchar(50) DEFAULT NULL,
  `title` varchar(100) NOT NULL,
  `event_type` enum('출근','일반','휴가','휴직') DEFAULT '일반',
  `event_date` date NOT NULL,
  `start_time` time DEFAULT NULL,
  `end_time` time DEFAULT NULL,
  `is_all_day` tinyint(1) DEFAULT '0',
  `status` enum('대기','승인','거절') DEFAULT '대기',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  KEY `corp_id` (`corp_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `99.non_use_hrm_events_requests_ibfk_1` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`),
  CONSTRAINT `99.non_use_hrm_events_requests_ibfk_2` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_hrm_events_requests_corp` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `99.non_use_hrm_events_requests`
--

LOCK TABLES `99.non_use_hrm_events_requests` WRITE;
/*!40000 ALTER TABLE `99.non_use_hrm_events_requests` DISABLE KEYS */;
/*!40000 ALTER TABLE `99.non_use_hrm_events_requests` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `ad_expiry_pending_broadcasts`
--

DROP TABLE IF EXISTS `ad_expiry_pending_broadcasts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `ad_expiry_pending_broadcasts` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL COMMENT '광고를 소유했던 유저 ID',
  `ad_type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '만료된 광고 타입',
  `expired_at` datetime NOT NULL COMMENT '광고가 만료된 시간',
  `broadcast_scheduled_at` datetime NOT NULL COMMENT '브로드캐스트 예정 시간',
  `broadcast_sent` tinyint(1) DEFAULT '0' COMMENT '브로드캐스트 전송 여부',
  `skipped` tinyint(1) DEFAULT '0' COMMENT '재구매로 스킵됨',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_user_ad_type` (`user_id`,`ad_type`,`expired_at`),
  KEY `idx_broadcast_schedule` (`broadcast_scheduled_at`,`broadcast_sent`),
  KEY `idx_cleanup` (`expired_at`)
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `ad_expiry_pending_broadcasts`
--

LOCK TABLES `ad_expiry_pending_broadcasts` WRITE;
/*!40000 ALTER TABLE `ad_expiry_pending_broadcasts` DISABLE KEYS */;
/*!40000 ALTER TABLE `ad_expiry_pending_broadcasts` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `alarm_settings`
--

DROP TABLE IF EXISTS `alarm_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `alarm_settings` (
  `id` int NOT NULL AUTO_INCREMENT,
  `target_type` enum('user','corp') COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '대상 타입',
  `target_id` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '대상 ID',
  `chat_alarm_enabled` tinyint(1) DEFAULT '1' COMMENT '채팅 알람 활성화',
  `push_alarm_enabled` tinyint(1) DEFAULT '1' COMMENT '푸쉬 알람 활성화',
  `notification_alarm_enabled` tinyint(1) DEFAULT '1' COMMENT '일반 알림 활성화',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unique_target` (`target_type`,`target_id`)
) ENGINE=InnoDB AUTO_INCREMENT=40 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='사용자/기업별 알람 설정';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `alarm_settings`
--

LOCK TABLES `alarm_settings` WRITE;
/*!40000 ALTER TABLE `alarm_settings` DISABLE KEYS */;
INSERT INTO `alarm_settings` VALUES (34,'corp','60',1,1,1,'2025-12-03 09:15:55','2025-12-03 09:15:55'),(35,'user','153',1,1,1,'2025-12-03 10:21:58','2025-12-03 10:21:58'),(36,'user','152',1,1,1,'2025-12-03 11:48:36','2025-12-03 11:48:36'),(37,'corp','59',1,1,1,'2025-12-03 12:24:55','2025-12-03 12:24:55'),(38,'user','1',1,1,1,'2025-12-03 13:33:44','2025-12-03 13:36:06'),(39,'corp','1',1,1,1,'2025-12-03 13:36:16','2025-12-03 13:36:16');
/*!40000 ALTER TABLE `alarm_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `broadcast_logs`
--

DROP TABLE IF EXISTS `broadcast_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `broadcast_logs` (
  `id` int NOT NULL AUTO_INCREMENT,
  `admin_id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '관리자 ID',
  `target_type` enum('all','user','corp') COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '발송 대상 타입',
  `title` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '공지 제목',
  `body` text COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '공지 내용',
  `total_tokens` int NOT NULL DEFAULT '0' COMMENT '총 전송 토큰 수',
  `success_count` int NOT NULL DEFAULT '0' COMMENT '성공한 전송 수',
  `fail_count` int NOT NULL DEFAULT '0' COMMENT '실패한 전송 수',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성 시간',
  PRIMARY KEY (`id`),
  KEY `idx_admin_id` (`admin_id`),
  KEY `idx_target_type` (`target_type`),
  KEY `idx_created_at` (`created_at`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='전체 공지 발송 로그';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `broadcast_logs`
--

LOCK TABLES `broadcast_logs` WRITE;
/*!40000 ALTER TABLE `broadcast_logs` DISABLE KEYS */;
/*!40000 ALTER TABLE `broadcast_logs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `chat_messages`
--

DROP TABLE IF EXISTS `chat_messages`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `chat_messages` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `room_id` bigint NOT NULL,
  `sender_type` enum('user','corp') NOT NULL,
  `message` text,
  `is_read` tinyint(1) DEFAULT '0',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `room_id` (`room_id`),
  CONSTRAINT `chat_messages_ibfk_1` FOREIGN KEY (`room_id`) REFERENCES `chat_rooms` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=302 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `chat_messages`
--

LOCK TABLES `chat_messages` WRITE;
/*!40000 ALTER TABLE `chat_messages` DISABLE KEYS */;
INSERT INTO `chat_messages` VALUES (296,30,'corp','dkdkdkf',1,'2025-12-03 10:13:41'),(297,30,'user','ㄷㅈㄱㄹㅈㄹ',1,'2025-12-03 11:48:40'),(298,31,'corp','ghfhgfhgf',1,'2025-12-03 12:24:31'),(299,31,'user','fjdkd',1,'2025-12-03 12:25:33'),(300,31,'user','dfvh',1,'2025-12-03 12:55:58'),(301,31,'user','ggv',1,'2025-12-03 12:55:59');
/*!40000 ALTER TABLE `chat_messages` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `chat_notice`
--

DROP TABLE IF EXISTS `chat_notice`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `chat_notice` (
  `id` int NOT NULL AUTO_INCREMENT,
  `chat_room_id` bigint NOT NULL,
  `type_code` varchar(50) NOT NULL,
  `target_type` enum('user','corp','all') NOT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `fk_chat_room` (`chat_room_id`),
  KEY `fk_notice_type` (`type_code`),
  CONSTRAINT `fk_chat_room` FOREIGN KEY (`chat_room_id`) REFERENCES `chat_rooms` (`id`),
  CONSTRAINT `fk_notice_type` FOREIGN KEY (`type_code`) REFERENCES `chat_notice_type` (`type_code`)
) ENGINE=InnoDB AUTO_INCREMENT=65 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `chat_notice`
--

LOCK TABLES `chat_notice` WRITE;
/*!40000 ALTER TABLE `chat_notice` DISABLE KEYS */;
/*!40000 ALTER TABLE `chat_notice` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `chat_notice_type`
--

DROP TABLE IF EXISTS `chat_notice_type`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `chat_notice_type` (
  `id` int NOT NULL AUTO_INCREMENT,
  `type_code` varchar(50) NOT NULL,
  `target` enum('user','corp','all') NOT NULL DEFAULT 'all',
  `default_message` text NOT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `background_color` varchar(7) DEFAULT NULL,
  `text_color` varchar(7) DEFAULT NULL,
  `priority` int DEFAULT '100',
  PRIMARY KEY (`id`),
  UNIQUE KEY `type_code` (`type_code`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `chat_notice_type`
--

LOCK TABLES `chat_notice_type` WRITE;
/*!40000 ALTER TABLE `chat_notice_type` DISABLE KEYS */;
INSERT INTO `chat_notice_type` VALUES (4,'exit','all','{user}님이 채팅방을 나갔습니다.','2025-12-03 14:11:36',NULL,NULL,100);
/*!40000 ALTER TABLE `chat_notice_type` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `chat_room_status`
--

DROP TABLE IF EXISTS `chat_room_status`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `chat_room_status` (
  `room_id` int NOT NULL,
  `user_type` enum('user','corp') NOT NULL,
  `user_id` int NOT NULL,
  `is_online` tinyint(1) DEFAULT '0',
  `last_read_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `has_exited` tinyint(1) DEFAULT '0',
  `exited_at` datetime DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`room_id`,`user_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `chat_room_status`
--

LOCK TABLES `chat_room_status` WRITE;
/*!40000 ALTER TABLE `chat_room_status` DISABLE KEYS */;
INSERT INTO `chat_room_status` VALUES (30,'user',152,0,'2025-12-03 20:48:47',1,'2025-12-03 12:54:42','2025-12-03 11:48:39'),(30,'corp',60,0,'2025-12-03 22:49:48',0,NULL,'2025-12-03 10:13:39'),(31,'user',152,0,'2025-12-03 21:55:56',0,NULL,'2025-12-03 12:25:32'),(31,'corp',59,0,'2025-12-03 22:26:53',0,NULL,'2025-12-03 12:24:29');
/*!40000 ALTER TABLE `chat_room_status` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `chat_rooms`
--

DROP TABLE IF EXISTS `chat_rooms`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `chat_rooms` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `corp_id` bigint NOT NULL,
  `user_id` bigint NOT NULL,
  `job_post_id` int DEFAULT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `first_exit_type` enum('user','corp') DEFAULT NULL COMMENT '처음 퇴장한 쪽',
  `first_exit_at` datetime DEFAULT NULL COMMENT '처음 퇴장한 시간',
  `room_expired_at` datetime DEFAULT NULL COMMENT '채팅방 만료 예정 시각',
  `is_expired` tinyint(1) DEFAULT '0' COMMENT '만료 여부 (0:유효, 1:만료)',
  `created_by_corp` tinyint(1) DEFAULT '0',
  `room_type` varchar(50) DEFAULT 'general',
  PRIMARY KEY (`id`),
  UNIQUE KEY `unique_room_with_type` (`corp_id`,`user_id`,`room_type`),
  KEY `idx_chat_rooms_job_post_id` (`job_post_id`)
) ENGINE=InnoDB AUTO_INCREMENT=32 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `chat_rooms`
--

LOCK TABLES `chat_rooms` WRITE;
/*!40000 ALTER TABLE `chat_rooms` DISABLE KEYS */;
INSERT INTO `chat_rooms` VALUES (30,60,152,NULL,'2025-12-03 10:12:08','2025-12-03 10:12:08',NULL,NULL,NULL,0,0,'general'),(31,59,152,NULL,'2025-12-03 12:21:02','2025-12-03 12:21:02',NULL,NULL,NULL,0,0,'general');
/*!40000 ALTER TABLE `chat_rooms` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `community_posts`
--

DROP TABLE IF EXISTS `community_posts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `community_posts` (
  `id` int NOT NULL AUTO_INCREMENT,
  `post_type` enum('user','corp') COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '게시글 타입: user(일반유저용), corp(기업용)',
  `title` varchar(200) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '게시글 제목',
  `snippet` text COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '게시글 내용',
  `display_order` int DEFAULT '0' COMMENT '표시 순서 (낮을수록 위에 표시)',
  `is_active` tinyint(1) DEFAULT '1' COMMENT '활성화 여부',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `community_posts`
--

LOCK TABLES `community_posts` WRITE;
/*!40000 ALTER TABLE `community_posts` DISABLE KEYS */;
INSERT INTO `community_posts` VALUES (1,'user','입사 1년차가 알려주는 회사 생활 꿀팁','🕔 출근 5분 전 무빙 -‘딱 5분’ 일찍 도착해서 명찰 정리 + 눈 맞춤 인사로 첫인상 풀차지.\n\n💬 메신저 매너 장착 - 이모티콘은 포인트만. 남발 금지. 끝맺음은 심플하게 → “감사합니다!”\n\n🧠 회의 생존 스킬 - 듣기만 하면 0존재감, 메모 3줄 + 질문 2개 준비해두면 “오~ 준비했네?” 자동 획득.\n\n🍱 점심 공략 루틴 - 1주차: 아무 말 없이 추천 메뉴 따라가기 / 2주차: 분위기 살짝 익으면 → “오늘은 이거 어떤가요?” 자연스럽게 메뉴 리딩\n\n🍻 회식 대응법 - 술 권유엔 → “아 오늘 운전해야 해서요 😊” 센스있게 컷!\n\n📄 보고서 스킬 트리 - 정석은 제목 → 결론 → 근거(번호) 순, 읽는 사람 입장에서 “요약 먼저!”룰 유지.\n\n📚 자기계발 루틴 - 매주 내 업무와 바로 연결되는 스킬 하나 골라 30분만 공부.',1,1,'2025-11-04 07:18:49','2025-11-26 02:19:05'),(4,'corp','구직자 면담 가이드','1️⃣ 분위기 세팅: 첫 3분은 “편안함 만들기” - 가벼운 아이스브레이크로 긴장 풀고 진짜 모습을 끌어내기.\n\n2️⃣ 질문 방식: 닫힌 질문보다 열린 질문 - “예/아니오” 질문 말고 “어떻게 해결했나요?”로 경험과 사고방식 확인.\n\n3️⃣ 역량 파악: 스토리 중심으로 듣기 - 단일 사건보다 과정·배운 점·재발 방지까지 따라가며 진짜 역량 체크.\n\n4️⃣ 태도 확인: 피드백 경험은 필수 질문 - “받았던 피드백 중 기억 남는 건?”으로 성향·성장 가능성 파악.\n\n5️⃣ 업무 매칭: 하는 일보다 ‘할 수 있는 일’을 본다 - 현재 스킬보다 성장 궤도와 태도에 더 높은 비중 두기.\n\n6️⃣ 꼬리 질문 루틴: 답변 후 1회 더 파고들기 - “그때 본인이 선택한 이유가 뭐였나요?”로 깊이·주도성 확인.\n\n7️⃣ 조직 적합도: 가치관·협업 스타일 체크 - “갈등 상황에서 어떤 역할을 하나요?”로 팀 내 포지션 파악.\n\n8️⃣ 기업 소개: 업무 현실 + 조직 분위기 솔직하게 설명 - MZ는 포장보다 ‘현실 정보’를 선호하므로 과장 금지.\n\n9️⃣ 마무리: 마지막 2분은 후보자의 질문 시간 - 후보자가 궁금해하는 포인트로 가치관·진짜 관심사 파악 가능.\n\n🔟 평가 기준: ‘좋다/싫다’ 대신 ‘기준표’로 판단 - 감정 기반 평가는 금지. 역량·태도·적합도로 점수화.',2,1,'2025-11-04 07:18:49','2025-11-26 02:52:02');
/*!40000 ALTER TABLE `community_posts` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `company`
--

DROP TABLE IF EXISTS `company`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `company` (
  `id` int NOT NULL AUTO_INCREMENT,
  `username` varchar(100) NOT NULL,
  `password` varchar(255) NOT NULL,
  `service_terms` tinyint(1) NOT NULL DEFAULT '0',
  `information_terms` tinyint(1) NOT NULL DEFAULT '0',
  `gps_terms` tinyint(1) NOT NULL DEFAULT '0',
  `marketing_terms` tinyint(1) NOT NULL DEFAULT '0',
  `terms_agree_time` datetime DEFAULT NULL,
  `business_name` varchar(255) DEFAULT NULL,
  `business_type` varchar(100) DEFAULT NULL COMMENT '업종',
  `business_number` varchar(20) DEFAULT NULL,
  `companyphonenumber` varchar(20) NOT NULL,
  `address` varchar(255) DEFAULT NULL,
  `detailed_address` varchar(255) DEFAULT NULL,
  `proof_file` varchar(255) DEFAULT NULL,
  `proof_ok` tinyint DEFAULT '0',
  `status` enum('pending','approved','rejected') DEFAULT 'pending',
  `representative_name` varchar(100) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `google_uid` varchar(255) DEFAULT NULL,
  `google_email` varchar(100) DEFAULT NULL,
  `corp_email` varchar(100) DEFAULT NULL,
  `affiliation_code` varchar(50) DEFAULT NULL,
  `profile_hidden` tinyint(1) NOT NULL DEFAULT '0',
  `profile_view_count` int unsigned NOT NULL DEFAULT '0' COMMENT '내 프로필 조회 누적 카운트',
  `contact_name` varchar(100) DEFAULT NULL COMMENT '담당자 이름',
  `contact_phone` varchar(20) DEFAULT NULL COMMENT '담당자 연락처',
  `contact_birthdate` date DEFAULT NULL COMMENT '담당자 생년월일',
  PRIMARY KEY (`id`),
  UNIQUE KEY `affiliation_code` (`affiliation_code`),
  KEY `idx_company_profile_hidden` (`profile_hidden`),
  KEY `idx_business_type` (`business_type`),
  KEY `idx_proof_ok` (`proof_ok`)
) ENGINE=InnoDB AUTO_INCREMENT=61 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `company`
--

LOCK TABLES `company` WRITE;
/*!40000 ALTER TABLE `company` DISABLE KEYS */;
INSERT INTO `company` VALUES (59,'recruitingitlab','$2b$10$tUTlM7Z2fJlJhvKYMjmSFOcuS/5fKJKoba0oCbTTK2juqNuWD/bfm',1,1,1,0,'2025-12-03 16:10:27','잇랩',NULL,'8038803291','','서울 송파구 올림픽로4길 42','2-101','',3,'pending','이승주','2025-12-03 07:13:02',NULL,NULL,NULL,NULL,0,18,'이장호','01032128229','1989-08-20'),(60,'as','$2b$10$i7.pdYF0Bgau1XLv7wB/x.G6ZZ6WuobW04G.plpXSNupsqvzFP4z6',1,1,1,0,'2025-12-03 17:37:33','TYU',NULL,'8038803292','','서울 송파구 올림픽로4길 42','2-101','',3,'pending','찰리박','2025-12-03 08:39:39',NULL,NULL,NULL,NULL,0,10,'찰리박','01086938229','2000-01-01');
/*!40000 ALTER TABLE `company` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `corp_active_ads`
--

DROP TABLE IF EXISTS `corp_active_ads`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `corp_active_ads` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL,
  `ad_type` enum('A','B','C','D','E','F','SEARCH_A','SEARCH_B','SEARCH_C') NOT NULL COMMENT '광고 타입',
  `activated_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_corp_ad` (`corp_id`,`ad_type`),
  UNIQUE KEY `uniq_active_ad` (`ad_type`),
  CONSTRAINT `fk_active_ads_corp` FOREIGN KEY (`corp_id`) REFERENCES `corp_information` (`corp_id`)
) ENGINE=InnoDB AUTO_INCREMENT=24 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_active_ads`
--

LOCK TABLES `corp_active_ads` WRITE;
/*!40000 ALTER TABLE `corp_active_ads` DISABLE KEYS */;
INSERT INTO `corp_active_ads` VALUES (21,60,'SEARCH_C','2025-12-03 09:03:43.511','2025-12-10 09:03:43','2025-12-03 09:03:43'),(22,59,'A','2025-12-04 10:06:24.291','2025-12-11 01:06:24','2025-12-04 01:06:24'),(23,60,'B','2025-12-04 10:06:24.393','2025-12-11 01:06:24','2025-12-04 01:06:24');
/*!40000 ALTER TABLE `corp_active_ads` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `corp_active_features`
--

DROP TABLE IF EXISTS `corp_active_features`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `corp_active_features` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL,
  `feature_type` enum('SEARCH_UNLOCK','CHAT_UNLOCK') NOT NULL,
  `activated_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `expires_at` datetime(3) NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_corp_feature` (`corp_id`,`feature_type`),
  KEY `idx_corp_expires` (`corp_id`,`expires_at`),
  CONSTRAINT `fk_caf_corp` FOREIGN KEY (`corp_id`) REFERENCES `corp_information` (`corp_id`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_active_features`
--

LOCK TABLES `corp_active_features` WRITE;
/*!40000 ALTER TABLE `corp_active_features` DISABLE KEYS */;
/*!40000 ALTER TABLE `corp_active_features` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `corp_ad_expiry_pending_broadcasts`
--

DROP TABLE IF EXISTS `corp_ad_expiry_pending_broadcasts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `corp_ad_expiry_pending_broadcasts` (
  `id` int NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL COMMENT '광고를 소유했던 기업 ID',
  `ad_type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '만료된 광고 타입',
  `expired_at` datetime NOT NULL COMMENT '광고가 만료된 시간',
  `broadcast_scheduled_at` datetime NOT NULL COMMENT '브로드캐스트 예정 시간',
  `broadcast_sent` tinyint(1) DEFAULT '0' COMMENT '브로드캐스트 전송 여부',
  `skipped` tinyint(1) DEFAULT '0' COMMENT '재구매로 스킵됨',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_corp_ad_type` (`corp_id`,`ad_type`,`expired_at`),
  KEY `idx_broadcast_schedule` (`broadcast_scheduled_at`,`broadcast_sent`),
  KEY `idx_cleanup` (`expired_at`)
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_ad_expiry_pending_broadcasts`
--

LOCK TABLES `corp_ad_expiry_pending_broadcasts` WRITE;
/*!40000 ALTER TABLE `corp_ad_expiry_pending_broadcasts` DISABLE KEYS */;
/*!40000 ALTER TABLE `corp_ad_expiry_pending_broadcasts` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `corp_coin_use_logs`
--

DROP TABLE IF EXISTS `corp_coin_use_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `corp_coin_use_logs` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL,
  `product_id` varchar(100) NOT NULL,
  `used_quantity` int NOT NULL,
  `used_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `usage_type` varchar(100) NOT NULL,
  `remaining_balance` int DEFAULT '0',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  KEY `corp_id` (`corp_id`),
  CONSTRAINT `corp_coin_use_logs_ibfk_1` FOREIGN KEY (`corp_id`) REFERENCES `corp_information` (`corp_id`)
) ENGINE=InnoDB AUTO_INCREMENT=116 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_coin_use_logs`
--

LOCK TABLES `corp_coin_use_logs` WRITE;
/*!40000 ALTER TABLE `corp_coin_use_logs` DISABLE KEYS */;
INSERT INTO `corp_coin_use_logs` VALUES (113,60,'corp_ad_B',4000,'2025-12-03 09:03:41','B광고',10000,'2025-12-03 09:03:41'),(114,60,'corp_ad_search_c',1000,'2025-12-03 09:03:43','서치C광고',9000,'2025-12-03 09:03:43'),(115,60,'card_shuffle',100,'2025-12-03 10:14:45','card_shuffle',8900,'2025-12-03 10:14:45');
/*!40000 ALTER TABLE `corp_coin_use_logs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `corp_consumable_purchases`
--

DROP TABLE IF EXISTS `corp_consumable_purchases`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `corp_consumable_purchases` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL,
  `product_id` varchar(100) NOT NULL,
  `order_id` varchar(128) NOT NULL,
  `quantity` int NOT NULL DEFAULT '1',
  `remaining` int NOT NULL DEFAULT '1',
  `purchased_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `receipt` text,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `order_id` (`order_id`),
  UNIQUE KEY `uk_order` (`order_id`),
  KEY `corp_id` (`corp_id`),
  CONSTRAINT `corp_consumable_purchases_ibfk_1` FOREIGN KEY (`corp_id`) REFERENCES `corp_information` (`corp_id`)
) ENGINE=InnoDB AUTO_INCREMENT=44 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_consumable_purchases`
--

LOCK TABLES `corp_consumable_purchases` WRITE;
/*!40000 ALTER TABLE `corp_consumable_purchases` DISABLE KEYS */;
INSERT INTO `corp_consumable_purchases` VALUES (38,60,'seed_19900','2000001071846510',3500,0,'2025-12-03 09:03:03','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','2025-12-03 09:03:03'),(39,60,'seed_19900','2000001071846543',3500,1900,'2025-12-03 09:03:12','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','2025-12-03 09:03:12'),(40,60,'seed_19900','2000001071846983',3500,3500,'2025-12-03 09:03:22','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','2025-12-03 09:03:22'),(41,60,'seed_19900','2000001071848332',3500,3500,'2025-12-03 09:03:31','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','2025-12-03 09:03:31'),(42,59,'coin_2000','TEST_RACE_1',20000,20000,'2025-12-04 01:06:24','test','2025-12-04 01:06:24'),(43,60,'coin_2000','TEST_RACE_2',20000,20000,'2025-12-04 01:06:24','test','2025-12-04 01:06:24');
/*!40000 ALTER TABLE `corp_consumable_purchases` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `corp_information`
--

DROP TABLE IF EXISTS `corp_information`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `corp_information` (
  `id` int NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL,
  `employee` varchar(100) DEFAULT NULL,
  `sales` varchar(100) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `category` varchar(100) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `corp_id_unique` (`corp_id`),
  KEY `user_id` (`corp_id`),
  CONSTRAINT `corp_information_fk` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=176 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_information`
--

LOCK TABLES `corp_information` WRITE;
/*!40000 ALTER TABLE `corp_information` DISABLE KEYS */;
INSERT INTO `corp_information` VALUES (165,59,'10명 미만','10억 미만','2025-12-03 07:39:43','정보통신업'),(170,60,'100명 이상','50억 이상','2025-12-03 08:42:39','전문·과학 및 기술 서비스업,예술·스포츠 및 여가관련 서비스업,협회 및 단체, 수리 및 기타 개인 서비스업');
/*!40000 ALTER TABLE `corp_information` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `corp_intro`
--

DROP TABLE IF EXISTS `corp_intro`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `corp_intro` (
  `id` int NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL,
  `corp_introduce` varchar(1500) DEFAULT NULL,
  `corp_different` varchar(1500) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `corp_id_unique` (`corp_id`),
  KEY `user_id` (`corp_id`),
  CONSTRAINT `corp_intro_fk` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=128 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_intro`
--

LOCK TABLES `corp_intro` WRITE;
/*!40000 ALTER TABLE `corp_intro` DISABLE KEYS */;
INSERT INTO `corp_intro` VALUES (124,59,'안녕하세요. itLAB입니다. 우리 회사는 소프트웨어 개발 및 유통을 전문으로 하는 회사 입니다. 사회에 필요한 소프트웨어를 개발 공급 하여 아름다운 사회를 만드는 것이 목표입니다.','우리 회사는 개발비를 전액 지원하며 개개인이 PD가 되어 프로젝트를 이끌어 나갈 수 있고 해당 프로젝트의 수익을 돌려주는 방식으로 진행을 합니다.','2025-12-03 07:41:28'),(126,60,'TYU는 전문·과학 및 기술 서비스업을 기반으로 혁신적인 솔루션을 제공하는 기업으로, 기술 연구와 데이터 분석부터 디지털 서비스 개발까지 폭넓은 기술 역량을 보유하고 있습니다. 특히 사용자 중심의 설계와 정밀한 기술 구현을 바탕으로 다양한 산업의 문제를 해결하는 데 집중하고 있습니다.\n\n또한 TYU는 예술·스포츠 및 여가 분야의 서비스업에서도 강점을 가지고 있어, 문화 콘텐츠 제작, 스포츠 이벤트 기획, 디지털 아트 솔루션 등의 서비스를 통해 고객 경험을 한층 풍부하게 확장합니다. 기술과 예술을 결합한 융합형 프로젝트를 통해 새로운 가치 창출을 실현하고 있습니다.\n\nTYU는 사회적 가치를 중요하게 생각하며, 다양한 협회 및 단체와 협력하여 지역 사회 발전과 산업 생태계 강화에 기여하고 있습니다. 네트워크 기반의 공동 프로젝트, 전문 교육, 커뮤니티 프로그램 등을 운영하며 지속 가능한 성장을 추구합니다.','TYU의 강점은 다분야를 융합한 폭넓은 전문성입니다. 기술·과학 기반의 정밀한 문제 해결 능력과 예술·스포츠·여가 서비스에서 쌓은 창의적 기획 역량을 동시에 보유하고 있습니다. 또한 협회·단체와의 협업 경험을 통해 커뮤니티 구축과 네트워크 확장에 강하며, 개인 서비스·수리 분야에서는 신속하고 신뢰도 높은 대응으로 고객 만족도를 높이고 있습니다. 다양한 산업을 아우르는 통합형 서비스가 TYU의 가장 큰 경쟁력입니다.','2025-12-03 08:45:01');
/*!40000 ALTER TABLE `corp_intro` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `corp_keywords`
--

DROP TABLE IF EXISTS `corp_keywords`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `corp_keywords` (
  `id` int NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL,
  `job_experience` text,
  `mbti` text,
  `appeal_status` text,
  `self_intro` text,
  `self_intro2` text,
  `self_intro3` text,
  `height` text,
  `body` text,
  `face` text,
  `smoke` text,
  `drunk` text,
  `religion` text,
  `specialty` text,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `corp_id_unique` (`corp_id`),
  KEY `user_id` (`corp_id`),
  CONSTRAINT `corp_keywords_corp_fk` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=112 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_keywords`
--

LOCK TABLES `corp_keywords` WRITE;
/*!40000 ALTER TABLE `corp_keywords` DISABLE KEYS */;
INSERT INTO `corp_keywords` VALUES (108,59,'인턴 경험,프로젝트 경험,아르바이트 경험,정규직·계약직 경험,대외활동,교육·자격증','ESTJ,ENFP','자상한,창의적인,신뢰적인','안정적인 성장을 추구,장기적·지속 가능한 성장 목표,고객 경험 중심 성장','서로 존중하며 수평적인 분위기,빠르게 실행하고 개선하는 스타일,책임감 강하고 자율적인 문화','성실하고 책임감 있는 사람,소통이 원활하고 협업을 좋아하는 사람,꼼꼼하고 디테일에 강한 사람',NULL,NULL,NULL,'흡연중','즐기는 편','무교','커뮤니케이션,문제 해결 능력,창의적인 아이디어','2025-12-03 07:40:35'),(110,60,'정규직·계약직 경험','ESTJ,ENTJ,ENFP','상냥한,자상한,센스있는','신기술·신사업 적극 도입,글로벌 시장 진출 중,브랜드 가치 강화 중','꼼꼼하고 체계적인 방식 선호,빠르게 실행하고 개선하는 스타일,편안하고 따뜻한 가족 같은 분위기','변화에 빠르게 적응하는 유연한 사람,고객 중심 사고를 가진 사람,긍정적이고 문제 해결을 즐기는 사람',NULL,NULL,NULL,'금연중','가끔 마셔요','무교','팀워크/협업,시간 관리,문서 작성','2025-12-03 08:43:55');
/*!40000 ALTER TABLE `corp_keywords` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `corp_target`
--

DROP TABLE IF EXISTS `corp_target`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `corp_target` (
  `id` int NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL,
  `gender` varchar(500) DEFAULT NULL,
  `career` varchar(500) DEFAULT NULL,
  `nationality` varchar(500) DEFAULT NULL,
  `work_types` varchar(500) DEFAULT NULL,
  `locations` varchar(500) DEFAULT NULL,
  `jobs` varchar(500) DEFAULT NULL,
  `period` varchar(255) DEFAULT NULL,
  `age` varchar(255) DEFAULT NULL,
  `date` varchar(255) DEFAULT NULL,
  `pay` varchar(255) DEFAULT NULL,
  `work_positions` varchar(255) DEFAULT NULL,
  `work_location` varchar(255) DEFAULT NULL,
  `work_days` varchar(255) DEFAULT NULL,
  `work_times` varchar(255) DEFAULT NULL,
  `work_holidays` varchar(255) DEFAULT NULL,
  `work_benefits` varchar(255) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `corp_id_unique` (`corp_id`),
  KEY `user_id` (`corp_id`),
  CONSTRAINT `corp_target_fk` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=414 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_target`
--

LOCK TABLES `corp_target` WRITE;
/*!40000 ALTER TABLE `corp_target` DISABLE KEYS */;
INSERT INTO `corp_target` VALUES (384,59,'상관없어요','상관 없음','한국인','정규직,계약직,인턴','경기도 성남시 (분당/판교)','앱개발,프론트엔드/백엔드,IT기획/PM','1년 이상','20대,30대,40대','2025-12-31','협의','신입,사원,주임','본사','주 5일 (월~금)','10:00~19:00','주 5일 근무(토·일 휴무)','인센티브제,성과급,연봉 인상제,우수사원 포상,직무능력급,스톡옵션,자율복장,4대 보험','2025-12-03 07:40:04'),(399,60,'상관없어요','2년차','한국인,중국인','정규직,계약직','서울특별시 강남구','고객서비스/상담','1년 이상','20대,30대,40대','2025-12-24','협의','파트장','본사','주 5일 (월~금),교대근무 (2교대/3교대)','09:00~18:00','주 5일 근무(토·일 휴무)','명절 상여금,연봉 인상제,인센티브제,휴게공간/카페테리아,스톡옵션,사내식당/구내식당,휴게실/수면실,4대 보험,리프레시 휴가,출산/육아 휴가,가족돌봄 휴가,장기근속 휴가,식대·간식,건강검진,도서비 지원,자격증 취득 지원,외국어 교육,멘토링 제도,사내 세미나,리더십 교육,명절 선물,사내 동호회,복지 포인트,복지포인트로 문화/여가 사용','2025-12-03 08:43:42');
/*!40000 ALTER TABLE `corp_target` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `daily_active_users`
--

DROP TABLE IF EXISTS `daily_active_users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `daily_active_users` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `corp_id` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `user_type` enum('user','corp') COLLATE utf8mb4_unicode_ci NOT NULL,
  `access_date` date NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unique_daily_access` (`user_type`,`user_id`,`corp_id`,`access_date`),
  KEY `idx_access_date` (`access_date`),
  KEY `idx_user_type` (`user_type`)
) ENGINE=InnoDB AUTO_INCREMENT=1830 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `daily_active_users`
--

LOCK TABLES `daily_active_users` WRITE;
/*!40000 ALTER TABLE `daily_active_users` DISABLE KEYS */;
INSERT INTO `daily_active_users` VALUES (1704,'59',NULL,'user','2025-12-03','2025-12-03 06:50:36'),(1705,'152',NULL,'user','2025-12-03','2025-12-03 07:02:39'),(1706,'62',NULL,'user','2025-12-03','2025-12-03 07:17:47'),(1707,'152',NULL,'user','2025-12-03','2025-12-03 07:31:18'),(1708,'152',NULL,'user','2025-12-03','2025-12-03 07:33:20'),(1709,'152',NULL,'user','2025-12-03','2025-12-03 07:34:08'),(1710,'62',NULL,'user','2025-12-03','2025-12-03 07:35:13'),(1711,'62',NULL,'user','2025-12-03','2025-12-03 07:37:11'),(1712,'152',NULL,'user','2025-12-03','2025-12-03 07:37:46'),(1713,'62',NULL,'user','2025-12-03','2025-12-03 07:39:18'),(1714,'62',NULL,'user','2025-12-03','2025-12-03 07:40:13'),(1715,'62',NULL,'user','2025-12-03','2025-12-03 07:45:27'),(1716,'62',NULL,'user','2025-12-03','2025-12-03 07:48:38'),(1717,'62',NULL,'user','2025-12-03','2025-12-03 07:52:16'),(1718,'62',NULL,'user','2025-12-03','2025-12-03 07:53:29'),(1719,'152',NULL,'user','2025-12-03','2025-12-03 07:54:16'),(1720,'62',NULL,'user','2025-12-03','2025-12-03 07:54:32'),(1721,'62',NULL,'user','2025-12-03','2025-12-03 07:57:32'),(1722,NULL,'43','corp','2025-12-03','2025-12-03 07:57:33'),(1723,'152',NULL,'user','2025-12-03','2025-12-03 07:57:33'),(1724,'152',NULL,'user','2025-12-03','2025-12-03 07:57:43'),(1725,NULL,'43','corp','2025-12-03','2025-12-03 08:02:46'),(1726,'152',NULL,'user','2025-12-03','2025-12-03 08:02:50'),(1727,NULL,'43','corp','2025-12-03','2025-12-03 08:05:12'),(1728,'152',NULL,'user','2025-12-03','2025-12-03 08:05:13'),(1729,NULL,'43','corp','2025-12-03','2025-12-03 08:05:43'),(1730,'152',NULL,'user','2025-12-03','2025-12-03 08:05:45'),(1731,'152',NULL,'user','2025-12-03','2025-12-03 08:05:52'),(1732,NULL,'43','corp','2025-12-03','2025-12-03 08:08:38'),(1733,NULL,'59','corp','2025-12-03','2025-12-03 08:11:13'),(1734,NULL,'43','corp','2025-12-03','2025-12-03 08:15:29'),(1735,NULL,'59','corp','2025-12-03','2025-12-03 08:15:32'),(1736,NULL,'59','corp','2025-12-03','2025-12-03 08:19:06'),(1737,NULL,'60','corp','2025-12-03','2025-12-03 08:40:21'),(1738,NULL,'60','corp','2025-12-03','2025-12-03 08:47:34'),(1739,NULL,'29','corp','2025-12-03','2025-12-03 08:58:52'),(1740,NULL,'58','corp','2025-12-03','2025-12-03 08:59:32'),(1741,NULL,'43','corp','2025-12-03','2025-12-03 09:10:16'),(1742,NULL,'60','corp','2025-12-03','2025-12-03 09:10:18'),(1743,'153',NULL,'user','2025-12-03','2025-12-03 09:10:36'),(1744,NULL,'43','corp','2025-12-03','2025-12-03 09:10:37'),(1745,NULL,'43','corp','2025-12-03','2025-12-03 09:15:08'),(1746,'153',NULL,'user','2025-12-03','2025-12-03 09:15:08'),(1747,NULL,'60','corp','2025-12-03','2025-12-03 09:29:01'),(1748,NULL,'60','corp','2025-12-03','2025-12-03 09:30:37'),(1749,'153',NULL,'user','2025-12-03','2025-12-03 09:31:47'),(1750,NULL,'60','corp','2025-12-03','2025-12-03 10:14:21'),(1751,'153',NULL,'user','2025-12-03','2025-12-03 10:18:45'),(1752,NULL,'43','corp','2025-12-03','2025-12-03 10:28:52'),(1753,NULL,'60','corp','2025-12-03','2025-12-03 11:30:51'),(1754,'152',NULL,'user','2025-12-03','2025-12-03 11:48:58'),(1755,'152',NULL,'user','2025-12-03','2025-12-03 11:50:32'),(1756,NULL,'60','corp','2025-12-03','2025-12-03 11:51:14'),(1757,NULL,'58','corp','2025-12-03','2025-12-03 11:51:18'),(1758,'153',NULL,'user','2025-12-03','2025-12-03 12:11:15'),(1759,'152',NULL,'user','2025-12-03','2025-12-03 12:18:20'),(1760,NULL,'60','corp','2025-12-03','2025-12-03 12:19:03'),(1761,NULL,'59','corp','2025-12-03','2025-12-03 12:23:48'),(1762,NULL,'60','corp','2025-12-03','2025-12-03 12:24:52'),(1763,NULL,'59','corp','2025-12-03','2025-12-03 12:31:32'),(1764,NULL,'59','corp','2025-12-03','2025-12-03 12:36:44'),(1765,NULL,'59','corp','2025-12-03','2025-12-03 12:38:21'),(1766,NULL,'59','corp','2025-12-03','2025-12-03 12:43:43'),(1767,NULL,'59','corp','2025-12-03','2025-12-03 12:50:32'),(1768,NULL,'59','corp','2025-12-03','2025-12-03 12:53:15'),(1769,'152',NULL,'user','2025-12-03','2025-12-03 12:53:19'),(1770,'152',NULL,'user','2025-12-03','2025-12-03 12:54:04'),(1771,'152',NULL,'user','2025-12-03','2025-12-03 12:57:09'),(1772,NULL,'60','corp','2025-12-03','2025-12-03 12:57:10'),(1773,NULL,'59','corp','2025-12-03','2025-12-03 12:57:12'),(1774,'152',NULL,'user','2025-12-03','2025-12-03 12:57:18'),(1775,NULL,'59','corp','2025-12-03','2025-12-03 12:57:25'),(1776,NULL,'59','corp','2025-12-03','2025-12-03 13:05:56'),(1777,'152',NULL,'user','2025-12-03','2025-12-03 13:05:57'),(1778,NULL,'59','corp','2025-12-03','2025-12-03 13:06:22'),(1779,NULL,'59','corp','2025-12-03','2025-12-03 13:07:25'),(1780,'152',NULL,'user','2025-12-03','2025-12-03 13:07:26'),(1781,'152',NULL,'user','2025-12-03','2025-12-03 13:09:37'),(1782,NULL,'59','corp','2025-12-03','2025-12-03 13:09:39'),(1783,NULL,'59','corp','2025-12-03','2025-12-03 13:13:04'),(1784,NULL,'59','corp','2025-12-03','2025-12-03 13:14:48'),(1785,NULL,'59','corp','2025-12-03','2025-12-03 13:22:04'),(1786,NULL,'59','corp','2025-12-03','2025-12-03 13:25:11'),(1787,NULL,'59','corp','2025-12-03','2025-12-03 13:26:13'),(1788,'152',NULL,'user','2025-12-03','2025-12-03 13:26:16'),(1789,'152',NULL,'user','2025-12-03','2025-12-03 13:28:35'),(1790,NULL,'59','corp','2025-12-03','2025-12-03 13:40:01'),(1791,'152',NULL,'user','2025-12-03','2025-12-03 13:40:01'),(1792,'152',NULL,'user','2025-12-03','2025-12-03 13:40:39'),(1793,NULL,'59','corp','2025-12-03','2025-12-03 13:41:40'),(1794,NULL,'59','corp','2025-12-03','2025-12-03 13:41:55'),(1795,NULL,'59','corp','2025-12-03','2025-12-03 13:42:40'),(1796,'152',NULL,'user','2025-12-03','2025-12-03 14:09:34'),(1797,NULL,'60','corp','2025-12-03','2025-12-03 14:09:35'),(1798,NULL,'60','corp','2025-12-03','2025-12-03 14:19:34'),(1799,'154',NULL,'user','2025-12-03','2025-12-03 14:37:27'),(1800,'154',NULL,'user','2025-12-03','2025-12-03 14:40:22'),(1801,'154',NULL,'user','2025-12-03','2025-12-03 14:41:53'),(1802,'154',NULL,'user','2025-12-03','2025-12-03 14:42:16'),(1803,'153',NULL,'user','2025-12-04','2025-12-04 00:19:38'),(1804,'153',NULL,'user','2025-12-04','2025-12-04 00:37:54'),(1805,NULL,'60','corp','2025-12-04','2025-12-04 00:37:58'),(1806,NULL,'60','corp','2025-12-04','2025-12-04 00:42:54'),(1807,NULL,'60','corp','2025-12-04','2025-12-04 00:46:00'),(1808,NULL,'60','corp','2025-12-04','2025-12-04 00:49:09'),(1809,'153',NULL,'user','2025-12-04','2025-12-04 00:49:12'),(1810,'153',NULL,'user','2025-12-04','2025-12-04 00:49:12'),(1811,NULL,'60','corp','2025-12-04','2025-12-04 00:52:14'),(1812,'153',NULL,'user','2025-12-04','2025-12-04 00:52:14'),(1813,'153',NULL,'user','2025-12-04','2025-12-04 00:52:14'),(1814,NULL,'60','corp','2025-12-04','2025-12-04 01:01:47'),(1815,'153',NULL,'user','2025-12-04','2025-12-04 01:02:49'),(1816,'153',NULL,'user','2025-12-04','2025-12-04 01:03:49'),(1817,'153',NULL,'user','2025-12-04','2025-12-04 01:16:10'),(1818,'152',NULL,'user','2025-12-04','2025-12-04 01:16:11'),(1819,'153',NULL,'user','2025-12-04','2025-12-04 01:18:55'),(1820,'153',NULL,'user','2025-12-04','2025-12-04 01:27:43'),(1821,NULL,'60','corp','2025-12-04','2025-12-04 01:27:49'),(1822,'152',NULL,'user','2025-12-04','2025-12-04 01:28:42'),(1823,'152',NULL,'user','2025-12-04','2025-12-04 01:47:59'),(1824,'152',NULL,'user','2025-12-04','2025-12-04 01:49:17'),(1825,NULL,'60','corp','2025-12-04','2025-12-04 01:49:21'),(1826,'153',NULL,'user','2025-12-04','2025-12-04 01:49:27'),(1827,'152',NULL,'user','2025-12-04','2025-12-04 01:50:22'),(1828,NULL,'60','corp','2025-12-04','2025-12-04 01:50:22'),(1829,'153',NULL,'user','2025-12-04','2025-12-04 01:50:25');
/*!40000 ALTER TABLE `daily_active_users` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `delete_complete`
--

DROP TABLE IF EXISTS `delete_complete`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `delete_complete` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `requested_at` datetime DEFAULT NULL,
  `due_at` datetime DEFAULT NULL,
  `deleted_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `stats_json` json DEFAULT NULL,
  `note` varchar(255) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_deleted` (`user_id`,`deleted_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `delete_complete`
--

LOCK TABLES `delete_complete` WRITE;
/*!40000 ALTER TABLE `delete_complete` DISABLE KEYS */;
/*!40000 ALTER TABLE `delete_complete` ENABLE KEYS */;
UNLOCK TABLES;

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
) ENGINE=InnoDB AUTO_INCREMENT=14 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='매칭 조건 - 중복 입력 불가능';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `etjob_match_condition`
--

LOCK TABLES `etjob_match_condition` WRITE;
/*!40000 ALTER TABLE `etjob_match_condition` DISABLE KEYS */;
/*!40000 ALTER TABLE `etjob_match_condition` ENABLE KEYS */;
UNLOCK TABLES;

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
) ENGINE=InnoDB AUTO_INCREMENT=19 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='매칭 히스토리 - etjob_match_info 변경 시 자동 기록';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `etjob_match_history`
--

LOCK TABLES `etjob_match_history` WRITE;
/*!40000 ALTER TABLE `etjob_match_history` DISABLE KEYS */;
/*!40000 ALTER TABLE `etjob_match_history` ENABLE KEYS */;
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
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='매칭 정보 - cancel 상태여야만 중복 입력 가능';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `etjob_match_info`
--

LOCK TABLES `etjob_match_info` WRITE;
/*!40000 ALTER TABLE `etjob_match_info` DISABLE KEYS */;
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
-- Table structure for table `favorites`
--

DROP TABLE IF EXISTS `favorites`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `favorites` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` varchar(255) NOT NULL,
  `corp_id` varchar(255) NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unique_favorite` (`corp_id`,`user_id`)
) ENGINE=InnoDB AUTO_INCREMENT=137 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `favorites`
--

LOCK TABLES `favorites` WRITE;
/*!40000 ALTER TABLE `favorites` DISABLE KEYS */;
INSERT INTO `favorites` VALUES (133,'152','59','2025-12-03 11:51:55'),(136,'153','59','2025-12-04 00:38:22');
/*!40000 ALTER TABLE `favorites` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `favorites_corp`
--

DROP TABLE IF EXISTS `favorites_corp`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `favorites_corp` (
  `id` int NOT NULL AUTO_INCREMENT,
  `corp_id` varchar(255) NOT NULL,
  `user_id` varchar(255) NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unique_favorite` (`corp_id`,`user_id`)
) ENGINE=InnoDB AUTO_INCREMENT=124 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `favorites_corp`
--

LOCK TABLES `favorites_corp` WRITE;
/*!40000 ALTER TABLE `favorites_corp` DISABLE KEYS */;
INSERT INTO `favorites_corp` VALUES (121,'60','152','2025-12-03 10:11:41'),(122,'59','152','2025-12-03 12:21:02');
/*!40000 ALTER TABLE `favorites_corp` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `fcm_tokens`
--

DROP TABLE IF EXISTS `fcm_tokens`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `fcm_tokens` (
  `id` int NOT NULL AUTO_INCREMENT,
  `target_type` enum('user','corp') NOT NULL,
  `target_id` varchar(50) NOT NULL,
  `token` text NOT NULL,
  `device_id` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT '1',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unique_device` (`target_type`,`target_id`,`device_id`),
  KEY `idx_target` (`target_type`,`target_id`)
) ENGINE=InnoDB AUTO_INCREMENT=43 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `fcm_tokens`
--

LOCK TABLES `fcm_tokens` WRITE;
/*!40000 ALTER TABLE `fcm_tokens` DISABLE KEYS */;
INSERT INTO `fcm_tokens` VALUES (36,'user','59','dVVXVUkIdkCnrPJIOfxz2L:APA91bFSQYCmw0QHJqg-KGj_kdgazH6Pcvocsdt1QzXpR78zbHu0YMrKVa0W1bmicppREDnmM6fwAapyVnlXSKZVBppYUbs-NQ_WhCBQCcDeTFBddFTFY_U','flutter_app_59',1,'2025-12-03 06:50:32','2025-12-03 06:50:32'),(37,'user','152','e9Tcjo7kRm6hHxDzlAbUXf:APA91bFmUoXujKrpSgBkLpXSOzB6sAttx5meoAv77V1af1PMNhyV9ZxVVlWp7Xn1So1War5FmFBhYAHelVErXgIovlgeJcdi2NANHCQOKaJCtESAmvuUWi0','flutter_app_152',1,'2025-12-03 07:02:35','2025-12-04 01:50:19'),(38,'user','62','dQOAhKt8QNGXFkNevFoyKA:APA91bFzrX5OkIsQAM5LRtwV9LtYTQDrTEJgOzkYZ6GsMcuEytb94vq1PR_n3w7DGLftfBjbsQ93HkyyjI8y6F6Q4ZhhwHFYi0M39B1cJHJcmMApfJ_PXt8','flutter_app_62',1,'2025-12-03 07:17:42','2025-12-03 07:54:29'),(39,'corp','59','ePaZtI91aUoBuQsOx3G_2w:APA91bHp7V4Kmm2QyDtGprk4juWoZW4VpYPaM7HiQeRBLJS-8a71hy3v4-WHRBR3n-692vfHlp70zhvUg_QIPH4Mo67p3pCwdRUbwejaGi60fHIQXdpwEqc','flutter_app_59',0,'2025-12-03 07:31:48','2025-12-04 00:09:28'),(40,'corp','60','ftiGO55vC0a-kiBE_f8S6m:APA91bHhN-EVkqAxeftSOZMh7LSBSTraQMNmJiFXQNs6PeTJAZxDlSQeBoluzmzAu3weYyqOY2Z9m8dWzs8DDMnsEdjAeiwBQI-1f4S__kuZieQddSSpoRk','flutter_app_60',1,'2025-12-03 08:40:17','2025-12-04 01:50:18'),(41,'user','153','dC6uSgbhR0_An3vkUy0KK3:APA91bE4AXvH72QVY-VfpZ8AiDpFsmeDS3pUXQ6suNZDs1o_7nxp1-dC5PLIscKOpdAYxCN05tdnzH980R2bvU4L01wli7hC0EJb3B2x5qcfesUx7mot9IY','flutter_app_153',1,'2025-12-03 08:50:54','2025-12-04 01:50:22'),(42,'corp','58','epaiFC3eqENdo1O17PI-aP:APA91bHGJr8It0RPF6kvmmSHo-bbABrN_ySxG7tG21G-wvsKUyrmDEQwCSkvPiKB1C-ndD-PEJ6cQhQK7-YMaHQGCMhC9YWDhNV7-gAYCPEUS3TeJVwZoio','flutter_app_58',1,'2025-12-03 08:59:30','2025-12-03 14:41:52');
/*!40000 ALTER TABLE `fcm_tokens` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `in_app_setting`
--

DROP TABLE IF EXISTS `in_app_setting`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `in_app_setting` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` varchar(100) DEFAULT NULL,
  `corp_id` varchar(100) DEFAULT NULL,
  `allow_fcm` tinyint(1) DEFAULT '1',
  `allow_event` tinyint(1) DEFAULT '1',
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user` (`user_id`),
  UNIQUE KEY `uk_corp` (`corp_id`),
  CONSTRAINT `in_app_setting_chk_1` CHECK ((((`user_id` is not null) and (`corp_id` is null)) or ((`user_id` is null) and (`corp_id` is not null))))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `in_app_setting`
--

LOCK TABLES `in_app_setting` WRITE;
/*!40000 ALTER TABLE `in_app_setting` DISABLE KEYS */;
/*!40000 ALTER TABLE `in_app_setting` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `job_apply`
--

DROP TABLE IF EXISTS `job_apply`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `job_apply` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `post_id` bigint unsigned NOT NULL,
  `user_id` int NOT NULL,
  `user_type` enum('user','corp') NOT NULL DEFAULT 'user',
  `message` text,
  `status` enum('applied','withdrawn','rejected','accepted') NOT NULL DEFAULT 'applied',
  `viewed_by_corp_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  `payment_requested_by_worker` tinyint(1) DEFAULT '0' COMMENT '지원자가 페이 요청했는지 여부',
  `payment_confirmed_by_employer` tinyint(1) DEFAULT '0' COMMENT '구매자가 페이 지급 확인했는지 여부',
  `cancel_requested_by_worker` tinyint(1) DEFAULT '0' COMMENT '지원자가 거래 취소 요청했는지 여부',
  `cancel_requested_by_employer` tinyint(1) DEFAULT '0' COMMENT '구매자가 거래 취소 요청했는지 여부',
  `transaction_status` enum('in_progress','completed','cancelled') DEFAULT 'in_progress' COMMENT '거래 상태',
  `completed_at` datetime(3) DEFAULT NULL COMMENT '거래 완료 시간',
  `worker_review_completed` tinyint(1) DEFAULT '0' COMMENT '지원자 리뷰 완료 여부',
  `employer_review_completed` tinyint(1) DEFAULT '0' COMMENT '게시자 리뷰 완료 여부',
  `cancel_requested_at` datetime DEFAULT NULL COMMENT '취소 요청 시간 (24시간 후 자동 만료)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_job_apply_once` (`post_id`,`user_id`),
  KEY `idx_job_apply_post` (`post_id`,`status`,`created_at` DESC),
  KEY `idx_job_apply_user` (`user_id`,`created_at` DESC),
  KEY `idx_job_apply_user_type` (`user_type`),
  KEY `idx_job_apply_post_user_type` (`post_id`,`user_id`,`user_type`),
  CONSTRAINT `fk_job_apply_post` FOREIGN KEY (`post_id`) REFERENCES `job_post` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_job_apply_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=63 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_apply`
--

LOCK TABLES `job_apply` WRITE;
/*!40000 ALTER TABLE `job_apply` DISABLE KEYS */;
/*!40000 ALTER TABLE `job_apply` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `job_category`
--

DROP TABLE IF EXISTS `job_category`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `job_category` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `parent_id` bigint unsigned DEFAULT NULL,
  `name` varchar(100) NOT NULL,
  `code` varchar(50) NOT NULL,
  `active` tinyint(1) NOT NULL DEFAULT '1',
  `sort_order` int NOT NULL DEFAULT '0',
  `created_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `code` (`code`),
  KEY `fk_job_category_parent` (`parent_id`),
  CONSTRAINT `fk_job_category_parent` FOREIGN KEY (`parent_id`) REFERENCES `job_category` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_category`
--

LOCK TABLES `job_category` WRITE;
/*!40000 ALTER TABLE `job_category` DISABLE KEYS */;
/*!40000 ALTER TABLE `job_category` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `job_match`
--

DROP TABLE IF EXISTS `job_match`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `job_match` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `post_id` bigint unsigned NOT NULL,
  `user_id` int NOT NULL,
  `corp_id` int NOT NULL,
  `apply_id` bigint unsigned DEFAULT NULL,
  `state` enum('pending','user_accepted','corp_accepted','confirmed','canceled') NOT NULL DEFAULT 'pending',
  `working_state` enum('none','start','end','completed') NOT NULL DEFAULT 'none',
  `pay_state` enum('none','requested','completed','refunded') NOT NULL DEFAULT 'none',
  `scheduled_at` datetime(3) DEFAULT NULL,
  `started_at` datetime(3) DEFAULT NULL,
  `ended_at` datetime(3) DEFAULT NULL,
  `canceled_at` datetime(3) DEFAULT NULL,
  `extra` json DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_job_match_unique` (`post_id`,`user_id`),
  KEY `idx_job_match_corp` (`corp_id`,`state`,`created_at` DESC),
  KEY `idx_job_match_user` (`user_id`,`state`,`created_at` DESC),
  KEY `idx_job_match_post` (`post_id`,`state`),
  KEY `fk_job_match_apply` (`apply_id`),
  CONSTRAINT `fk_job_match_apply` FOREIGN KEY (`apply_id`) REFERENCES `job_apply` (`id`),
  CONSTRAINT `fk_job_match_post` FOREIGN KEY (`post_id`) REFERENCES `job_post` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_job_match_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_match`
--

LOCK TABLES `job_match` WRITE;
/*!40000 ALTER TABLE `job_match` DISABLE KEYS */;
/*!40000 ALTER TABLE `job_match` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `job_payment`
--

DROP TABLE IF EXISTS `job_payment`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `job_payment` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `match_id` bigint unsigned NOT NULL,
  `amount` int NOT NULL,
  `currency` char(3) NOT NULL DEFAULT 'KRW',
  `fee_amount` int NOT NULL DEFAULT '0',
  `vat_amount` int NOT NULL DEFAULT '0',
  `payer_type` enum('corp','user') NOT NULL DEFAULT 'corp',
  `method` enum('card','transfer','vbank','etc') NOT NULL,
  `status` enum('pending','paid','failed','canceled','refunded') NOT NULL DEFAULT 'pending',
  `pg_provider` varchar(50) DEFAULT NULL,
  `pg_tid` varchar(100) DEFAULT NULL,
  `requested_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `paid_at` datetime(3) DEFAULT NULL,
  `canceled_at` datetime(3) DEFAULT NULL,
  `extra` json DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  KEY `idx_job_payment_match` (`match_id`,`status`,`requested_at` DESC),
  CONSTRAINT `fk_job_payment_match` FOREIGN KEY (`match_id`) REFERENCES `job_match` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_payment`
--

LOCK TABLES `job_payment` WRITE;
/*!40000 ALTER TABLE `job_payment` DISABLE KEYS */;
/*!40000 ALTER TABLE `job_payment` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `job_post`
--

DROP TABLE IF EXISTS `job_post`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `job_post` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `author_type` enum('corp','user') NOT NULL DEFAULT 'corp',
  `author_corp_id` int DEFAULT NULL,
  `author_user_id` int DEFAULT NULL,
  `type` enum('short_term','freelancer','errand') NOT NULL,
  `title` varchar(150) NOT NULL,
  `content` text NOT NULL,
  `category_id` bigint unsigned DEFAULT NULL,
  `location_text` varchar(200) DEFAULT NULL,
  `latitude` decimal(10,7) DEFAULT NULL,
  `longitude` decimal(10,7) DEFAULT NULL,
  `pay_amount` int DEFAULT NULL,
  `pay_unit` enum('hour','day','task') DEFAULT NULL,
  `currency` char(3) NOT NULL DEFAULT 'KRW',
  `work_date_from` datetime(3) DEFAULT NULL,
  `work_date_to` datetime(3) DEFAULT NULL,
  `slots` int NOT NULL DEFAULT '1',
  `views` int NOT NULL DEFAULT '0',
  `status` enum('draft','open','closed','deleted') NOT NULL DEFAULT 'open',
  `extra` json DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  `image_url` varchar(512) DEFAULT NULL,
  `image_key` varchar(256) DEFAULT NULL,
  `post_mode` varchar(20) DEFAULT '도와드림',
  `work_style` varchar(50) DEFAULT NULL COMMENT '근무형태: 상관없음, 출근, 재택근무',
  `work_days` varchar(50) DEFAULT NULL COMMENT '근무요일: 상관없음, 평일만, 주말 포함',
  `is_hidden` tinyint(1) DEFAULT '0' COMMENT '숨김 여부',
  PRIMARY KEY (`id`),
  KEY `idx_job_post_status_created` (`status`,`created_at` DESC),
  KEY `idx_job_post_type_status` (`type`,`status`),
  KEY `idx_job_post_category` (`category_id`),
  KEY `idx_job_post_loc` (`latitude`,`longitude`),
  KEY `fk_job_post_corp` (`author_corp_id`),
  KEY `fk_job_post_user` (`author_user_id`),
  FULLTEXT KEY `ftx_job_post_title_content` (`title`,`content`),
  CONSTRAINT `fk_job_post_category` FOREIGN KEY (`category_id`) REFERENCES `job_category` (`id`),
  CONSTRAINT `fk_job_post_corp` FOREIGN KEY (`author_corp_id`) REFERENCES `company` (`id`),
  CONSTRAINT `fk_job_post_user` FOREIGN KEY (`author_user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `chk_job_post_author` CHECK ((((`author_type` = _utf8mb4'corp') and (`author_corp_id` is not null) and (`author_user_id` is null)) or ((`author_type` = _utf8mb4'user') and (`author_user_id` is not null) and (`author_corp_id` is null))))
) ENGINE=InnoDB AUTO_INCREMENT=76 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_post`
--

LOCK TABLES `job_post` WRITE;
/*!40000 ALTER TABLE `job_post` DISABLE KEYS */;
INSERT INTO `job_post` VALUES (75,'corp',59,NULL,'freelancer','게임 및 소프트웨어 QA 및 테스트 전문','주말에만 가능합니다 \n- 소프트웨어/게임 전문 QA 경력 10년 이상입니다.\n- TC 및 체크리스트, ad-hoc도 가능합니다',NULL,'서울 송파구 올림픽로4길 42',NULL,NULL,50000,'hour','KRW','2025-12-31 00:00:00.000','2025-12-31 00:00:00.000',1,5,'open',NULL,'2025-12-03 08:18:10.841','2025-12-04 00:43:51.850',NULL,NULL,'도와드림',NULL,NULL,0);
/*!40000 ALTER TABLE `job_post` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `job_post_category_map`
--

DROP TABLE IF EXISTS `job_post_category_map`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `job_post_category_map` (
  `post_id` bigint unsigned NOT NULL,
  `category_id` bigint unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`post_id`,`category_id`),
  KEY `fk_jpcm_category` (`category_id`),
  CONSTRAINT `fk_jpcm_category` FOREIGN KEY (`category_id`) REFERENCES `job_category` (`id`),
  CONSTRAINT `fk_jpcm_post` FOREIGN KEY (`post_id`) REFERENCES `job_post` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_post_category_map`
--

LOCK TABLES `job_post_category_map` WRITE;
/*!40000 ALTER TABLE `job_post_category_map` DISABLE KEYS */;
/*!40000 ALTER TABLE `job_post_category_map` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `job_preferences`
--

DROP TABLE IF EXISTS `job_preferences`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `job_preferences` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `work_types` varchar(500) DEFAULT NULL,
  `locations` varchar(500) DEFAULT NULL,
  `jobs` varchar(500) DEFAULT NULL,
  `period` varchar(50) DEFAULT NULL,
  `date` varchar(50) DEFAULT NULL,
  `pay` varchar(50) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_job_preferences_user_id` (`user_id`),
  CONSTRAINT `fk_pref_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=379 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_preferences`
--

LOCK TABLES `job_preferences` WRITE;
/*!40000 ALTER TABLE `job_preferences` DISABLE KEYS */;
INSERT INTO `job_preferences` VALUES (375,152,'정규직,재택근무','경기도 성남시 (분당/판교),서울특별시 강남구,서울특별시 서초구','IT/개발 앱개발,IT/개발 IT기획/PM,IT/개발 프론트엔드/백엔드','1년 이상','일주일 내 가능','협의','2025-12-03 07:49:06'),(377,153,'정규직,인턴,프리랜서','경기도 성남시 (분당/판교),서울특별시 강남구','사무직 마케팅/광고/홍보','1년 이상','한달 내 가능','협의','2025-12-03 08:32:13');
/*!40000 ALTER TABLE `job_preferences` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `job_review`
--

DROP TABLE IF EXISTS `job_review`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `job_review` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `match_id` bigint unsigned NOT NULL,
  `reviewer_type` enum('corp','user') NOT NULL,
  `reviewer_id` int NOT NULL,
  `target_type` enum('corp','user') NOT NULL,
  `target_id` int NOT NULL,
  `rating` tinyint unsigned NOT NULL,
  `content` text,
  `created_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `buyer_kind` tinyint(1) DEFAULT '0' COMMENT '구매자: 친절해요',
  `buyer_response` tinyint(1) DEFAULT '0' COMMENT '구매자: 잇톡 응답이 빨라요',
  `buyer_skilled` tinyint(1) DEFAULT '0' COMMENT '구매자: 일잘러에요',
  `buyer_punctual` tinyint(1) DEFAULT '0' COMMENT '구매자: 근무 시간을 잘 지켜요',
  `buyer_rehire` tinyint(1) DEFAULT '0' COMMENT '구매자: 다음에도 일을 맡기고 싶어요',
  `seller_detailed` tinyint(1) DEFAULT '0' COMMENT '판매자: 해야할 일에 대해 자세히 설명해줬어요',
  `seller_response` tinyint(1) DEFAULT '0' COMMENT '판매자: 잇톡 응답이 빨라요',
  `seller_payment` tinyint(1) DEFAULT '0' COMMENT '판매자: 페이 지급이 빨라요',
  `seller_kind` tinyint(1) DEFAULT '0' COMMENT '판매자: 친절해요',
  `seller_timekeeping` tinyint(1) DEFAULT '0' COMMENT '판매자: 약속된 시간을 잘 지켜요',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_review_once` (`match_id`,`reviewer_type`),
  KEY `idx_review_target` (`target_type`,`target_id`,`created_at` DESC),
  CONSTRAINT `fk_review_match` FOREIGN KEY (`match_id`) REFERENCES `job_match` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=15 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_review`
--

LOCK TABLES `job_review` WRITE;
/*!40000 ALTER TABLE `job_review` DISABLE KEYS */;
/*!40000 ALTER TABLE `job_review` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `match_corp_card_cache`
--

DROP TABLE IF EXISTS `match_corp_card_cache`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `match_corp_card_cache` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` varchar(255) NOT NULL,
  `corp_id` varchar(255) NOT NULL,
  `content` json NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unique_user_corp` (`user_id`,`corp_id`)
) ENGINE=InnoDB AUTO_INCREMENT=51 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `match_corp_card_cache`
--

LOCK TABLES `match_corp_card_cache` WRITE;
/*!40000 ALTER TABLE `match_corp_card_cache` DISABLE KEYS */;
/*!40000 ALTER TABLE `match_corp_card_cache` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `match_user_card_cache`
--

DROP TABLE IF EXISTS `match_user_card_cache`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `match_user_card_cache` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` varchar(255) NOT NULL,
  `corp_id` varchar(255) NOT NULL,
  `content` json NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unique_user_corp` (`user_id`,`corp_id`)
) ENGINE=InnoDB AUTO_INCREMENT=32 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `match_user_card_cache`
--

LOCK TABLES `match_user_card_cache` WRITE;
/*!40000 ALTER TABLE `match_user_card_cache` DISABLE KEYS */;
/*!40000 ALTER TABLE `match_user_card_cache` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notice_board`
--

DROP TABLE IF EXISTS `notice_board`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `notice_board` (
  `id` int NOT NULL AUTO_INCREMENT COMMENT '게시글 ID',
  `title` varchar(200) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '제목',
  `content` text COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '내용',
  `target_type` enum('all','user','corp') COLLATE utf8mb4_unicode_ci DEFAULT 'all' COMMENT '대상 (all: 전체, user: 개인회원, corp: 기업회원)',
  `is_active` tinyint(1) DEFAULT '1' COMMENT '활성 여부 (1: 활성, 0: 비활성)',
  `view_count` int DEFAULT '0' COMMENT '조회수',
  `display_order` int DEFAULT '0' COMMENT '표시 순서 (높을수록 상단)',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '수정일시 (KST)',
  PRIMARY KEY (`id`),
  KEY `idx_target_type` (`target_type`),
  KEY `idx_is_active` (`is_active`),
  KEY `idx_display_order` (`display_order`),
  KEY `idx_created_at` (`created_at`)
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='공지사항 & 이벤트 게시판';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notice_board`
--

LOCK TABLES `notice_board` WRITE;
/*!40000 ALTER TABLE `notice_board` DISABLE KEYS */;
INSERT INTO `notice_board` VALUES (2,'직잡 서비스 이용 가이드','직잡 서비스를 효과적으로 이용하는 방법을 안내드립니다.\n\n1. 프로필을 상세하게 작성해주세요\n프로필 사진, 경력, 자격증을 정확히 입력하면 매칭률이 높아집니다.\n\n2. 정기적으로 앱을 방문해주세요\n자주 로그인하는 회원에게 더 많은 매칭 기회가 제공됩니다.\n\n3. 매칭 알림을 활성화해주세요\n실시간 알림을 통해 빠르게 응답하면 성공률이 올라갑니다.\n\n4. 채팅으로 적극 소통하세요\n매칭 후 빠른 응답과 성실한 대화가 중요합니다.','all',1,6,90,'2025-11-12 07:10:30','2025-12-01 14:25:27'),(3,'서비스 업데이트 안내 (v1.2.0)','직잡 서비스가 업데이트되었습니다.\n\n[새로운 기능]\n• 실시간 채팅 기능 개선\n• 매칭 알고리즘 업데이트\n• UI/UX 개선\n• 알림 설정 기능 추가\n\n[버그 수정]\n• 푸시 알림 오류 수정\n• 프로필 이미지 업로드 오류 수정\n• 채팅방 목록 정렬 오류 수정\n\n더욱 편리해진 직잡을 경험해보세요!','all',1,3,80,'2025-11-12 07:10:30','2025-11-26 08:26:17'),(4,'[개인회원] 이력서 작성 팁','안녕하세요, 직잡입니다.\n\n개인회원분들을 위한 이력서 작성 팁을 안내드립니다.\n\n📝 효과적인 이력서 작성법\n\n1. 프로필 사진\n- 밝고 깔끔한 증명사진 사용\n- 복장은 정장 또는 단정한 복장 권장\n\n2. 경력 사항\n- 최근 경력부터 작성\n- 구체적인 업무 내용과 성과 기재\n- 수치로 표현 가능한 성과는 숫자로 명시\n\n3. 자격증\n- 직무와 관련된 자격증 우선 기재\n- 취득일자 정확히 기입\n\n4. 자기소개\n- 간결하고 명확하게 작성\n- 지원 직무와 연관성 강조\n\n💡 Tip: 프로필 완성도가 높을수록 매칭 확률이 높아집니다!','user',1,2,95,'2025-11-12 07:18:55','2025-12-01 14:25:22'),(5,'[개인회원] 면접 준비 가이드','면접 준비에 도움이 되는 가이드를 제공합니다.\n\n🎯 면접 전 준비사항\n\n1. 회사 조사\n- 회사 홈페이지, 뉴스 확인\n- 주요 사업 분야, 최근 동향 파악\n\n2. 자주 나오는 질문 준비\n- 자기소개\n- 지원 동기\n- 장단점\n- 경력 관련 질문\n\n3. 복장 준비\n- 정장 착용 권장\n- 깔끔한 헤어스타일\n\n4. 면접 장소 확인\n- 미리 경로 확인\n- 최소 10분 전 도착\n\n✅ 면접 후에는 감사 메시지를 보내는 것도 좋은 인상을 남깁니다!','user',1,1,85,'2025-11-12 07:18:55','2025-11-22 00:32:45'),(6,'[기업회원] 효과적인 채용공고 작성법','안녕하세요, 직잡입니다.\n\n기업회원분들을 위한 효과적인 채용공고 작성법을 안내드립니다.\n\n📢 매력적인 채용공고 작성 팁\n\n1. 명확한 직무 명시\n- 구체적인 직무명 사용\n- 담당 업무 상세히 기재\n\n2. 우대사항 명시\n- 필수 조건과 우대사항 구분\n- 자격증, 경력 등 명확히 표시\n\n3. 복리후생 소개\n- 4대 보험, 연차, 상여금 등 명시\n- 회사의 장점, 복지 혜택 적극 홍보\n\n4. 급여 정보\n- 가능한 범위 내에서 명확히 제시\n- 협의 가능 여부 표시\n\n5. 회사 소개\n- 회사 비전, 문화 소개\n- 성장 가능성 강조\n\n💡 Tip: 상세하고 솔직한 공고일수록 적합한 인재를 찾을 확률이 높아집니다!','corp',1,3,95,'2025-11-12 07:18:55','2025-12-03 10:10:57'),(7,'[기업회원] 인재 매칭 시스템 활용 가이드','직잡의 인재 매칭 시스템을 효과적으로 활용하는 방법을 안내드립니다.\n\n🎯 매칭 시스템 활용법\n\n1. 상세한 채용 조건 설정\n- 학력, 경력, 자격증 등 상세 입력\n- 우대사항도 빠짐없이 작성\n\n2. 빠른 응답\n- 매칭된 인재에게 빠르게 응답\n- 24시간 내 1차 응답 권장\n\n3. 채팅 활용\n- 간단한 질문은 채팅으로 먼저 소통\n- 상호 이해도를 높인 후 면접 제안\n\n4. 정기적인 공고 업데이트\n- 최신 정보로 유지\n- 마감된 공고는 비활성화 처리\n\n5. 프리미엄 서비스 활용\n- 상단 노출로 매칭률 향상\n- 더 많은 지원자 확보\n\n✅ 활발한 활동이 좋은 인재 발견의 지름길입니다!','corp',1,1,85,'2025-11-12 07:18:55','2025-11-26 08:26:10');
/*!40000 ALTER TABLE `notice_board` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notification_type`
--

DROP TABLE IF EXISTS `notification_type`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `notification_type` (
  `id` int NOT NULL AUTO_INCREMENT,
  `type_code` varchar(50) NOT NULL,
  `target` enum('user','corp','all') NOT NULL,
  `default_message` varchar(255) NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `send_fcm` tinyint(1) DEFAULT '1',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_type_target` (`type_code`,`target`)
) ENGINE=InnoDB AUTO_INCREMENT=63 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notification_type`
--

LOCK TABLES `notification_type` WRITE;
/*!40000 ALTER TABLE `notification_type` DISABLE KEYS */;
INSERT INTO `notification_type` VALUES (41,'payment_confirmed','user','{senderName}님이 [{post_title}] 게시물의 페이 지급을 확인하였습니다!','2025-12-03 13:45:35',1),(42,'payment_confirmed','corp','{senderName}님이 [{post_title}] 게시물의 페이 지급을 확인하였습니다!','2025-12-03 13:45:35',1),(43,'payment_requested','user','{senderName}님이 [{post_title}] 게시물의 페이 지급을 요청하였습니다!','2025-12-03 13:45:46',1),(44,'payment_requested','corp','{senderName}님이 [{post_title}] 게시물의 페이 지급을 요청하였습니다!','2025-12-03 13:45:46',1),(45,'job_apply','user','[{user}]님이 [{postTitle}] 게시물에 지원했습니다!','2025-12-03 13:45:52',1),(46,'job_apply','corp','[{user}]님이 [{postTitle}] 게시물에 지원했습니다!','2025-12-03 13:45:52',1),(47,'transaction_completed','user','[{post_title}] 거래가 완료되었습니다! 리뷰를 작성해주세요.','2025-12-03 13:45:58',1),(48,'transaction_completed','corp','[{post_title}] 거래가 완료되었습니다! 리뷰를 작성해주세요.','2025-12-03 13:45:58',1),(49,'cancel_requested','user','[{post_title}] 거래 취소가 요청되었습니다.','2025-12-03 13:46:04',1),(50,'cancel_requested','corp','[{post_title}] 거래 취소가 요청되었습니다.','2025-12-03 13:46:04',1),(51,'apply','corp','{user}님이 지원했습니다! 프로필을 확인해보세요.','2025-12-04 00:50:35',1),(52,'corp_favorite','user','{corp}에서 회원님을 찜했습니다! 관심을 보이고 있어요.','2025-12-04 00:50:35',1),(53,'chat_start','user','{corp}과 대화가 시작되었습니다! 채팅을 확인해보세요.','2025-12-04 00:50:35',1),(54,'chat_start','corp','{user}님과 대화가 시작되었습니다! 채팅을 확인해보세요.','2025-12-04 00:50:35',1);
/*!40000 ALTER TABLE `notification_type` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notifications`
--

DROP TABLE IF EXISTS `notifications`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `notifications` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `target_type` enum('user','corp') NOT NULL,
  `target_id` varchar(100) NOT NULL,
  `sender_type` enum('user','corp','system') NOT NULL,
  `sender_id` varchar(100) DEFAULT NULL,
  `type_code` varchar(50) NOT NULL,
  `message` text,
  `is_read` tinyint(1) DEFAULT '0',
  `link_url` varchar(255) DEFAULT NULL,
  `job_post_id` int DEFAULT NULL,
  `chat_room_id` int DEFAULT NULL,
  `chat_user_id` int DEFAULT NULL,
  `chat_corp_id` int DEFAULT NULL,
  `fcm_sent` tinyint(1) DEFAULT '0',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_notifications_chat_room_id` (`chat_room_id`)
) ENGINE=InnoDB AUTO_INCREMENT=181 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notifications`
--

LOCK TABLES `notifications` WRITE;
/*!40000 ALTER TABLE `notifications` DISABLE KEYS */;
/*!40000 ALTER TABLE `notifications` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `post_ads`
--

DROP TABLE IF EXISTS `post_ads`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `post_ads` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '1. 광고 번호 (PK)',
  `image_url` varchar(1024) NOT NULL COMMENT '2. 광고 이미지 url (서버)',
  `title` varchar(255) NOT NULL COMMENT '3. 광고 타이틀',
  `summary` text,
  `title_color` char(7) NOT NULL DEFAULT '#FFFFFF' COMMENT '4. 광고 타이틀 폰트 컬러(#RRGGBB)',
  `title_font_size` smallint unsigned NOT NULL DEFAULT '18' COMMENT '5. 광고 타이틀 폰트 사이즈(pt)',
  `summary_color` char(7) NOT NULL DEFAULT '#FFFFFF' COMMENT '6. 광고 서머리 폰트 컬러(#RRGGBB)',
  `summary_font_size` smallint unsigned NOT NULL DEFAULT '14' COMMENT '7. 광고 서머리 폰트 사이즈(pt)',
  `shadow` tinyint(1) NOT NULL DEFAULT '1' COMMENT '타이틀/서머리 텍스트 그림자(1=on, 0=off)',
  `font_bg_color` char(7) NOT NULL DEFAULT '#000000' COMMENT '8. 광고 폰트 백그라운드 컬러(#RRGGBB)',
  `font_bg_opacity` decimal(3,2) NOT NULL DEFAULT '0.20' COMMENT '9. 광고 폰트 백그라운드 컬러 투명도(0.00~1.00)',
  `start_at` datetime NOT NULL COMMENT '10. 광고 노출 시작 시간',
  `end_at` datetime NOT NULL COMMENT '11. 광고 노출 종료 시간',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `ads_type` enum('overlay','big','panel','item') NOT NULL DEFAULT 'overlay' COMMENT '광고 노출 형태',
  `target_component` enum('big_ads','big_ads2','big_ads3','all') DEFAULT 'all',
  `display_order` tinyint unsigned DEFAULT '99' COMMENT '표시 순서 (1-4: 그리드 위치, 99: 미지정)',
  `act_type` enum('url','route') DEFAULT NULL COMMENT '클릭 동작 타입',
  `action` varchar(1024) DEFAULT NULL COMMENT '클릭 시 동작 값(URL 또는 라우트)',
  PRIMARY KEY (`id`),
  KEY `idx_active_window` (`start_at`,`end_at`),
  KEY `idx_ads_type_window` (`ads_type`,`start_at`,`end_at`),
  KEY `idx_target_component` (`target_component`)
) ENGINE=InnoDB AUTO_INCREMENT=48 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `post_ads`
--

LOCK TABLES `post_ads` WRITE;
/*!40000 ALTER TABLE `post_ads` DISABLE KEYS */;
INSERT INTO `post_ads` VALUES (34,'https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/big_ads/big_ads2/1764133038864_ow2jfa.jpg',' ',NULL,'#FFFFFF',18,'#FFFFFF',14,1,'#000000',0.20,'2025-11-26 04:57:00','2026-01-31 15:00:00','2025-11-26 04:57:18','2025-11-26 04:57:18','big','big_ads2',99,NULL,NULL),(35,'https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/big_ads/big_ads3/1764133060350_vbir2k.jpg',' ',NULL,'#FFFFFF',18,'#FFFFFF',14,1,'#000000',0.20,'2025-11-26 04:57:00','2026-01-31 15:00:00','2025-11-26 04:57:40','2025-11-26 04:57:40','big','big_ads3',99,NULL,NULL),(36,'https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/ads/panel/panel-ads-1764133109031.png',' ',NULL,'#ffffff',18,'#cccccc',14,1,'#000000',0.50,'2025-11-26 03:00:00','2026-01-31 15:00:00','2025-11-26 04:58:29','2025-11-26 04:58:29','panel','all',1,NULL,NULL),(37,'https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/ads/panel/panel-ads-1764133143705.png',' ',NULL,'#ffffff',18,'#cccccc',14,1,'#000000',0.50,'2025-11-26 04:58:00','2026-01-31 15:00:00','2025-11-26 04:59:04','2025-11-26 04:59:04','panel','all',2,NULL,NULL),(38,'https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/ads/panel/panel-ads-1764133167687.png',' ',NULL,'#ffffff',18,'#cccccc',14,1,'#000000',0.50,'2025-11-26 04:59:00','2026-01-31 15:00:00','2025-11-26 04:59:28','2025-11-26 04:59:28','panel','all',3,NULL,NULL),(39,'https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/ads/panel/panel-ads-1764133200127.png',' ',NULL,'#ffffff',18,'#cccccc',14,1,'#000000',0.50,'2025-11-26 04:59:00','2026-01-31 15:00:00','2025-11-26 05:00:00','2025-11-26 05:00:00','panel','all',4,NULL,NULL),(44,'https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/big_ads/big_ads/1764136876290_rnrfhg.jpg','',NULL,'#FFFFFF',18,'#FFFFFF',14,1,'#000000',0.20,'2025-11-26 06:01:00','2026-02-01 06:01:00','2025-11-26 06:01:16','2025-11-26 06:01:16','big','big_ads',99,NULL,NULL),(47,'https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/ads/panel/panel-ads-1764769352613.png','사잇, 연결의 시작',NULL,'#ffffff',24,'#cccccc',16,1,'#000000',0.70,'2025-12-03 13:42:00','2026-01-31 15:00:00','2025-12-03 13:42:32','2025-12-03 13:42:32','overlay','all',99,NULL,NULL);
/*!40000 ALTER TABLE `post_ads` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `questions`
--

DROP TABLE IF EXISTS `questions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `questions` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` varchar(100) DEFAULT NULL,
  `corp_id` varchar(100) DEFAULT NULL,
  `message` text NOT NULL,
  `email` varchar(255) DEFAULT NULL,
  `inquiry_type` varchar(50) DEFAULT '일반문의',
  `status` varchar(50) DEFAULT 'pending',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_questions_user_id` (`user_id`),
  KEY `idx_questions_corp_id` (`corp_id`)
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `questions`
--

LOCK TABLES `questions` WRITE;
/*!40000 ALTER TABLE `questions` DISABLE KEYS */;
/*!40000 ALTER TABLE `questions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `report_counts`
--

DROP TABLE IF EXISTS `report_counts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `report_counts` (
  `target_type` enum('user','corp','job_post') COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '대상 타입',
  `target_id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '대상 ID',
  `user_id` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '관련 유저 ID',
  `corp_id` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '관련 기업 ID',
  `report_count` int DEFAULT '0' COMMENT '누적 신고 횟수',
  `is_hidden` tinyint(1) DEFAULT '0' COMMENT '숨김 처리 여부',
  `hidden_at` timestamp NULL DEFAULT NULL COMMENT '숨김 처리 시각',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`target_type`,`target_id`),
  KEY `idx_hidden` (`is_hidden`),
  KEY `idx_report_count` (`report_count`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_corp_id` (`corp_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='신고 \n  횟수 통계';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `report_counts`
--

LOCK TABLES `report_counts` WRITE;
/*!40000 ALTER TABLE `report_counts` DISABLE KEYS */;
/*!40000 ALTER TABLE `report_counts` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `reports`
--

DROP TABLE IF EXISTS `reports`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `reports` (
  `report_id` int NOT NULL AUTO_INCREMENT,
  `reporter_type` enum('user','corp') COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '신고자 타입',
  `reporter_id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '신고자 ID',
  `reported_type` enum('user','corp','job_post') COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '신고 대상 타입',
  `reported_id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '신고 대상 ID',
  `user_id` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '관련 유저 ID',
  `corp_id` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '관련 기업 ID',
  `reason` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '신고 사유',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '신고 일시',
  PRIMARY KEY (`report_id`),
  UNIQUE KEY `unique_report` (`reporter_type`,`reporter_id`,`reported_type`,`reported_id`),
  KEY `idx_reporter` (`reporter_type`,`reporter_id`),
  KEY `idx_reported` (`reported_type`,`reported_id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_corp_id` (`corp_id`)
) ENGINE=InnoDB AUTO_INCREMENT=33 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='신고 내역';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `reports`
--

LOCK TABLES `reports` WRITE;
/*!40000 ALTER TABLE `reports` DISABLE KEYS */;
/*!40000 ALTER TABLE `reports` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`strike123`@`%`*/ /*!50003 TRIGGER `after_report_insert` AFTER INSERT ON `reports` FOR EACH ROW BEGIN
  DECLARE v_user_id VARCHAR(255);
  DECLARE v_corp_id VARCHAR(255);

  IF NEW.reported_type = 'user' THEN
    SET v_user_id = NEW.reported_id;
    SET v_corp_id = NULL;
  ELSE
    SET v_user_id = NULL;
    SET v_corp_id = NEW.reported_id;
  END IF;

  INSERT INTO report_counts (target_type, target_id, user_id, corp_id, report_count, is_hidden)
  VALUES (NEW.reported_type, NEW.reported_id, v_user_id, v_corp_id, 1, FALSE)
  ON DUPLICATE KEY UPDATE
    report_count = report_count + 1,
    is_hidden = IF(report_count + 1 >= 5, TRUE, is_hidden),
    hidden_at = IF(report_count + 1 >= 5 AND hidden_at IS NULL, NOW(), hidden_at);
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
/*!50003 SET sql_mode              = '' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`strike123`@`%`*/ /*!50003 TRIGGER `after_report_delete` AFTER DELETE ON `reports` FOR EACH ROW BEGIN
  UPDATE report_counts
  SET report_count = GREATEST(0, report_count - 1),
      is_hidden = IF(report_count - 1 < 5, FALSE, is_hidden),
      hidden_at = IF(report_count - 1 < 5, NULL, hidden_at)
  WHERE target_type = OLD.reported_type
    AND target_id = OLD.reported_id;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `uploaded_images`
--

DROP TABLE IF EXISTS `uploaded_images`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `uploaded_images` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `original_name` varchar(255) NOT NULL,
  `s3_key` varchar(255) NOT NULL,
  `s3_url` varchar(2083) NOT NULL,
  `compressed_s3_key` varchar(255) DEFAULT NULL,
  `compressed_s3_url` varchar(2083) DEFAULT NULL,
  `saved_name` varchar(255) NOT NULL,
  `compressed_path` varchar(255) NOT NULL,
  `upload_date` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `type` enum('main','sub') DEFAULT 'sub',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=119 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `uploaded_images`
--

LOCK TABLES `uploaded_images` WRITE;
/*!40000 ALTER TABLE `uploaded_images` DISABLE KEYS */;
INSERT INTO `uploaded_images` VALUES (115,152,'image_picker_89B6891F-876D-4BC4-8672-0A8330651323-6213-000F570266682058.png','152-1764747920127-415bb6af-da88-4e86-9c87-0448fd3c7bcd-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/152-1764747920127-415bb6af-da88-4e86-9c87-0448fd3c7bcd-original.png','152-1764747920127-415bb6af-da88-4e86-9c87-0448fd3c7bcd-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/152-1764747920127-415bb6af-da88-4e86-9c87-0448fd3c7bcd-compressed.jpeg','152-1764747920127-415bb6af-da88-4e86-9c87-0448fd3c7bcd','152-1764747920127-415bb6af-da88-4e86-9c87-0448fd3c7bcd-compressed.jpeg','2025-12-03 07:45:20','main','2025-12-03 07:45:20'),(116,152,'image_picker_56C3E0AA-62EC-4223-A6A9-370332C80841-6213-000F57046EE064A5.jpg','152-1764747920727-e4b0ffd4-b46d-4dd0-8bd6-eecb862aed45-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/152-1764747920727-e4b0ffd4-b46d-4dd0-8bd6-eecb862aed45-original.jpg','152-1764747920727-e4b0ffd4-b46d-4dd0-8bd6-eecb862aed45-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/152-1764747920727-e4b0ffd4-b46d-4dd0-8bd6-eecb862aed45-compressed.jpeg','152-1764747920727-e4b0ffd4-b46d-4dd0-8bd6-eecb862aed45','152-1764747920727-e4b0ffd4-b46d-4dd0-8bd6-eecb862aed45-compressed.jpeg','2025-12-03 07:45:20','sub','2025-12-03 07:45:20'),(117,152,'image_picker_F86D69C3-3C83-4945-87C5-A2256B8046E7-6213-000F5706AAD822D5.jpg','152-1764747921097-151bc218-e345-4a80-a0e0-2e7c5ac40855-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/152-1764747921097-151bc218-e345-4a80-a0e0-2e7c5ac40855-original.jpg','152-1764747921097-151bc218-e345-4a80-a0e0-2e7c5ac40855-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/152-1764747921097-151bc218-e345-4a80-a0e0-2e7c5ac40855-compressed.jpeg','152-1764747921097-151bc218-e345-4a80-a0e0-2e7c5ac40855','152-1764747921097-151bc218-e345-4a80-a0e0-2e7c5ac40855-compressed.jpeg','2025-12-03 07:45:21','sub','2025-12-03 07:45:21'),(118,153,'image_picker_C69D4E59-0CCA-4589-AA8B-98970ABC0199-14754-000F597777291DB8.png','153-1764750604912-30ca711f-f322-4274-b6da-0ba77eea49c9-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/153-1764750604912-30ca711f-f322-4274-b6da-0ba77eea49c9-original.png','153-1764750604912-30ca711f-f322-4274-b6da-0ba77eea49c9-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/153-1764750604912-30ca711f-f322-4274-b6da-0ba77eea49c9-compressed.jpeg','153-1764750604912-30ca711f-f322-4274-b6da-0ba77eea49c9','153-1764750604912-30ca711f-f322-4274-b6da-0ba77eea49c9-compressed.jpeg','2025-12-03 08:30:05','main','2025-12-03 08:30:05');
/*!40000 ALTER TABLE `uploaded_images` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `uploaded_images_corp`
--

DROP TABLE IF EXISTS `uploaded_images_corp`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `uploaded_images_corp` (
  `id` int NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL,
  `original_name` varchar(255) NOT NULL,
  `s3_key` varchar(255) NOT NULL,
  `s3_url` varchar(2083) NOT NULL,
  `compressed_s3_key` varchar(255) DEFAULT NULL,
  `compressed_s3_url` varchar(2083) DEFAULT NULL,
  `saved_name` varchar(255) NOT NULL,
  `compressed_path` varchar(255) NOT NULL,
  `upload_date` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `type` enum('main','sub') DEFAULT 'sub',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=86 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `uploaded_images_corp`
--

LOCK TABLES `uploaded_images_corp` WRITE;
/*!40000 ALTER TABLE `uploaded_images_corp` DISABLE KEYS */;
INSERT INTO `uploaded_images_corp` VALUES (80,59,'image_picker_7D64EC4C-8B6F-4F9C-9F04-97FCA161A16A-96564-000F55C25D045C9E.png','59-1764746532521-277b5127-b571-418c-959e-77c97d81a9d8-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/59-1764746532521-277b5127-b571-418c-959e-77c97d81a9d8-original.png','59-1764746532521-277b5127-b571-418c-959e-77c97d81a9d8-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/59-1764746532521-277b5127-b571-418c-959e-77c97d81a9d8-compressed.jpeg','59-1764746532521-277b5127-b571-418c-959e-77c97d81a9d8','59-1764746532521-277b5127-b571-418c-959e-77c97d81a9d8-compressed.jpeg','2025-12-03 07:22:12','main','2025-12-03 07:22:12'),(81,59,'image_picker_36527827-6DAE-4A19-8EF7-AF05C740293A-96564-000F558F35E8E51F.jpg','59-1764746533095-508a84ab-b5e4-4af3-9b55-d26906a73f3f-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/59-1764746533095-508a84ab-b5e4-4af3-9b55-d26906a73f3f-original.jpg','59-1764746533095-508a84ab-b5e4-4af3-9b55-d26906a73f3f-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/59-1764746533095-508a84ab-b5e4-4af3-9b55-d26906a73f3f-compressed.jpeg','59-1764746533095-508a84ab-b5e4-4af3-9b55-d26906a73f3f','59-1764746533095-508a84ab-b5e4-4af3-9b55-d26906a73f3f-compressed.jpeg','2025-12-03 07:22:13','sub','2025-12-03 07:22:13'),(82,59,'image_picker_A7B5BE95-D0E3-4852-B282-17400CE7DC5D-96564-000F55C30E1AF1C7.jpg','59-1764746533548-4e58497c-0428-426e-a515-c5db3f4a8268-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/59-1764746533548-4e58497c-0428-426e-a515-c5db3f4a8268-original.jpg','59-1764746533548-4e58497c-0428-426e-a515-c5db3f4a8268-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/59-1764746533548-4e58497c-0428-426e-a515-c5db3f4a8268-compressed.jpeg','59-1764746533548-4e58497c-0428-426e-a515-c5db3f4a8268','59-1764746533548-4e58497c-0428-426e-a515-c5db3f4a8268-compressed.jpeg','2025-12-03 07:22:13','sub','2025-12-03 07:22:13'),(83,60,'image_picker_5A4F3B6F-BEED-4644-AFC1-19FB7D29459C-14754-000F5A252352AD1A.png','60-1764751354798-8559b799-4413-4d35-a546-3195e9ad9a4d-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/60-1764751354798-8559b799-4413-4d35-a546-3195e9ad9a4d-original.png','60-1764751354798-8559b799-4413-4d35-a546-3195e9ad9a4d-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/60-1764751354798-8559b799-4413-4d35-a546-3195e9ad9a4d-compressed.jpeg','60-1764751354798-8559b799-4413-4d35-a546-3195e9ad9a4d','60-1764751354798-8559b799-4413-4d35-a546-3195e9ad9a4d-compressed.jpeg','2025-12-03 08:42:35','main','2025-12-03 08:42:35'),(84,60,'image_picker_16388E33-7BFB-42AF-BF98-1802CBC0D3C1-14754-000F5A2597E8B734.jpg','60-1764751355384-3bb573cc-97df-4cc9-b74b-86c2184ef259-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/60-1764751355384-3bb573cc-97df-4cc9-b74b-86c2184ef259-original.jpg','60-1764751355384-3bb573cc-97df-4cc9-b74b-86c2184ef259-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/60-1764751355384-3bb573cc-97df-4cc9-b74b-86c2184ef259-compressed.jpeg','60-1764751355384-3bb573cc-97df-4cc9-b74b-86c2184ef259','60-1764751355384-3bb573cc-97df-4cc9-b74b-86c2184ef259-compressed.jpeg','2025-12-03 08:42:35','sub','2025-12-03 08:42:35'),(85,60,'image_picker_CC99D106-7F58-4617-88F5-6D7565074D11-14754-000F5A264D6CBDA8.jpg','60-1764751355862-72bda57a-e556-4fce-b340-8dacb63c486e-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/60-1764751355862-72bda57a-e556-4fce-b340-8dacb63c486e-original.jpg','60-1764751355862-72bda57a-e556-4fce-b340-8dacb63c486e-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/60-1764751355862-72bda57a-e556-4fce-b340-8dacb63c486e-compressed.jpeg','60-1764751355862-72bda57a-e556-4fce-b340-8dacb63c486e','60-1764751355862-72bda57a-e556-4fce-b340-8dacb63c486e-compressed.jpeg','2025-12-03 08:42:36','sub','2025-12-03 08:42:36');
/*!40000 ALTER TABLE `uploaded_images_corp` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `uploaded_images_question`
--

DROP TABLE IF EXISTS `uploaded_images_question`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `uploaded_images_question` (
  `id` int NOT NULL AUTO_INCREMENT,
  `corp_id` int DEFAULT NULL,
  `user_id` int DEFAULT NULL,
  `question_id` int DEFAULT NULL,
  `email` varchar(255) DEFAULT NULL,
  `original_name` varchar(255) NOT NULL,
  `s3_key` varchar(255) NOT NULL,
  `s3_url` varchar(2083) NOT NULL,
  `compressed_s3_key` varchar(255) DEFAULT NULL,
  `compressed_s3_url` varchar(2083) DEFAULT NULL,
  `saved_name` varchar(255) NOT NULL,
  `compressed_path` varchar(255) NOT NULL,
  `upload_date` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_corp_id` (`corp_id`),
  KEY `idx_question_id` (`question_id`)
) ENGINE=InnoDB AUTO_INCREMENT=57 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `uploaded_images_question`
--

LOCK TABLES `uploaded_images_question` WRITE;
/*!40000 ALTER TABLE `uploaded_images_question` DISABLE KEYS */;
/*!40000 ALTER TABLE `uploaded_images_question` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `uploaded_shortforms`
--

DROP TABLE IF EXISTS `uploaded_shortforms`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `uploaded_shortforms` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `original_name` varchar(255) NOT NULL,
  `s3_key` varchar(255) NOT NULL,
  `s3_url` varchar(2083) NOT NULL,
  `compressed_s3_key` varchar(255) NOT NULL,
  `compressed_s3_url` varchar(2083) NOT NULL,
  `thumbnail_key` varchar(255) NOT NULL,
  `thumbnail_url` varchar(2083) NOT NULL,
  `duration_sec` smallint NOT NULL,
  `saved_name` varchar(255) NOT NULL,
  `upload_date` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=48 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `uploaded_shortforms`
--

LOCK TABLES `uploaded_shortforms` WRITE;
/*!40000 ALTER TABLE `uploaded_shortforms` DISABLE KEYS */;
INSERT INTO `uploaded_shortforms` VALUES (47,153,'shortform_1764750617508.mp4','153-1764750621417-57dba3a3-4801-4bff-8e59-88f90f9c35d3-original.mp4','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/153-1764750621417-57dba3a3-4801-4bff-8e59-88f90f9c35d3-original.mp4','153-1764750621417-57dba3a3-4801-4bff-8e59-88f90f9c35d3-compressed.mp4','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/153-1764750621417-57dba3a3-4801-4bff-8e59-88f90f9c35d3-compressed.mp4','153-1764750621417-57dba3a3-4801-4bff-8e59-88f90f9c35d3-thumb.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/153-1764750621417-57dba3a3-4801-4bff-8e59-88f90f9c35d3-thumb.jpg',10,'153-1764750621417-57dba3a3-4801-4bff-8e59-88f90f9c35d3','2025-12-03 08:30:27','2025-12-03 08:30:27');
/*!40000 ALTER TABLE `uploaded_shortforms` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_active_ads`
--

DROP TABLE IF EXISTS `user_active_ads`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_active_ads` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `ad_type` enum('A','B','C','D','E','F','SEARCH_A','SEARCH_B','SEARCH_C','SEARCH_D','SEARCH_E','SEARCH_F') NOT NULL COMMENT '광고 타입',
  `activated_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_ad` (`user_id`,`ad_type`),
  UNIQUE KEY `uniq_active_ad` (`ad_type`),
  CONSTRAINT `fk_active_ads_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=36 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_active_ads`
--

LOCK TABLES `user_active_ads` WRITE;
/*!40000 ALTER TABLE `user_active_ads` DISABLE KEYS */;
INSERT INTO `user_active_ads` VALUES (32,153,'E','2025-12-03 09:02:12.134','2025-12-04 09:02:12','2025-12-03 09:02:12'),(34,153,'SEARCH_A','2025-12-04 00:57:29.468','2025-12-05 00:57:29','2025-12-04 00:57:29'),(35,152,'A','2025-12-04 10:07:45.123','2025-12-05 01:07:45','2025-12-04 01:07:45');
/*!40000 ALTER TABLE `user_active_ads` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_career`
--

DROP TABLE IF EXISTS `user_career`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_career` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `company` varchar(100) NOT NULL,
  `task` varchar(1500) DEFAULT NULL,
  `duration` varchar(50) NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `career_score` int DEFAULT '0',
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `fk_career_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `user_career_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=357 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_career`
--

LOCK TABLES `user_career` WRITE;
/*!40000 ALTER TABLE `user_career` DISABLE KEYS */;
INSERT INTO `user_career` VALUES (353,152,'코카반','QA/테스터','2010-03-02 ~ 2010-03-02','2025-12-03 07:48:24',0),(354,152,'다음커뮤니케이션','QA/테스터','2011-04-01 ~ 2018-03-31','2025-12-03 07:48:24',0),(355,152,'잇랩','PM/PD/개발/기획/QA','2018-04-02 ~ 재직 중','2025-12-03 07:48:24',0),(356,153,'Riuf','텔레마케터','2009-12-04 ~ 재직 중','2025-12-03 08:31:50',0);
/*!40000 ALTER TABLE `user_career` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_coin_use_logs`
--

DROP TABLE IF EXISTS `user_coin_use_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_coin_use_logs` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `product_id` varchar(100) NOT NULL,
  `used_quantity` int NOT NULL,
  `used_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `usage_type` varchar(100) NOT NULL,
  `remaining_balance` int DEFAULT '0',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `user_coin_use_logs_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=49 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_coin_use_logs`
--

LOCK TABLES `user_coin_use_logs` WRITE;
/*!40000 ALTER TABLE `user_coin_use_logs` DISABLE KEYS */;
INSERT INTO `user_coin_use_logs` VALUES (43,153,'user_ad_E',200,'2025-12-03 09:02:11','E광고',10600,'2025-12-03 09:02:11'),(44,153,'card_shuffle',100,'2025-12-03 09:33:01','card_shuffle',10500,'2025-12-03 09:33:01'),(45,152,'card_shuffle',100,'2025-12-03 12:54:15','card_shuffle',3400,'2025-12-03 12:54:15'),(46,152,'card_shuffle',100,'2025-12-03 13:35:47','card_shuffle',3300,'2025-12-03 13:35:47'),(47,152,'user_ad_A',700,'2025-12-04 00:57:16','A광고',2600,'2025-12-04 00:57:16'),(48,153,'user_ad_search_a',350,'2025-12-04 00:57:29','서치A광고',10150,'2025-12-04 00:57:29');
/*!40000 ALTER TABLE `user_coin_use_logs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_consumable_purchases`
--

DROP TABLE IF EXISTS `user_consumable_purchases`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_consumable_purchases` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` int DEFAULT NULL,
  `product_id` varchar(100) NOT NULL,
  `order_id` varchar(128) NOT NULL,
  `quantity` int NOT NULL DEFAULT '1',
  `remaining` int NOT NULL DEFAULT '1',
  `purchased_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `receipt` text,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `order_id` (`order_id`),
  UNIQUE KEY `uk_order` (`order_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `fk_ucp_user_setnull` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `user_consumable_purchases_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=68 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_consumable_purchases`
--

LOCK TABLES `user_consumable_purchases` WRITE;
/*!40000 ALTER TABLE `user_consumable_purchases` DISABLE KEYS */;
INSERT INTO `user_consumable_purchases` VALUES (62,153,'seed_2200','2000001071845060',300,0,'2025-12-03 09:01:13','MIIUNAYJKoZIhvcNAQcCoIIUJTCCFCECAQExDzANBglghkgBZQMEAgEFADCCA2oGCSqGSIb3DQEHAaCCA1sEggNXMYIDUzAKAgEIAgEBBAIWADAKAgEUAgEBBAIMADALAgEBAgEBBAMCAQAwCwIBCwIBAQQDAgEAMAsCAQ8CAQEEAwIBADALAgEQAgEBBAMCAQAwCwIBGQIBAQQDAgEDMAwCAQMCAQEEBAwCMTAwDAIBCgIBAQQEFgI0KzAMAgEOAgEBBAQCAgE2MA0CAQ0CAQEEBQIDA/gEMA0CARMCAQEEBQwDMS4wMA4CAQkCAQEEBgIEUDMwNTAYAgECAgEBBBAMDmNvbS5pdGxhYi5zYWV0MBgCAQQCAQIEEMDSB7Mx7HeWznL7mv6zHkowGwIBAAIBAQQTDBFQcm9kdWN0aW9uU2FuZGJveDAcAgEFAgEBBBTGsPgj52bdmHk0mDRcUBdgitsWYzAeAgEMAgEBBBYWFDIwMjUtMTItMDNUMDk6MDE6MTFaMB4CARICAQEEFhYUMjAxMy0wOC0wMVQwNzowMDowMFowPAIBBwIBAQQ0XR8QmbKx+knG7JcYtNcgCju3h+0+56oLnc9I+6rqHsDXbtbs0BhYZPTyPeuSjcAvvbQBjzBTAgEGAgEBBEsOKSuatY1bdGH2NnWjgmcdDOwotpuPPp71Lz3w1QbqmfiPSmuUPshw8vR9HOl9wV78NaKMDsgYkbpImFLPIDJaBu21Z4gIyJTjAJ8wggFcAgERAgEBBIIBUjGCAU4wCwICBqwCAQEEAhYAMAsCAgatAgEBBAIMADALAgIGsAIBAQQCFgAwCwICBrICAQEEAgwAMAsCAgazAgEBBAIMADALAgIGtAIBAQQCDAAwCwICBrUCAQEEAgwAMAsCAga2AgEBBAIMADAMAgIGpQIBAQQDAgEBMAwCAgarAgEBBAMCAQEwDAICBq4CAQEEAwIBADAMAgIGrwIBAQQDAgEAMAwCAgaxAgEBBAMCAQAwDAICBroCAQEEAwIBADAUAgIGpgIBAQQLDAlzZWVkXzIyMDAwGwICBqcCAQEEEgwQMjAwMDAwMTA3MTg0NTA2MDAbAgIGqQIBAQQSDBAyMDAwMDAxMDcxODQ1MDYwMB8CAgaoAgEBBBYWFDIwMjUtMTItMDNUMDk6MDE6MTBaMB8CAgaqAgEBBBYWFDIwMjUtMTItMDNUMDk6MDE6MTBaoIIO4jCCBcYwggSuoAMCAQICEH05IAlOvvP478psEOqOQwMwDQYJKoZIhvcNAQELBQAwdTFEMEIGA1UEAww7QXBwbGUgV29ybGR3aWRlIERldmVsb3BlciBSZWxhdGlvbnMgQ2VydGlmaWNhdGlvbiBBdXRob3JpdHkxCzAJBgNVBAsMAkc1MRMwEQYDVQQKDApBcHBsZSBJbmMuMQswCQYDVQQGEwJVUzAeFw0yNDA3MjQxNDUwMDNaFw0yNjA4MjMxNDUwMDJaMIGJMTcwNQYDVQQDDC5NYWMgQXBwIFN0b3JlIGFuZCBpVHVuZXMgU3RvcmUgUmVjZWlwdCBTaWduaW5nMSwwKgYDVQQLDCNBcHBsZSBXb3JsZHdpZGUgRGV2ZWxvcGVyIFJlbGF0aW9uczETMBEGA1UECgwKQXBwbGUgSW5jLjELMAkGA1UEBhMCVVMwggEiMA0GCSqGSIb3DQEBAQUAA4IBDwAwggEKAoIBAQCtDzabzzfagXFb1vEU/BnT9dTwN01cRsKaKUdRYb6xP5hZ7BwXuq+zCVcFRNcXbV3SMMK7M6HUifR2OVZXLTU/Tal4gtFaYdZ7sC6VVPAHv2DkKaQzPUevdo9dA5uaOAohzN8Ul4fUHWHKKo3EPlWufJ1iALAKGDm45h2N86Qw8ZSTY9sT6TyOKf3ViHOzFJhvc8niM9Un9rbjddbqzqvf4vgMvlmK7XB6rpIF2UwHIOVtTEh00D7+YHcBeT4TO3+FAM+Vf4JdlCA065J1tQZB+5+ZlyS677rYmUr0dy552Djeo9gvRVBE5DMimdX35ZyE+cYEEcvgVeE0yxWyIxWlAgMBAAGjggI7MIICNzAMBgNVHRMBAf8EAjAAMB8GA1UdIwQYMBaAFBmLl41KW2F4V/SlXDUSijkI47B1MHAGCCsGAQUFBwEBBGQwYjAtBggrBgEFBQcwAoYhaHR0cDovL2NlcnRzLmFwcGxlLmNvbS93d2RyZzUuZGVyMDEGCCsGAQUFBzABhiVodHRwOi8vb2NzcC5hcHBsZS5jb20vb2NzcDAzLXd3ZHJnNTA1MIIBHwYDVR0gBIIBFjCCARIwggEOBgoqhkiG92NkBQYBMIH/MDcGCCsGAQUFBwIBFitodHRwczovL3d3dy5hcHBsZS5jb20vY2VydGlmaWNhdGVhdXRob3JpdHkvMIHDBggrBgEFBQcCAjCBtgyBs1JlbGlhbmNlIG9uIHRoaXMgY2VydGlmaWNhdGUgYnkgYW55IHBhcnR5IGFzc3VtZXMgYWNjZXB0YW5jZSBvZiB0aGUgdGhlbiBhcHBsaWNhYmxlIHN0YW5kYXJkIHRlcm1zIGFuZCBjb25kaXRpb25zIG9mIHVzZSwgY2VydGlmaWNhdGUgcG9saWN5IGFuZCBjZXJ0aWZpY2F0aW9uIHByYWN0aWNlIHN0YXRlbWVudHMuMDAGA1UdHwQpMCcwJaAjoCGGH2h0dHA6Ly9jcmwuYXBwbGUuY29tL3d3ZHJnNS5jcmwwHQYDVR0OBBYEFO8oV7RgiElVMfD9WA7x/RqTxCT8MA4GA1UdDwEB/wQEAwIHgDAQBgoqhkiG92NkBgsBBAIFADANBgkqhkiG9w0BAQsFAAOCAQEANSPSu1C/NmfMADVEfIqTp8Ren7lE6nJHzxCGuhztCnUeWTB1hcoidYlCC+GccOU+pTx6kPg/EqxzTCRYmS7fgfEPJaYOpTBOpeawzVN7RUuw5ls6MNa09CtSog9P1hMjgjPmLYWRUHwx1EhxlPoIle6dAGYaueaJDI6xiX0WSrCIFR0UKYcUHTH6rmoA8j2RY1uAgkgePkrTAt2GXc1y4jc8qAslu2Paqz8xZagnG/A7U0UdEn5GH8WsH8hznJj4NLBgfe7zEQxWlj4JBOft5B5HWbDwgzcu+xzHE6Npcuu9mCaQhI9uTfxoKftNbhjt3K2qucRpmBQI/flL+2z+mTCCBFUwggM9oAMCAQICFDt+gAru0wKh5uzbl9nKrCic8WmUMA0GCSqGSIb3DQEBCwUAMGIxCzAJBgNVBAYTAlVTMRMwEQYDVQQKEwpBcHBsZSBJbmMuMSYwJAYDVQQLEx1BcHBsZSBDZXJ0aWZpY2F0aW9uIEF1dGhvcml0eTEWMBQGA1UEAxMNQXBwbGUgUm9vdCBDQTAeFw0yMDEyMTYxOTM4NTZaFw0zMDEyMTAwMDAwMDBaMHUxRDBCBgNVBAMMO0FwcGxlIFdvcmxkd2lkZSBEZXZlbG9wZXIgUmVsYXRpb25zIENlcnRpZmljYXRpb24gQXV0aG9yaXR5MQswCQYDVQQLDAJHNTETMBEGA1UECgwKQXBwbGUgSW5jLjELMAkGA1UEBhMCVVMwggEiMA0GCSqGSIb3DQEBAQUAA4IBDwAwggEKAoIBAQCfXdof+/q80EsiPMfWJvoX9/SfHj5kEWaa716+qzS9qiwhbtYelCGFLHTBDhBhqjxjSn5K48h11s/CnAhIe2q5KbHJZv3IihbRsgQ8grqAbOL/CnLrrP47b0i+nosRTZV9snuQLwIcTvxJvtdvtU++eMba3rLNydlmETta6QlFc4lQ1E7iaAV+2nWcSwGu2uPPbXRN3lPQ1Ro4gjrQneNdKXuxgeopJwv7YHyGEvvwYk8G50zRH9ltnu1z2nghDZ1w2UZXkF9nhMFzdwqoYmK2rnCGu3Ujia159uak1P2DJjIKOySSWyChnNEvgBib3TwL57X97IBXDxeePyuHJ7v3AgMBAAGjge8wgewwEgYDVR0TAQH/BAgwBgEB/wIBADAfBgNVHSMEGDAWgBQr0GlHlHYJ/vRrjS5ApvdHTX8IXjBEBggrBgEFBQcBAQQ4MDYwNAYIKwYBBQUHMAGGKGh0dHA6Ly9vY3NwLmFwcGxlLmNvbS9vY3NwMDMtYXBwbGVyb290Y2EwLgYDVR0fBCcwJTAjoCGgH4YdaHR0cDovL2NybC5hcHBsZS5jb20vcm9vdC5jcmwwHQYDVR0OBBYEFBmLl41KW2F4V/SlXDUSijkI47B1MA4GA1UdDwEB/wQEAwIBBjAQBgoqhkiG92NkBgIBBAIFADANBgkqhkiG9w0BAQsFAAOCAQEAWsQ1otnmCp5SogCCInfNci+Q+SKvFCXMqgpCYJLCvXUd60zKFeV+a0AQXvtbRXQN8Hp9iJHO3mOLQonSGN9Bs1ieBgiHSN1AryPV7essYOXrpH8c6ZyD1pRfTGI5ik6uE419Q7jcXqy+GEDy5g8sXROT8XtlqMJoSN7/tJabDPsyNp6eDZVfOAqLltISbLeLC47XPuxvAarOTUVg24RxZmLlGWUwzYr/RVP7bvuId0PDSGP591Gzcl554lbPvLuEuThaeK4RSFK7DTWLlN7MdJpo9UlglKzyqLMVhpDQzDBDhtPlcAJRtIHAqJfU6uqwjAlA7ziTss0iA+tnQ2XIRTCCBLswggOjoAMCAQICAQIwDQYJKoZIhvcNAQEFBQAwYjELMAkGA1UEBhMCVVMxEzARBgNVBAoTCkFwcGxlIEluYy4xJjAkBgNVBAsTHUFwcGxlIENlcnRpZmljYXRpb24gQXV0aG9yaXR5MRYwFAYDVQQDEw1BcHBsZSBSb290IENBMB4XDTA2MDQyNTIxNDAzNloXDTM1MDIwOTIxNDAzNlowYjELMAkGA1UEBhMCVVMxEzARBgNVBAoTCkFwcGxlIEluYy4xJjAkBgNVBAsTHUFwcGxlIENlcnRpZmljYXRpb24gQXV0aG9yaXR5MRYwFAYDVQQDEw1BcHBsZSBSb290IENBMIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA5JGpCR+R2x5HUOsF7V55hC3rNqJXTFXsixmJ3vlLbPUHqyIwAugYPvhQCdN/QaiY+dHKZpwkaxHQo7vkGyrDH5WeegykR4tb1BY3M8vED03OFGnRyRly9V0O1X9fm/IlA7pVj01dDfFkNSMVSxVZHbOU9/acns9QusFYUGePCLQg98usLCBvcLY/ATCMt0PPD5098ytJKBrI/s61uQ7ZXhzWyz21Oq30Dw4AkguxIRYudNU8DdtiFqujcZJHU1XBry9Bs/j743DN5qNMRX4fTGtQlkGJxHRiCxCDQYczioGxMFjsWgQyjGizjx3eZXP/Z15lvEnYdp8zFGWhd5TJLQIDAQABo4IBejCCAXYwDgYDVR0PAQH/BAQDAgEGMA8GA1UdEwEB/wQFMAMBAf8wHQYDVR0OBBYEFCvQaUeUdgn+9GuNLkCm90dNfwheMB8GA1UdIwQYMBaAFCvQaUeUdgn+9GuNLkCm90dNfwheMIIBEQYDVR0gBIIBCDCCAQQwggEABgkqhkiG92NkBQEwgfIwKgYIKwYBBQUHAgEWHmh0dHBzOi8vd3d3LmFwcGxlLmNvbS9hcHBsZWNhLzCBwwYIKwYBBQUHAgIwgbYagbNSZWxpYW5jZSBvbiB0aGlzIGNlcnRpZmljYXRlIGJ5IGFueSBwYXJ0eSBhc3N1bWVzIGFjY2VwdGFuY2Ugb2YgdGhlIHRoZW4gYXBwbGljYWJsZSBzdGFuZGFyZCB0ZXJtcyBhbmQgY29uZGl0aW9ucyBvZiB1c2UsIGNlcnRpZmljYXRlIHBvbGljeSBhbmQgY2VydGlmaWNhdGlvbiBwcmFjdGljZSBzdGF0ZW1lbnRzLjANBgkqhkiG9w0BAQUFAAOCAQEAXDaZTC14t+2Mm9zzd5vydtJ3ME/BH4WDhRuZPUc38qmbQI4s1LGQEti+9HOb7tJkD8t5TzTYoj75eP9ryAfsfTmDi1Mg0zjEsb+aTwpr/yv8WacFCXwXQFYRHnTTt4sjO0ej1W8k4uvRt3DfD0XhJ8rxbXjt57UXF6jcfiI1yiXV2Q/Wa9SiJCMR96Gsj3OBYMYbWwkvkrL4REjwYDieFfU9JmcgijNq9w2Cz97roy/5U2pbZMBjM3f3OgcsVuvaDyEO2rpzGU+12TZ/wYdV2aeZuTJC+9jVcZ5+oVK3G72TQiQSKscPHbZNnF5jyEuAF1CqitXa5PzQCQc3sHV1ITGCAbUwggGxAgEBMIGJMHUxRDBCBgNVBAMMO0FwcGxlIFdvcmxkd2lkZSBEZXZlbG9wZXIgUmVsYXRpb25zIENlcnRpZmljYXRpb24gQXV0aG9yaXR5MQswCQYDVQQLDAJHNTETMBEGA1UECgwKQXBwbGUgSW5jLjELMAkGA1UEBhMCVVMCEH05IAlOvvP478psEOqOQwMwDQYJYIZIAWUDBAIBBQAwDQYJKoZIhvcNAQEBBQAEggEAcU7cPpMDIDFUW1j2LgPCzOGKCvLzfFoJBPbZaudygqJshgsdsxBfXzX5iLtm8bRKQks+Ebk0QCv02UE/GY/IbCD6/UNBnIey0udfgkmAZp9DeeSFGl3m2OGtW0XSEo39u5ieGIxgFdW4OibVyMCllYEL/ZF+mbe028p/Om22zk+CLPahJ4SOMrwzwcsm4MNWyKgxQ0TaNnCm6h8X4pqIY75rF1yhs/BMqSTPJC8Tl6Hm//p7dmJY9OYkbV1Hm55c7De4kVJw+AS3ZEmycfBlJn3hC3TRduWzK5sPFyXMZ9CljOo7kfIPso0HdiO7nviOcI/EE/6uZV7bROJTy07M5Q==','2025-12-03 09:01:13'),(63,153,'seed_19900','2000001071845335',3500,3150,'2025-12-03 09:01:33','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','2025-12-03 09:01:33'),(64,153,'seed_19900','2000001071845495',3500,3500,'2025-12-03 09:01:42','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','2025-12-03 09:01:42'),(65,153,'seed_19900','2000001071845659',3500,3500,'2025-12-03 09:01:52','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','2025-12-03 09:01:52'),(66,152,'seed_19900','GPA.3371-5870-0058-60905',3500,2600,'2025-12-03 12:53:57','afgjpblgacmcpndfgffhjjcf.AO-J1Oz12iqDc4h07gMP0OKpR5YQX3-_iz2qUa78SlBGj0FNxi2jlIqVABFitS9SE3OQyRoVwVv2LJ2nhE2s7PWcObD3RsTT9A','2025-12-03 12:53:57'),(67,152,'seed_2200','GPA.3382-0098-8147-92036',300,300,'2025-12-04 01:52:29','pdiefpojelpbihngkpdcohae.AO-J1Ow7wEB7MrPHOgdYnxBOqF0wY6hPvtPNTRfunoNVxqBBaQfdKWAdecO7zK9NsNuuS7hXkDR8BSDUnvDWZVSXDL2_L4KK7g','2025-12-04 01:52:29');
/*!40000 ALTER TABLE `user_consumable_purchases` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_education`
--

DROP TABLE IF EXISTS `user_education`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_education` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `level` varchar(50) DEFAULT NULL,
  `state` varchar(50) DEFAULT NULL,
  `school_name` varchar(100) DEFAULT NULL,
  `duration` varchar(100) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `user_id_UNIQUE` (`user_id`),
  KEY `idx_user_id` (`user_id`),
  CONSTRAINT `fk_edu_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `user_education_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=216 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_education`
--

LOCK TABLES `user_education` WRITE;
/*!40000 ALTER TABLE `user_education` DISABLE KEYS */;
INSERT INTO `user_education` VALUES (213,152,'대학교','자퇴','가천대학교','2020-02-28 ~ 2020-02-28','2025-12-03 07:45:58'),(215,153,'대학교','자퇴','브리티시컬럼비아대학교','2008-08-01 ~ 2008-08-01','2025-12-03 08:31:19');
/*!40000 ALTER TABLE `user_education` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_files`
--

DROP TABLE IF EXISTS `user_files`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_files` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `file_type` enum('education','certificate','portfolio') CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '파일 유형: education(졸업증명서), certificate(자격증), portfolio(포트폴리오)',
  `original_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `stored_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `upload_date` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `original_s3_url` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '원본 파일의 S3 URL',
  `compressed_s3_url` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '압축 파일의 S3 URL',
  `compressed_stored_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '압축 파일의 저장 이름',
  `original_size` bigint DEFAULT NULL COMMENT '원본 파일의 크기',
  `compressed_size` bigint DEFAULT NULL COMMENT '압축 파일의 크기',
  `original_format` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '원본 파일의 포맷',
  `compressed_format` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '압축 파일의 포맷',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  KEY `fk_user_files_user_id` (`user_id`),
  CONSTRAINT `fk_user_files_user_id` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=102 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_files`
--

LOCK TABLES `user_files` WRITE;
/*!40000 ALTER TABLE `user_files` DISABLE KEYS */;
INSERT INTO `user_files` VALUES (98,152,'education','image_picker_C0749C23-2924-40A9-B3FB-07E46C1513ED-6213-000F570F247B8B80.jpg','152-1764747958012-e549a339-10c2-4cdc-b341-55c4025e9957','2025-12-03 07:45:58','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/152-1764747958012-e549a339-10c2-4cdc-b341-55c4025e9957.jpg','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/152-1764747958012-e549a339-10c2-4cdc-b341-55c4025e9957-compressed.jpeg',NULL,NULL,NULL,NULL,NULL,'2025-12-03 07:45:58'),(99,152,'certificate','image_picker_E7C741E6-9D62-4C2D-9F97-3222B0B4BECB-6213-000F572E9DD8622F.jpg','152-1764748093145-6dfa3d82-ad2f-4f2f-885f-191297fc19d1','2025-12-03 07:48:13','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/152-1764748093145-6dfa3d82-ad2f-4f2f-885f-191297fc19d1.jpg','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/152-1764748093145-6dfa3d82-ad2f-4f2f-885f-191297fc19d1-compressed.jpeg',NULL,NULL,NULL,NULL,NULL,'2025-12-03 07:48:13'),(100,152,'portfolio','%EB%B2%95%EC%9D%B8%EC%84%A4%EB%A6%BD%EC%A7%80%EC%9B%90%EC%84%BC%ED%84%B0%20%EC%84%B8%EB%AC%B4%EC%9C%A0%EC%A7%80%EA%B3%84%EC%95%BD%EC%84%9C.pdf','152-1764748104570-21910512-d267-4ddc-9920-169d0c23c2e5','2025-12-03 07:48:24','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/152-1764748104570-21910512-d267-4ddc-9920-169d0c23c2e5.pdf',NULL,NULL,NULL,NULL,NULL,NULL,'2025-12-03 07:48:24'),(101,153,'education','image_picker_FFEDC014-EC62-42A1-BA3C-BB291BD7CF9E-14754-000F59889F54B682.jpg','153-1764750679102-85c5e636-9bde-4893-a86a-2dfc0cd5bcad','2025-12-03 08:31:19','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/153-1764750679102-85c5e636-9bde-4893-a86a-2dfc0cd5bcad.jpg','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/153-1764750679102-85c5e636-9bde-4893-a86a-2dfc0cd5bcad-compressed.jpeg',NULL,NULL,NULL,NULL,NULL,'2025-12-03 08:31:19');
/*!40000 ALTER TABLE `user_files` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_keywords`
--

DROP TABLE IF EXISTS `user_keywords`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_keywords` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `job_experience` text,
  `mbti` text,
  `appeal_status` text,
  `self_intro` varchar(1500) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `height` varchar(50) DEFAULT NULL,
  `body` varchar(50) DEFAULT NULL,
  `face` varchar(50) DEFAULT NULL,
  `self_intro2` varchar(1500) DEFAULT NULL,
  `self_intro3` varchar(1500) DEFAULT NULL,
  `smoke` text,
  `drunk` text,
  `religion` text,
  `specialty` text,
  PRIMARY KEY (`id`),
  UNIQUE KEY `user_id_unique` (`user_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `user_keywords_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=67 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_keywords`
--

LOCK TABLES `user_keywords` WRITE;
/*!40000 ALTER TABLE `user_keywords` DISABLE KEYS */;
INSERT INTO `user_keywords` VALUES (65,152,'기획/PM,개발','ISFJ','성실한,신뢰적인,조용한','나는 아이디어를 현실로 구현하며, 소프트웨어 개발·유통·서비스 구축·자동화·AI 기술을 모두 아우르는 실행력 중심의 창업가이자 문제 해결자다.','2025-12-03 07:49:34',NULL,NULL,NULL,'저는 게임업계에서 10년 가까이 경험을 쌓으며, QA 전문가로서 정확한 검증과 문제 해결 능력을 바탕으로 수많은 프로젝트의 완성도를 높여왔습니다. 또한 PD 역할을 맡아 기획–개발–운영을 연결하는 중심에서 프로젝트를 주도하며, 사용자 경험을 중심에 둔 의사결정과 팀 간 조율을 강점으로 발휘했습니다. 단순히 소프트웨어를 만드는 데 그치지 않고, 서비스의 품질과 방향성까지 함께 고민하는 개발자이자 실무형 리더입니다. 다양한 역할을 경험한 만큼, 개발 프로세스 전반을 폭넓게 이해하고 있으며, 기술적 전문성과 운영적 감각을 함께 갖춘 ‘실행력 있는 소프트웨어 전문가’로 성장해왔습니다.','저는 문제를 빠르게 파악하고 해결책을 실행으로 옮기는 ‘실행 우선형’ 가치관을 가지고 있습니다. 일할 때는 근거 기반의 판단과 명확한 커뮤니케이션을 중요하게 생각하며, 팀이 같은 목표를 보도록 조율하는 역할을 자연스럽게 맡아왔습니다. 꼼꼼함과 책임감을 바탕으로 완성도를 챙기면서도, 불필요한 절차에 얽매이지 않는 유연함을 지향합니다. 새로운 기술이나 업무 방식에 대한 적응이 빠르며, 변화하는 환경을 오히려 성장의 기회로 받아들이는 성격입니다. 상대의 입장에서 생각하고 듣는 것을 좋아해 협업에 강하며, 갈등 상황에서도 차분하게 방향성을 제시하는 스타일입니다. 무엇보다 ‘더 나은 결과’를 위해 꾸준히 업데이트하는 태도가 제 일하는 방식의 핵심입니다.','비흡연','즐기는 편','무교','커뮤니케이션,팀워크/협업,창의적인 아이디어'),(66,153,'서비스업','ENTJ','상냥한,자상한,꼼꼼한','브리티시컬럼비아대학교에서 커뮤니케이션 분야를 전공한 뒤, 고객과의 소통 능력을 기반으로 텔레마케팅 분야에서 두각을 나타낸 전문가다. 명확한 발음과 침착한 대처 능력, 고객 심리를 빠르게 파악하는 직관적인 소통 방식으로 높은 전환율을 꾸준히 유지하며 팀 내에서도 신뢰받는 멤버로 인정받아왔다. 스크립트에 의존하기보다는 상황에 맞는 자연스러운 대화를 통해 고객의 니즈를 정확히 끌어내는 능력이 강점이며, 문제 해결 과정에서 긍정적인 에너지를 잃지 않는 성격 덕분에 어려운 상황에서도 성과를 만들어낸다. 또한 자기 개발에 적극적이며, 팀과 조직의 성장을 위해 꾸준히 새로운 기법과 기술을 배우며 커리어를 확장해 나가고 있는 실무형 커뮤니케이션 전문가다.','2025-12-03 08:32:28',NULL,NULL,NULL,'제가 텔레마케터로서 가장 큰 강점을 발휘해온 부분은 고객 심리 파악과 맞춤형 대화입니다. 스크립트에만 의존하기보다는, 고객의 말투·속도·감정 변화를 기반으로 대화 방식을 조정하는 편입니다. 덕분에 난이도 높은 컴플레인 고객을 성공적으로 전환하거나, 이탈 직전의 고객을 유지 고객으로 바꾼 경험이 여러 번 있습니다.\n\n영업 캠페인에서는 특정 상품의 USP(강점)를 고객의 상황에 맞게 재구성하여 전달하는 방식으로 전환율을 일부 캠페인에서 20~30%까지 끌어올린 경험도 있습니다. 또한 팀의 상담 품질 개선을 위해 AI 기반 상담 스크립트 테스트 프로젝트에 참여해 실제 현장 피드백을 제공했고, 그 결과 상담 시간 감소와 고객 만족도 향상에 기여했습니다.','저는 상대방을 이해하는 태도와 책임감 있는 실행력을 가장 중요한 가치로 생각합니다. 텔레마케팅 업무 특성상 다양한 성향의 고객을 만나기 때문에, 항상 먼저 ‘듣는 자세’를 유지하려고 합니다. 고객의 감정과 의도를 정확히 파악해야 올바른 해결책이 나온다고 믿습니다.\n\n일할 때는 논리 + 공감의 균형을 중시합니다. 단순히 판매를 위한 말이 아니라, 고객 입장에서 필요한 정보를 명확하고 차분하게 전달하는 방식으로 신뢰를 쌓아왔습니다. 불확실한 상황에서도 침착함을 유지하는 편이며, 문제가 생기면 피하지 않고 빠르게 원인을 파악해 해결하는 스타일입니다.\n\n성격적으로는 긍정적이고 꾸준한 사람이라는 말을 자주 듣습니다. 작은 변화에도 배우려는 습관이 있어, 새로운 기술이나 상담 방식을 익히는 데 주저함이 없습니다. 팀에서는 협업과 조화를 중요하게 생각하며, 동료를 돕고 분위기를 부드럽게 만드는 역할을 자연스럽게 맡곤 합니다. 무엇보다도 “한 번 맡은 일은 끝까지 책임진다”는 태도 입니다','비흡연','가끔 마셔요','기독교','멀티태스킹,시간 관리,서비스 마인드');
/*!40000 ALTER TABLE `user_keywords` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `users`
--

DROP TABLE IF EXISTS `users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `users` (
  `id` int NOT NULL AUTO_INCREMENT,
  `username` varchar(100) NOT NULL,
  `password` varchar(255) NOT NULL,
  `name` varchar(100) NOT NULL,
  `gender` tinyint DEFAULT NULL,
  `nationality` tinyint DEFAULT NULL,
  `birthdate` date NOT NULL,
  `phone` varchar(20) NOT NULL,
  `address` varchar(255) DEFAULT NULL,
  `detailed_address` varchar(255) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `delete_requested_at` timestamp NULL DEFAULT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  `career_score` int DEFAULT '0',
  `portfolio_score` int DEFAULT '0',
  `google_uid` varchar(255) DEFAULT NULL,
  `google_email` varchar(100) DEFAULT NULL,
  `google_access_token` varchar(500) DEFAULT NULL COMMENT '구글 액세스 토큰',
  `google_refresh_token` varchar(500) DEFAULT NULL COMMENT '구글 리프레시 토큰',
  `google_token_expires_at` datetime DEFAULT NULL COMMENT '구글 토큰 만료 시간',
  `apple_uid` varchar(255) DEFAULT NULL,
  `apple_email` varchar(255) DEFAULT NULL,
  `apple_access_token` varchar(500) DEFAULT NULL COMMENT '애플 액세스 토큰',
  `apple_refresh_token` varchar(500) DEFAULT NULL COMMENT '애플 리프레시 토큰',
  `apple_token_expires_at` datetime DEFAULT NULL COMMENT '애플 토큰 만료 시간',
  `affiliation_code` varchar(50) DEFAULT NULL,
  `kakao_uid` varchar(255) DEFAULT NULL,
  `kakao_nickname` varchar(100) DEFAULT NULL,
  `kakao_access_token` varchar(500) DEFAULT NULL COMMENT '카카오 액세스 토큰',
  `kakao_refresh_token` varchar(500) DEFAULT NULL COMMENT '카카오 리프레시 토큰',
  `kakao_token_expires_at` datetime DEFAULT NULL COMMENT '카카오 토큰 만료 시간',
  `naver_uid` varchar(100) DEFAULT NULL,
  `naver_access_token` varchar(500) DEFAULT NULL COMMENT '네이버 액세스 토큰',
  `naver_refresh_token` varchar(500) DEFAULT NULL COMMENT '네이버 리프레시 토큰',
  `naver_token_expires_at` datetime DEFAULT NULL COMMENT '네이버 토큰 만료 시간',
  `service_terms` tinyint(1) DEFAULT '0',
  `information_terms` tinyint(1) DEFAULT '0',
  `gps_terms` tinyint(1) DEFAULT '0',
  `marketing_terms` tinyint(1) DEFAULT '0',
  `terms_agree_time` datetime DEFAULT NULL,
  `certified_date` datetime DEFAULT NULL,
  `news_agency` varchar(20) DEFAULT NULL,
  `profile_hidden` tinyint(1) NOT NULL DEFAULT '0',
  `profile_view_count` int unsigned NOT NULL DEFAULT '0' COMMENT '내 프로필 조회 누적 카운트',
  PRIMARY KEY (`id`),
  UNIQUE KEY `naver_uid_unique` (`naver_uid`),
  KEY `fk_user_affiliation` (`affiliation_code`),
  KEY `idx_delete_requested_at` (`delete_requested_at`),
  KEY `idx_users_profile_hidden` (`profile_hidden`),
  CONSTRAINT `fk_user_affiliation` FOREIGN KEY (`affiliation_code`) REFERENCES `company` (`affiliation_code`)
) ENGINE=InnoDB AUTO_INCREMENT=155 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `users`
--

LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
INSERT INTO `users` VALUES (152,'strike123','$2b$10$0MnAs8ASfpb/UkONfVoR0OMuBRcmxKi.j4WItCV1/Y.BPgy/MRnP6','이장호',0,0,'1989-08-20','01032128229','경기 성남시 분당구 판교대장로7길 4','109동 1101호','2025-12-03 15:59:45',NULL,NULL,2,1,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-12-03 15:58:26','2025-12-03 15:59:16','SKT',0,14),(153,'as','$2b$10$/PtycwRTlPPiBDodWrRYK.Fou.xmUxUA7AerT0w7YpwkGZ0OYFU6C','셰리박',1,0,'1984-03-04','01086938229','서울 강남구 영동대로 513','421','2025-12-03 17:28:26',NULL,NULL,1,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-12-03 17:26:43','2025-12-03 17:27:32','SKT',0,6),(154,'naver_Ci2pzRmA4xtQ9hrHy6ouZ1zMX0JXvH1shxM19c0Sqvw','','이장호',1,1,'1990-01-25','01032128229','경기 성남시 분당구 판교역로 6-2','321','2025-12-03 14:23:52',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Ci2pzRmA4xtQ9hrHy6ouZ1zMX0JXvH1shxM19c0Sqvw',NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,2);
/*!40000 ALTER TABLE `users` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Temporary view structure for view `v_report_statistics`
--

DROP TABLE IF EXISTS `v_report_statistics`;
/*!50001 DROP VIEW IF EXISTS `v_report_statistics`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_report_statistics` AS SELECT 
 1 AS `target_type`,
 1 AS `target_id`,
 1 AS `report_count`,
 1 AS `is_hidden`,
 1 AS `hidden_at`,
 1 AS `unique_reporters`,
 1 AS `reasons`*/;
SET character_set_client = @saved_cs_client;

--
-- Table structure for table `work_status`
--

DROP TABLE IF EXISTS `work_status`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `work_status` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `corp_id` int NOT NULL,
  `status` enum('재직','휴직','퇴사') NOT NULL,
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `last_work_date` date DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `work_start` time DEFAULT NULL,
  `work_end` time DEFAULT NULL,
  `role` varchar(20) DEFAULT NULL,
  `break_minutes` int DEFAULT '0',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  KEY `corp_id` (`corp_id`),
  CONSTRAINT `work_status_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `work_status_ibfk_2` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `work_status`
--

LOCK TABLES `work_status` WRITE;
/*!40000 ALTER TABLE `work_status` DISABLE KEYS */;
/*!40000 ALTER TABLE `work_status` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Dumping routines for database 'trustjob_db'
--
/*!50003 DROP PROCEDURE IF EXISTS `move_created_at_to_last` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = '' */ ;
DELIMITER ;;
CREATE DEFINER=`strike123`@`%` PROCEDURE `move_created_at_to_last`(IN table_name VARCHAR(64))
proc_label: BEGIN
    DECLARE last_column VARCHAR(64);
    DECLARE created_at_position INT;
    DECLARE last_position INT;
    DECLARE column_count INT;

    -- 1. 테이블에 created_at 컬럼이 있는지 확인
    SELECT COUNT(*) INTO column_count
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'trustjob_db'
      AND TABLE_NAME = table_name
      AND COLUMN_NAME = 'created_at';

    -- created_at이 없으면 건너뛰기
    IF column_count = 0 THEN
        SELECT CONCAT('⏭️  ', table_name, ': created_at 컬럼이 없습니다 (건너뜀)') AS status;
        LEAVE proc_label;
    END IF;
    
    -- 2. created_at의 현재 위치 찾기
    SELECT MIN(ORDINAL_POSITION) INTO created_at_position
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'trustjob_db'
      AND TABLE_NAME = table_name
      AND COLUMN_NAME = 'created_at';

    -- 3. 테이블의 마지막 컬럼 위치 찾기
    SELECT MAX(ORDINAL_POSITION) INTO last_position
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'trustjob_db'
      AND TABLE_NAME = table_name;

    -- 4. 이미 제일 뒤에 있으면 건너뛰기
    IF created_at_position = last_position THEN
        SELECT CONCAT('✅ ', table_name, ': 이미 제일 뒤에 있습니다 (건너뜀)') AS status;
        LEAVE proc_label;
    END IF;

    -- 5. 마지막 컬럼 이름 찾기 (created_at 이동 후의 AFTER 대상)
    SELECT MIN(COLUMN_NAME) INTO last_column
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'trustjob_db'
      AND TABLE_NAME = table_name
      AND ORDINAL_POSITION = last_position;
    
    -- 6. created_at을 마지막 컬럼 뒤로 이동
    SET @sql = CONCAT(
        'ALTER TABLE ', table_name,
        ' MODIFY COLUMN created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT ''생성일시 (KST)'' AFTER ', last_column
    );
    
    PREPARE stmt FROM @sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
    
    SELECT CONCAT('🔄 ', table_name, ': created_at을 제일 뒤로 이동 완료 (', last_column, ' 뒤)') AS status;
    
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_insert_match_info` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'STRICT_TRANS_TABLES' */ ;
DELIMITER ;;
CREATE DEFINER=`strike123`@`%` PROCEDURE `sp_insert_match_info`(
  IN p_id VARCHAR(50),
  IN p_type ENUM('user', 'corp'),
  IN p_target_id VARCHAR(50),
  IN p_target_type ENUM('user', 'corp'),
  IN p_match_type ENUM('match', 'work', 'pay'),
  IN p_detail_type ENUM('start', 'end', 'cancel')
)
BEGIN
  DECLARE v_existing_count INT;
  DECLARE v_last_detail_type VARCHAR(20);

  -- 현재 진행 중인 매칭이 있는지 확인
  SELECT COUNT(*), MAX(detail_type)
  INTO v_existing_count, v_last_detail_type
  FROM `etjob_match_info`
  WHERE `id` = p_id
    AND `type` = p_type
    AND `target_id` = p_target_id
    AND `target_type` = p_target_type
    AND `detail_type` != 'cancel';

  -- 기존에 cancel 아닌 레코드가 있으면 에러
  IF v_existing_count > 0 THEN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = '진행 중인 매칭이 있습니다. 중복 입력 불가능합니다.';
  END IF;

  -- 새로운 매칭 정보 삽입
  INSERT INTO `etjob_match_info` (
    `id`, `type`, `target_id`, `target_type`,
    `match_type`, `detail_type`, `match_time`
  )
  VALUES (
    p_id, p_type, p_target_id, p_target_type,
    p_match_type, p_detail_type, CONVERT_TZ(NOW(), '+00:00', '+09:00')
  );

  SELECT LAST_INSERT_ID() AS idx;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Final view structure for view `v_report_statistics`
--

/*!50001 DROP VIEW IF EXISTS `v_report_statistics`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`strike123`@`%` SQL SECURITY DEFINER */
/*!50001 VIEW `v_report_statistics` AS select `rc`.`target_type` AS `target_type`,`rc`.`target_id` AS `target_id`,`rc`.`report_count` AS `report_count`,`rc`.`is_hidden` AS `is_hidden`,`rc`.`hidden_at` AS `hidden_at`,count(distinct `r`.`reporter_id`) AS `unique_reporters`,group_concat(distinct `r`.`reason` order by `r`.`created_at` DESC separator ', ') AS `reasons` from (`report_counts` `rc` left join `reports` `r` on(((`rc`.`target_type` = `r`.`reported_type`) and (`rc`.`target_id` = `r`.`reported_id`)))) group by `rc`.`target_type`,`rc`.`target_id`,`rc`.`report_count`,`rc`.`is_hidden`,`rc`.`hidden_at` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
SET @@SESSION.SQL_LOG_BIN = @MYSQLDUMP_TEMP_LOG_BIN;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2025-12-04 11:08:31
