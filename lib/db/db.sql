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
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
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
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='사용자/기업별 알람 설정';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `alarm_settings`
--

LOCK TABLES `alarm_settings` WRITE;
/*!40000 ALTER TABLE `alarm_settings` DISABLE KEYS */;
INSERT INTO `alarm_settings` VALUES (1,'user','test123',1,1,1,'2025-09-11 02:33:44','2025-09-11 02:33:44'),(2,'corp','43',1,1,1,'2025-09-11 02:35:59','2025-09-11 07:39:45'),(3,'user','59',1,1,1,'2025-09-29 09:45:23','2025-09-30 02:59:33'),(4,'corp','null',1,1,1,'2025-09-29 09:57:37','2025-09-29 09:57:37'),(5,'user','66',1,1,1,'2025-09-30 08:31:45','2025-09-30 08:31:45'),(6,'user','62',1,1,1,'2025-10-06 02:37:06','2025-10-06 02:37:06'),(7,'corp','29',1,1,1,'2025-10-06 04:55:26','2025-10-06 04:55:26'),(8,'user','61',1,1,1,'2025-10-12 08:46:06','2025-10-12 08:46:06'),(9,'user','133',1,1,1,'2025-10-17 06:55:37','2025-10-17 06:55:37'),(10,'user','135',1,1,1,'2025-10-20 07:25:15','2025-10-20 07:25:15'),(11,'user','136',1,1,1,'2025-10-20 07:33:21','2025-10-20 07:33:21'),(12,'user','134',1,1,1,'2025-10-21 00:36:00','2025-10-21 00:36:00'),(13,'corp','47',1,1,1,'2025-10-21 06:45:12','2025-10-21 06:45:12'),(14,'user','131',1,1,1,'2025-11-04 00:15:33','2025-11-04 00:15:33'),(15,'user','139',1,1,1,'2025-11-05 04:52:09','2025-11-05 04:52:09'),(16,'user','140',1,1,1,'2025-11-06 08:50:01','2025-11-06 08:50:01');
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
INSERT INTO `broadcast_logs` VALUES (1,'admin_001','all','테스트','테스트예요',0,0,0,'2025-09-29 09:11:57'),(2,'admin_001','all','테스트','테스트 메시지',3,3,0,'2025-09-29 09:15:46'),(3,'admin_001','all','테스트','테스트 메시지',3,3,0,'2025-09-29 09:18:00'),(4,'admin_001','all','테스트','점검 메시지',3,3,0,'2025-09-29 09:20:02'),(5,'admin_001','all','테스트','테스트 메시지',3,3,0,'2025-09-29 09:24:14'),(6,'admin_001','all','[공지] 시스템 점검 안내','2024년 1월 15일 오전 2시-4시까지 시스템 점검이 진행됩니다.\n서비스 이용에 참고해주세요.',3,3,0,'2025-09-29 09:27:12');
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
) ENGINE=InnoDB AUTO_INCREMENT=201 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `chat_messages`
--

LOCK TABLES `chat_messages` WRITE;
/*!40000 ALTER TABLE `chat_messages` DISABLE KEYS */;
INSERT INTO `chat_messages` VALUES (197,14,'corp','ㅎㅇ',1,'2025-11-01 00:56:45'),(198,14,'user','hhh',1,'2025-11-04 03:12:39'),(199,14,'user','gdgdgd',0,'2025-11-09 07:05:09'),(200,24,'user','gdd',0,'2025-11-09 09:50:21');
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
) ENGINE=InnoDB AUTO_INCREMENT=35 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `chat_notice`
--

LOCK TABLES `chat_notice` WRITE;
/*!40000 ALTER TABLE `chat_notice` DISABLE KEYS */;
INSERT INTO `chat_notice` VALUES (20,14,'all_time','all','2025-05-28 05:30:57'),(22,16,'all_time','all','2025-06-27 07:01:08'),(26,18,'all_time','all','2025-09-11 05:58:07'),(27,19,'all_time','all','2025-09-11 06:44:32'),(28,18,'exit','user','2025-09-23 05:56:25'),(33,23,'all_time','all','2025-11-09 16:05:03'),(34,24,'all_time','all','2025-11-09 18:50:14');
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
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `chat_notice_type`
--

LOCK TABLES `chat_notice_type` WRITE;
/*!40000 ALTER TABLE `chat_notice_type` DISABLE KEYS */;
INSERT INTO `chat_notice_type` VALUES (1,'all_time','all','📢 건전한 채팅방 이용 안내!\r\n 주소, 연락처등 개인정보를 물어보는 행위와 음란 행위 강요, 욕설, 다른 SNS 이동 유도는 모두 제제 대상입니다.','2025-05-26 09:12:33','#E3E3E3','#000000',1),(2,'exit','all','⚠️ 상대가 채팅방에서 나갔습니다. 3일 후 자동으로 퇴장 처리됩니다.','2025-05-26 09:19:26','#ED6163','#000000',0),(3,'welcome','all','매칭이 완료되었습니다! 안전한 채팅을 위해 개인정보를 보호해주세요.','2025-10-31 02:55:11','#E3F2FD','#1976D2',1);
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
  PRIMARY KEY (`room_id`,`user_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `chat_room_status`
--

LOCK TABLES `chat_room_status` WRITE;
/*!40000 ALTER TABLE `chat_room_status` DISABLE KEYS */;
INSERT INTO `chat_room_status` VALUES (14,'',29,1,'2025-10-06 04:55:31',0,NULL),(14,'corp',29,0,'2025-11-04 17:50:05',0,NULL),(16,'corp',43,0,'2025-08-05 07:24:32',0,NULL),(18,'',43,1,'2025-09-11 08:55:53',0,NULL),(18,'user',59,0,'2025-09-11 05:58:26',1,'2025-09-23 05:56:25'),(18,'corp',43,0,'2025-10-31 09:40:58',0,NULL),(19,'',43,1,'2025-09-11 08:55:49',0,NULL),(19,'user',77,0,'2025-09-25 02:11:36',0,NULL),(19,'corp',43,0,'2025-11-05 11:14:13',0,NULL),(23,'user',62,0,'2025-11-09 16:05:03',0,NULL),(23,'corp',29,0,'2025-11-09 16:05:03',0,NULL),(24,'user',62,0,'2025-11-09 18:50:16',0,NULL),(24,'corp',61,0,'2025-11-09 18:50:14',0,NULL);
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
) ENGINE=InnoDB AUTO_INCREMENT=25 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `chat_rooms`
--

LOCK TABLES `chat_rooms` WRITE;
/*!40000 ALTER TABLE `chat_rooms` DISABLE KEYS */;
INSERT INTO `chat_rooms` VALUES (14,29,65,NULL,'2025-05-28 05:30:57','2025-05-28 05:30:57',NULL,NULL,NULL,0,0,'general'),(16,43,78,NULL,'2025-06-27 07:01:08','2025-06-27 07:01:08',NULL,NULL,NULL,0,0,'general'),(18,43,59,NULL,'2025-09-11 05:58:07','2025-09-11 05:58:07',NULL,NULL,NULL,0,0,'general'),(19,43,77,NULL,'2025-09-11 06:44:32','2025-09-11 06:44:32',NULL,NULL,NULL,0,0,'general'),(23,29,62,NULL,'2025-11-09 16:05:03','2025-11-09 07:05:03',NULL,NULL,NULL,0,0,'general'),(24,61,62,NULL,'2025-11-09 18:50:14','2025-11-09 09:50:14',NULL,NULL,NULL,0,0,'general');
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
INSERT INTO `community_posts` VALUES (1,'user','입사 1년차가 알려주는 회사 생활 꿀팁','• **출근 5분 전 도착** – 명찰 위치·선명한 인사로 첫인상 확보\n• **메신저 매너** – 이모티콘 절제 + \"감사합니다\" 한 줄로 마무리\n• **회의 생존법** – 메모하기 + 질문 두 개 준비해 존재감 살리기\n• **점심 전략** – 1주차는 추천 메뉴, 2주차부터 메뉴 제안\n• **회식 매너** – \"운전해야 해서요😊\"로 술 정중히 거절, 탄산수로 호응\n• **보고서 팁** – 제목·결론 먼저, 근거는 번호 매기기\n• **칼퇴 루틴** – 15시까지 핵심 업무 완료 → 퇴근 30분 전 내일 일정 공유\n• **자기계발** – 매월 사내 교육 1회 듣고 위키에 요약 공유',1,1,'2025-11-04 07:18:49','2025-11-04 07:18:49'),(2,'user','두 번째 글 – 폭 200 px 환경에서 줄바꿈 테스트','이 글은 일부러 많은 텍스트를 포함해 줄바꿈이 여러 번 일어나도록 작성되었습니다. Grid 안이나 좌우 패딩이 큰 카드 레이아웃에서도 Column 의 세로 길이가 자동으로 확장되는지 확인하기 위한 샘플 문단입니다. 텍스트 길이를 마음껏 늘려도 RenderFlex overflow 는 발생하지 않습니다!',2,1,'2025-11-04 07:18:49','2025-11-04 07:18:49'),(3,'corp','리더들이 전하는 사원들의 회사 생활 팁','출근 인사는 또렷하게, 이름을 불러 주면 신뢰가 쌓입니다. 팀 메신저에서는 이모티콘 대신 핵심을 한 줄로 요약하고 끝에 \"도움 부탁드립니다\"를 넣으면 협업이 수월해집니다. 회의 때는 기록자를 자청하고 마지막에 세 줄 요약을 공유해 보세요. 질문은 두 가지만 준비해도 리더십이 돋보입니다. 점심 메뉴를 정할 땐 팀원 의견을 먼저 묻고 대안을 하나 제시하면 자연스럽게 분위기를 주도할 수 있습니다. 회식 자리에서는 음료 주문을 먼저 챙기고 알코올 권유에는 \"내일 중요한 일정이 있어요\"라며 웃으며 거절해 보세요. 보고서는 결론부터 작성하고 근거를 번호 매기면 검토 시간이 절반으로 줄어듭니다. 오후 3시 전까지 처리할 일을 두 단계로 나누고, 퇴근 30분 전에는 내일 일정과 도움 요청 사항을 팀 채널에 공유하세요. 매주 하나의 사내 교육이나 세미나를 듣고 느낀 점을 팀 위키에 올리면 성장과 공유 두 마리 토끼를 잡을 수 있습니다. 마지막으로, 한 달에 한 번 동료에게 감사 메시지를 보내면 팀 분위기가 한층 밝아집니다.',1,1,'2025-11-04 07:18:49','2025-11-08 21:03:24'),(4,'corp','두 번째 글 – 폭 200 px 환경에서 줄바꿈 테스트','이 글은 일부러 많은 텍스트를 포함해 줄바꿈이 여러 번 일어나도록 작성되었습니다. Grid 안이나 좌우 패딩이 큰 카드 레이아웃에서도 Column 의 세로 길이가 자동으로 확장되는지 확인하기 위한 샘플 문단입니다. 텍스트 길이를 마음껏 늘려도 RenderFlex overflow 는 발생하지 않습니다!',2,1,'2025-11-04 07:18:49','2025-11-04 07:18:49'),(5,'user','테스트 입니다','러ㅏㅇ니렁나ㅣ러ㅣㅇ나러;ㅁ\n렁ㄴ러핑나퍼ㅣㅇㄴ퍼\n퍼ㅏㅣ어파ㅣㅇ넢ㅇㄴㅁ\nㅓ파엎\nㅇㄴ퍼ㅏㅇㄴ퍼팡ㅁ\nㅓ팡\n퍼ㅏㅇ퍼ㅏㅇㅁㄴ\n펑ㅁㅍㅇ\nㅁㄴ',0,1,'2025-11-04 07:19:07','2025-11-04 07:19:07');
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
) ENGINE=InnoDB AUTO_INCREMENT=55 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `company`
--

LOCK TABLES `company` WRITE;
/*!40000 ALTER TABLE `company` DISABLE KEYS */;
INSERT INTO `company` VALUES (1,'11','123',0,0,0,0,NULL,'11','일반 서비스업','1108134859','11','321','321',NULL,3,'pending','11','2025-02-06 07:08:44',NULL,NULL,NULL,'corp000000001',0,4,NULL,NULL,NULL),(4,'22','22',0,0,0,0,NULL,'22','일반 서비스업','1108134859','22','22','22',NULL,3,'pending','22','2025-02-07 08:36:11',NULL,NULL,NULL,'corp000000004',0,11,NULL,NULL,NULL),(5,'bb','123',0,0,0,0,NULL,'상주','음식점업','1108134859','123456','전남 순천시 북정4길 63','321',NULL,3,'pending','권상주','2025-02-19 07:27:29',NULL,NULL,NULL,'corp000000005',0,0,NULL,NULL,NULL),(6,'rr','123',0,0,0,0,NULL,'하이볼주','음식점업','1108134859','15444825','서울 종로구 경교장길 5','21',NULL,3,'pending','하이볼','2025-02-20 08:11:48',NULL,NULL,NULL,'corp000000006',0,0,NULL,NULL,NULL),(7,'77','77',0,0,0,0,NULL,'77','일반 서비스업','1108134859','77','656','65',NULL,3,'pending','77','2025-02-27 08:13:15',NULL,NULL,NULL,'corp000000007',0,7,NULL,NULL,NULL),(8,'00','00',0,0,0,0,NULL,'00','일반 서비스업','1108134859','00','gfdg','gfdgdg',NULL,3,'pending','0000','2025-02-27 08:21:28',NULL,NULL,NULL,'corp000000008',0,14,NULL,NULL,NULL),(9,'test','123',0,0,0,0,NULL,'321','일반 서비스업','1108134859','32125543','서울 성동구 한림말길 4','321',NULL,3,'pending','123','2025-03-04 05:12:44',NULL,NULL,NULL,'corp000000009',0,0,NULL,NULL,NULL),(10,'qq','123',0,0,0,0,NULL,'gfdgf','일반 서비스업','1108134859','321531','서울 성북구 동소문로 264-1','321',NULL,3,'pending','qq','2025-03-04 05:53:54',NULL,NULL,NULL,'corp000000010',0,0,NULL,NULL,NULL),(11,'ww','123',0,0,0,0,NULL,'ggfdg','일반 서비스업','1108134859','321421231','서울 성북구 동소문로 260','321',NULL,3,'pending','3213','2025-03-04 05:55:56',NULL,NULL,NULL,'corp000000011',0,0,NULL,NULL,NULL),(12,'ww_1','123',0,0,0,0,NULL,'ggfdg','일반 서비스업','1108134859','321421231','서울 성북구 동소문로 260','321',NULL,3,'pending','3213','2025-03-04 06:01:32',NULL,NULL,NULL,'corp000000012',0,0,NULL,NULL,NULL),(13,'ww_2','123',0,0,0,0,NULL,'ggfdg','일반 서비스업','1108134859','321421231','서울 성북구 동소문로 260','321',NULL,3,'pending','3213','2025-03-04 06:01:54',NULL,NULL,NULL,'corp000000013',0,0,NULL,NULL,NULL),(14,'aa','123',0,0,0,0,NULL,'321','일반 서비스업','1108134859','32131','서울 성동구 난계로 67','321',NULL,3,'pending','123','2025-03-04 06:02:25',NULL,NULL,NULL,'corp000000014',0,0,NULL,NULL,NULL),(15,'zz','123',0,0,0,0,NULL,'123','일반 서비스업','1108134859','42131','대전 유성구 라온1길 61','321',NULL,3,'pending','zz','2025-03-04 06:25:53',NULL,NULL,NULL,'corp000000015',0,0,NULL,NULL,NULL),(16,'ss','23',0,0,0,0,NULL,'gfdfg','일반 서비스업','1108134859','444123','서울 성동구 난계로 67','321',NULL,3,'pending','123','2025-03-04 06:34:21',NULL,NULL,NULL,'corp000000016',0,5,NULL,NULL,NULL),(17,'xx','123',0,0,0,0,NULL,'123','일반 서비스업','1108134859','42131','서울 성동구 난계로 67','3213',NULL,3,'pending','123','2025-03-04 06:38:01',NULL,NULL,NULL,'corp000000017',0,0,NULL,NULL,NULL),(18,'bb_1','123',0,0,0,0,NULL,'gdrg','일반 서비스업','1108134859','352432','서울 성동구 난계로 67','3432',NULL,3,'pending','123','2025-03-04 06:40:18',NULL,NULL,NULL,'corp000000018',0,0,NULL,NULL,NULL),(19,'hh','123',0,0,0,0,NULL,'hhh','일반 서비스업','1108134859','1111231','hgfhf','gtre',NULL,3,'pending','123','2025-03-21 05:55:13',NULL,NULL,NULL,'corp000000019',0,0,NULL,NULL,NULL),(20,'jj','123',0,0,0,0,NULL,'42321','일반 서비스업','1108134859','54546','gfdg','rtet',NULL,3,'pending','123','2025-03-21 06:14:52',NULL,NULL,NULL,'corp000000020',0,0,NULL,NULL,NULL),(21,'bb_2','123',0,0,0,0,NULL,'vbc','일반 서비스업','1108134859','4343','nbvnvn','hghfg',NULL,3,'pending','gfgb','2025-03-21 06:19:10',NULL,NULL,NULL,'corp000000021',0,0,NULL,NULL,NULL),(22,'ll','123',0,0,0,0,NULL,'123gf','일반 서비스업','1108134859','15465132','6546','hgfh',NULL,3,'pending','yrfg','2025-03-21 06:19:48',NULL,NULL,NULL,'corp000000022',0,0,NULL,NULL,NULL),(23,'ii','123',0,0,0,0,NULL,'1hgh','일반 서비스업','1108134859','231412','tuyt','656',NULL,3,'pending','iouy','2025-03-21 06:23:02',NULL,NULL,NULL,'corp000000023',0,0,NULL,NULL,NULL),(24,'567','123',0,0,0,0,NULL,'567','일반 서비스업','1108134859','5643543543','4324','43242',NULL,3,'pending','567','2025-03-25 06:56:00',NULL,NULL,NULL,'corp000000024',0,7,NULL,NULL,NULL),(25,'890','123',0,0,0,0,NULL,'890000','일반 서비스업','1108134859','16001120','7657','865856',NULL,3,'pending','890','2025-03-26 02:43:15',NULL,NULL,NULL,'corp000000025',0,4,NULL,NULL,NULL),(26,'qa','123',0,0,0,0,NULL,'123','일반 서비스업','1108134859','321','5435','1312',NULL,3,'pending','123','2025-03-26 04:47:34',NULL,NULL,NULL,'corp000000026',0,6,NULL,NULL,NULL),(27,'qa1','123',0,0,0,0,NULL,'321','일반 서비스업','1108134851','321','5464','754654',NULL,3,'pending','123','2025-03-26 04:58:13',NULL,NULL,NULL,'corp000000027',0,8,NULL,NULL,NULL),(28,'qa2','123',0,0,0,0,NULL,'13421','일반 서비스업','1108134852','321421','43242','321321',NULL,3,'pending','3213','2025-03-26 05:17:19',NULL,NULL,NULL,'corp000000028',0,5,NULL,NULL,NULL),(29,'123','$2b$10$TdjdJP43ZhwGxJFumX29QekYJbdInlYgpIdXsOnxc31OMVxrfX/Qa',0,0,0,0,NULL,'권상주의 백두산맥 김치찜','음식점업','1108134853','421321','서울 강남구 테헤란로 440','14층',NULL,3,'pending','321423','2025-03-27 05:29:30',NULL,NULL,NULL,'corp000000029',0,5,NULL,NULL,NULL),(30,'lll','123',0,0,0,0,NULL,'123','일반 서비스업','1108134854','3214213','서울 종로구 팔판길 1-6','42321',NULL,3,'pending','123','2025-04-01 07:43:22',NULL,NULL,NULL,'corp000000030',0,2,NULL,NULL,NULL),(31,'aaa','123',0,0,0,0,NULL,'aw12','일반 서비스업','1108134855','123421','서울 종로구 팔판길 1-8','423',NULL,3,'pending','aaa','2025-04-01 07:52:53',NULL,NULL,NULL,'corp000000031',0,4,NULL,NULL,NULL),(32,'xxx','123',0,0,0,0,NULL,'2g43','일반 서비스업','1108134856','3214','서울 종로구 종로 1','53432',NULL,3,'pending','xxx','2025-04-02 06:09:53',NULL,NULL,NULL,'corp000000032',0,0,NULL,NULL,NULL),(33,'aaa_1','123',0,0,0,0,NULL,'1dds','일반 서비스업','1108134857','156456','서울 종로구 북촌로 31-4','3231',NULL,3,'pending','2313','2025-04-02 06:25:16',NULL,NULL,NULL,'corp000000033',0,0,NULL,NULL,NULL),(34,'qaz','123',0,0,0,0,NULL,'qa','일반 서비스업','1108134858','44164512','서울 종로구 종로 1','321',NULL,3,'pending','qa','2025-04-02 06:26:16',NULL,NULL,NULL,'corp000000034',0,3,NULL,NULL,NULL),(35,'dfg','123',0,0,0,0,NULL,'gtggb','일반 서비스업','1108134859','11545132','서울 강남구 테헤란로87길 46','2',NULL,3,'pending','grvbvb','2025-04-10 15:46:50',NULL,NULL,NULL,NULL,0,22,NULL,NULL,NULL),(36,'asdf','123',0,0,0,0,NULL,'파별천리','일반 서비스업','1108134860','15227859','서울 강남구 봉은사로 524','1',NULL,3,'pending','자라','2025-04-16 01:40:40',NULL,NULL,NULL,NULL,0,8,NULL,NULL,NULL),(37,'aaq','123',0,0,0,0,NULL,'321','일반 서비스업','1108134861','3213','fdsf','fdsfds',NULL,3,'pending','123','2025-04-16 05:36:44',NULL,NULL,NULL,NULL,0,4,NULL,NULL,NULL),(38,'aa1','123',0,0,0,0,NULL,'2313','일반 서비스업','1108134862','fdsfdsfg','bvcb','bvcbvc',NULL,3,'pending','fdfds','2025-04-24 05:20:38',NULL,NULL,NULL,NULL,0,2,NULL,NULL,NULL),(39,'aa2','123',0,0,0,0,NULL,'b07898','일반 서비스업','1108134863','453252','서울 강남구 테헤란로 517','3',NULL,3,'pending','gfgdf','2025-04-24 09:33:05',NULL,NULL,NULL,NULL,0,9,NULL,NULL,NULL),(40,'mysadboy','cho2251!',0,0,0,0,NULL,'잡팅','일반 서비스업','7408800479','01094744238','ㅅㅇ','ㅇㅇ',NULL,3,'pending','조관제','2025-04-25 06:22:10',NULL,NULL,NULL,NULL,0,0,NULL,NULL,NULL),(41,'aa3','123',0,0,0,0,NULL,'dk','일반 서비스업','1108134864','18440934','dmdm','rkdkr',NULL,3,'pending','dmdk12321','2025-04-25 06:29:00',NULL,NULL,NULL,NULL,0,5,NULL,NULL,NULL),(42,'qaz_1','123',0,0,0,0,NULL,'qaz','일반 서비스업','1108134865','441645','서울 종로구 종로 1','321',NULL,3,'pending','qaz11','2025-05-08 05:48:57',NULL,NULL,NULL,NULL,0,0,NULL,NULL,NULL),(43,'as','$2b$10$tmNLVt5AKIDR22/7.LWgXe4qtADVYLf5EwJWCFQ4EOKAXIgf8Gofu',0,0,0,0,NULL,'333f','일반 서비스업','1108134866','15586598','경기 성남시 분당구 대왕판교로606번길 45','231',NULL,3,'pending','dvcas','2025-06-02 05:25:00',NULL,NULL,NULL,NULL,0,31,NULL,NULL,NULL),(47,'aqwdsc','@@as524624',1,1,1,0,'2025-09-16 18:00:53','잇랩','일반 서비스업','8038803290','','부산 해운대구 APEC로 17','aaa','company/proof/46/46-1758000156498-c422128c-af80-4d09-b384-b3cbc24e4f87-______-original.pdf',3,'pending','이승주','2025-09-16 09:37:25',NULL,NULL,NULL,NULL,0,14,'asdwq','01092931648','2000-01-01'),(48,'tree11','Strike!23',1,1,1,0,'2025-09-24 15:56:33','가가멜','일반 서비스업','1208147521','','경기 성남시 분당구 판교역로 4','12','',3,'pending','가멜','2025-09-24 06:59:49',NULL,NULL,NULL,NULL,0,0,'이장호','01032128229','1989-08-20'),(49,'qwe','$2b$10$RimP52znCXNNyTLkrBJBteblckyPTBKujxe7r6XXutETqwWTVKQWy',1,1,1,1,'2025-09-24 15:56:33','잇랩','일반 서비스업','8038803293','','경기 성남시 분당구 판교역로 4','33',NULL,0,'pending','이장호','2025-11-06 09:59:49',NULL,NULL,NULL,NULL,0,0,'이장호','01032128229','1989-08-20');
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
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_corp_ad` (`corp_id`,`ad_type`),
  UNIQUE KEY `uniq_active_ad` (`ad_type`),
  CONSTRAINT `fk_active_ads_corp` FOREIGN KEY (`corp_id`) REFERENCES `corp_information` (`corp_id`)
) ENGINE=InnoDB AUTO_INCREMENT=18 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_active_ads`
--

LOCK TABLES `corp_active_ads` WRITE;
/*!40000 ALTER TABLE `corp_active_ads` DISABLE KEYS */;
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
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_corp_feature` (`corp_id`,`feature_type`),
  KEY `idx_corp_expires` (`corp_id`,`expires_at`),
  CONSTRAINT `fk_caf_corp` FOREIGN KEY (`corp_id`) REFERENCES `corp_information` (`corp_id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_active_features`
--

LOCK TABLES `corp_active_features` WRITE;
/*!40000 ALTER TABLE `corp_active_features` DISABLE KEYS */;
INSERT INTO `corp_active_features` VALUES (1,43,'SEARCH_UNLOCK','2025-08-21 07:58:18.000','2025-11-13 08:52:15.000');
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
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_ad_expiry_pending_broadcasts`
--

LOCK TABLES `corp_ad_expiry_pending_broadcasts` WRITE;
/*!40000 ALTER TABLE `corp_ad_expiry_pending_broadcasts` DISABLE KEYS */;
INSERT INTO `corp_ad_expiry_pending_broadcasts` VALUES (1,1,'A','2025-11-05 02:12:04','2025-11-05 03:20:00',1,0,'2025-11-05 02:20:00'),(2,4,'B','2025-11-05 02:12:05','2025-11-05 03:20:00',1,0,'2025-11-05 02:20:00'),(3,1,'A','2025-11-05 11:12:04','2025-11-05 12:20:00',1,0,'2025-11-05 11:20:00'),(4,4,'B','2025-11-05 11:12:05','2025-11-05 12:20:00',1,0,'2025-11-05 11:20:00');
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
  PRIMARY KEY (`id`),
  KEY `corp_id` (`corp_id`),
  CONSTRAINT `corp_coin_use_logs_ibfk_1` FOREIGN KEY (`corp_id`) REFERENCES `corp_information` (`corp_id`)
) ENGINE=InnoDB AUTO_INCREMENT=108 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_coin_use_logs`
--

LOCK TABLES `corp_coin_use_logs` WRITE;
/*!40000 ALTER TABLE `corp_coin_use_logs` DISABLE KEYS */;
INSERT INTO `corp_coin_use_logs` VALUES (6,34,'coin_2000',300,'2025-05-22 15:19:07','A상품',200),(7,29,'coin_2000',300,'2025-05-22 15:19:07','A상품',200),(8,43,'coin_2000',300,'2025-06-25 05:57:09','A상품',19700),(9,43,'coin_2000',200,'2025-06-25 06:23:42','blind_open',19500),(10,43,'coin_2000',200,'2025-06-25 06:31:37','blind_open',19300),(11,43,'coin_2000',300,'2025-06-25 06:54:33','검색 열기',19000),(12,43,'coin_2000',300,'2025-06-25 09:12:03','검색 열기',18700),(13,43,'coin_2000',200,'2025-06-25 09:17:04','blind_open',18500),(14,43,'coin_2000',200,'2025-06-25 09:24:31','A광고',18300),(15,43,'coin_2000',300,'2025-06-25 09:24:49','검색 열기',18000),(16,43,'coin_2000',200,'2025-06-25 09:25:06','blind_open',17800),(17,43,'corp_ad_A',200,'2025-06-25 09:32:43','A광고',17600),(19,43,'coin_2000',200,'2025-06-25 09:33:13','blind_open',17100),(22,43,'coin_2000',200,'2025-06-25 09:52:05','blind_open',16400),(24,34,'corp_ad_B',150,'2025-06-26 05:31:46','B광고',19850),(28,41,'corp_ad_C',100,'2025-06-26 06:06:15','C광고',100),(31,43,'coin_2000',200,'2025-07-01 11:37:14','blind_open',15600),(32,43,'coin_2000',200,'2025-07-02 08:37:46','blind_open',15400),(33,43,'coin_2000',200,'2025-07-02 08:37:47','blind_open',15200),(34,43,'coin_2000',200,'2025-07-02 08:37:55','blind_open',15000),(35,43,'coin_2000',200,'2025-07-03 07:32:43','blind_open',14800),(36,43,'coin_2000',200,'2025-07-03 07:33:16','blind_open',14600),(37,43,'coin_2000',200,'2025-07-03 07:33:16','blind_open',14400),(38,43,'coin_2000',200,'2025-07-03 07:38:25','blind_open',14200),(39,43,'coin_2000',200,'2025-07-03 07:38:26','blind_open',14000),(40,43,'coin_2000',200,'2025-07-03 07:38:49','blind_open',13800),(41,43,'coin_2000',200,'2025-07-03 07:38:50','blind_open',13600),(42,43,'coin_2000',200,'2025-07-03 07:46:45','blind_open',13400),(43,43,'coin_2000',200,'2025-07-03 07:46:46','blind_open',13200),(44,43,'coin_2000',200,'2025-07-03 07:52:01','blind_open',13000),(45,43,'coin_2000',200,'2025-07-09 07:09:40','blind_open',12800),(46,43,'coin_2000',200,'2025-07-09 07:09:41','blind_open',12600),(47,43,'coin_2000',200,'2025-07-09 07:13:05','blind_open',12400),(48,43,'coin_2000',200,'2025-07-09 07:13:07','blind_open',12200),(49,43,'coin_2000',200,'2025-07-09 07:13:08','blind_open',12000),(50,43,'coin_2000',200,'2025-07-09 07:13:10','blind_open',11800),(53,43,'corp_ad_B',150,'2025-08-05 06:04:02','B광고',11050),(54,43,'corp_ad_A',200,'2025-08-05 06:27:41','A광고',10850),(55,43,'corp_ad_B',150,'2025-08-05 06:27:42','B광고',10700),(56,43,'corp_ad_B',150,'2025-08-05 06:46:26','B광고',10550),(57,43,'coin_2000',200,'2025-08-06 07:54:57','blind_open',10350),(58,43,'coin_2000',200,'2025-08-06 07:54:59','blind_open',10150),(59,43,'coin_2000',200,'2025-08-06 07:55:01','blind_open',9950),(60,43,'coin_2000',200,'2025-08-06 07:55:03','blind_open',9750),(61,43,'coin_2000',200,'2025-08-06 07:55:05','blind_open',9550),(62,43,'coin_2000',200,'2025-08-07 05:38:23','blind_open',9350),(63,43,'coin_2000',200,'2025-08-07 05:38:24','blind_open',9150),(64,43,'coin_2000',200,'2025-08-07 05:38:25','blind_open',8950),(65,43,'coin_2000',200,'2025-08-07 05:38:26','blind_open',8750),(66,43,'coin_2000',200,'2025-08-08 05:30:02','blind_open',8550),(67,43,'coin_2000',200,'2025-08-08 05:30:05','blind_open',8350),(68,43,'coin_2000',200,'2025-08-08 05:30:06','blind_open',8150),(69,43,'coin_2000',200,'2025-08-08 05:43:11','blind_open',7950),(70,43,'coin_2000',200,'2025-08-08 05:43:14','blind_open',7750),(71,43,'coin_2000',200,'2025-08-08 05:43:16','blind_open',7550),(72,43,'coin_2000',200,'2025-08-08 05:54:29','blind_open',7350),(73,43,'coin_2000',200,'2025-08-08 05:54:33','blind_open',7150),(74,43,'coin_2000',200,'2025-08-08 05:54:34','blind_open',6950),(75,43,'coin_2000',200,'2025-08-08 06:04:19','blind_open',6750),(76,43,'coin_2000',200,'2025-08-08 06:04:20','blind_open',6550),(77,43,'coin_2000',200,'2025-08-08 06:04:21','blind_open',6350),(78,43,'coin_2000',200,'2025-08-08 06:04:23','blind_open',6150),(79,43,'coin_2000',200,'2025-08-08 06:04:24','blind_open',5950),(80,43,'coin_2000',200,'2025-08-08 06:05:32','blind_open',5750),(81,43,'coin_2000',200,'2025-08-08 06:05:34','blind_open',5550),(82,43,'coin_2000',200,'2025-08-08 06:05:35','blind_open',5350),(83,43,'coin_2000',200,'2025-08-08 06:05:37','blind_open',5150),(84,43,'coin_2000',200,'2025-08-08 06:26:26','blind_open',4950),(85,43,'coin_2000',200,'2025-08-08 06:26:29','blind_open',4750),(86,43,'coin_2000',200,'2025-08-08 06:26:30','blind_open',4550),(87,43,'coin_2000',200,'2025-08-08 06:26:37','blind_open',4350),(88,43,'coin_2000',200,'2025-08-08 06:26:39','blind_open',4150),(89,43,'coin_2000',200,'2025-08-08 06:31:21','blind_open',3950),(90,43,'coin_2000',200,'2025-08-13 01:56:31','blind_open',3750),(91,43,'coin_2000',200,'2025-08-13 01:56:32','blind_open',3550),(92,43,'coin_2000',200,'2025-08-13 01:56:34','blind_open',3350),(93,43,'coin_2000',200,'2025-08-13 05:05:26','blind_open',3150),(94,43,'coin_2000',200,'2025-08-13 06:22:57','blind_open',2950),(95,43,'coin_2000',200,'2025-08-13 06:23:00','blind_open',2750),(96,43,'coin_2000',200,'2025-08-19 09:37:36','blind_open',2550),(97,43,'coin_2000',200,'2025-08-20 05:54:28','blind_open',2350),(98,43,'coin_2000',200,'2025-08-20 06:06:40','blind_open',2150),(101,43,'search_unlock',300,'2025-08-21 07:32:16','검색 열기',1250),(102,43,'search_unlock',300,'2025-08-21 07:58:18','검색 열기',950),(103,43,'corp_ad_A',200,'2025-08-21 07:59:22','A광고',750),(104,43,'coin_2000',200,'2025-08-21 09:17:25','blind_open',550),(105,1,'corp_ad_A',7000,'2025-10-29 02:00:52','A광고',13000),(106,1,'corp_ad_A',7000,'2025-10-29 02:01:48','A광고',26000),(107,43,'search_unlock',3500,'2025-11-06 08:52:15','검색 열기',97050);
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
  PRIMARY KEY (`id`),
  UNIQUE KEY `order_id` (`order_id`),
  UNIQUE KEY `uk_order` (`order_id`),
  KEY `corp_id` (`corp_id`),
  CONSTRAINT `corp_consumable_purchases_ibfk_1` FOREIGN KEY (`corp_id`) REFERENCES `corp_information` (`corp_id`)
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_consumable_purchases`
--

LOCK TABLES `corp_consumable_purchases` WRITE;
/*!40000 ALTER TABLE `corp_consumable_purchases` DISABLE KEYS */;
INSERT INTO `corp_consumable_purchases` VALUES (5,34,'coin_2000','9',2000,19750,'2025-05-07 07:36:39','MIAGCSqGSIb3DQEHAqCAMIACAQExDzANBglghkgBZQMEAgEFADCABgkqhkiG9w0BBwGggCSABIIBKDGCASQwDwIBAAIBAQQHDAVYY29kZTALAgEBAgEBBAMCAQAwHAIBAgIBAQQUDBJjb20ubmVlZDR1LmpvYnRpbmcwCwIBAwIBAQQDDAEyMBACAQQCAQEECLWH/foMAAAAMBwCAQUCAQEEFHhOcBrcLJT2iCaBIM9LvrCoeculMAoCAQgCAQEEAhYAMB4CAQwCAQEEFhYUMjAyNS0wNS0wN1QwNzozNjozOFowXQIBEQIBAQRVMVMwDAICBqUCAQEEAwIBATAUAgIGpgIBAQQLDAljb2luXzIwMDAwDAICBqcCAQEEAwwBOTAfAgIGqAIBAQQWFhQyMDI1LTA1LTA3VDA3OjM2OjM4WjAeAgEVAgEBBBYWFDQwMDEtMDEtMDFUMDA6MDA6MDBaAAAAAAAAoIIDeDCCA3QwggJcoAMCAQICAQEwDQYJKoZIhvcNAQELBQAwXzERMA8GA1UEAwwIU3RvcmVLaXQxETAPBgNVBAoMCFN0b3JlS2l0MREwDwYDVQQLDAhTdG9yZUtpdDELMAkGA1UEBhMCVVMxFzAVBgkqhkiG9w0BCQEWCFN0b3JlS2l0MB4XDTIwMDQwMTE3NTIzNVoXDTQwMDMyNzE3NTIzNVowXzERMA8GA1UEAwwIU3RvcmVLaXQxETAPBgNVBAoMCFN0b3JlS2l0MREwDwYDVQQLDAhTdG9yZUtpdDELMAkGA1UEBhMCVVMxFzAVBgkqhkiG9w0BCQEWCFN0b3JlS2l0MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA23+QPCxzD9uXJkuTuwr4oSE+yGHZJMheH3U+2pPbMRqRgLm/5QzLPLsORGIm+gQptknnb+Ab5g1ozSVuw3YI9UoLrnp0PMSpC7PPYg/7tLz324ReKOtHDfHti6z1n7AJOKNue8smUAoa4YnRcnYLOUzLT27As1+3lbq5qF1KdKvvb0GlfgmNuj09zXBX2O3v1dp3yJMEHO8JiHhlzoHyjXLnBxpuJhL3MrENuziQawbE/A3llVDNkci6JfRYyYzhcdtKRfMtGZYDVoGmRO51d1tTz3isXbo+X1ArXCmM3cLXKhffIrTX5Hior6htp8HaaC1mzM8pC1As48L75l8SwQIDAQABozswOTAPBgNVHRMBAf8EBTADAQH/MA4GA1UdDwEB/wQEAwIChDAWBgNVHSUBAf8EDDAKBggrBgEFBQcDAzANBgkqhkiG9w0BAQsFAAOCAQEAsgDgPPHo6WK9wNYdQJ5XuTiQd3ZS0qhLcG64Z5n7s4pVn+8dKLhfKtFznzVHN7tG03YQ8vBp7M1imXH5YIqESDjEvYtnJbmrbDNlrdjCmnhID+nMwScNxs9kPG2AWTOMyjYGKhEbjUnOCP9mwEcoS+tawSsJViylqgkDezIx3OiFeEjOwMUSEWoPDK4vBcpvemR/ICx15kyxEtP94x9eDX24WNegfOR/Y6uXmivDKtjQsuHVWg05G29nKKkSg9aHeG2ZvV6zCuCYzvbqw45taeu3QIE9hz1wUdHEXY2l3H9qWBreYHY3Uuz/rBldDBUvig/1icjXKx0e7CuRBac9TzGCAY8wggGLAgEBMGQwXzERMA8GA1UEAwwIU3RvcmVLaXQxETAPBgNVBAoMCFN0b3JlS2l0MREwDwYDVQQLDAhTdG9yZUtpdDELMAkGA1UEBhMCVVMxFzAVBgkqhkiG9w0BCQEWCFN0b3JlS2l0AgEBMA0GCWCGSAFlAwQCAQUAMA0GCSqGSIb3DQEBCwUABIIBAKO6aVCWe+R6nJN7/3FcksUxy1pXaCsAqnzm/eZoKP3FDa4U2Z0XiAiHRJILZqD0y3PXzz5ZuShs38xHiMb1rHALXwxZq3a3cxSFCbDZAqIwVgd28oFZIgiL8xMFFO/dABG2mubXGXTgT3WGfH0s2KpZ4vv6KQsy/CNz45/NmTFPoECL9L9F9jgSYZayJJbQw6rZeAZpQM0h6CtfqLpcmwpazOWqtUDAHg4PgjOs3ZCHYurF6ECoP//JN2bFeP28gVqbb29PaUmZKC+ubC94/MgrACz8N+iEZYR+g88cFUsu3BLP72OyEBfETV1a//wmT4tCb2YgnKAMTtX9hMoe1LAAAAAAAAA='),(9,43,'coin_2000','11',20000,550,'2025-06-25 05:55:58',NULL),(10,41,'coin_2000','12',20000,100,'2025-06-26 06:06:07',NULL),(11,1,'coin_2000','TEST_ORDER_CORP',20000,26000,'2025-10-29 02:00:52','test_receipt'),(13,1,'coin_2000','TEST_RACE_1',20000,20000,'2025-10-29 02:12:04','test'),(14,4,'coin_2000','TEST_RACE_2',20000,20000,'2025-10-29 02:12:04','test'),(15,43,'seed_1200','GPA.3309-1550-1848-60712',1000,96500,'2025-10-30 08:14:21','llmjfaogfmhbaednpgedflgf.AO-J1OxcjVJTUaW_Puo44g7ZXW5jftQnlAqfy0EbwH_3QTCj3fiwuf7489wZcMe9fLykiLW136HFBL0lntZzNwZ4DMU14jym4Q');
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
  CONSTRAINT `user_information_ibfk_1` FOREIGN KEY (`corp_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=100 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_information`
--

LOCK TABLES `corp_information` WRITE;
/*!40000 ALTER TABLE `corp_information` DISABLE KEYS */;
INSERT INTO `corp_information` VALUES (1,1,'10명 이상','10억 이상','2025-02-06 07:09:01','서빙'),(2,2,'30명 이상','10억 미만','2025-02-07 02:30:46','주방보조'),(3,4,'10명 미만','50억 이상','2025-02-07 08:36:22',NULL),(4,7,'10명 미만','30억 이상','2025-02-27 08:13:34',NULL),(5,8,'10명 이상','10억 이상','2025-02-27 08:21:40',NULL),(6,5,'10명 이상','50억 이상','2025-03-04 06:41:05',NULL),(7,16,'10명 이상','10억 미만','2025-03-04 09:12:01',NULL),(8,19,'10명 미만','10억 미만','2025-03-21 05:55:27',NULL),(9,20,'10명 이상','10억 미만','2025-03-21 06:15:51',NULL),(10,22,'30명 이상','10억 미만','2025-03-21 06:20:00',''),(12,23,'10명 이상','10억 이상','2025-03-21 06:23:11','놀이공원/테마파크'),(13,24,'30명 이상','50억 이상','2025-03-25 06:58:14','매장 관리'),(14,25,'30명 이상','10억 이상','2025-03-26 02:45:05','놀이공원/테마파크'),(15,26,'30명 이상','10억 미만','2025-03-26 04:48:02','전시/컨벤션/세미나'),(17,27,'30명 이상','30억 이상','2025-03-26 04:59:09','전시/컨벤션/세미나'),(18,28,'10명 이상','10억 이상','2025-03-26 05:18:18','오픈마켓 관리'),(20,29,'30명 이상','30억 이상','2025-03-27 05:30:48','웹/모바일 디자인'),(21,30,'30명 이상','30억 이상','2025-04-01 07:44:26','서빙'),(22,31,'10명 이상','30억 이상','2025-04-01 07:53:58','서버/시스템 관리'),(23,32,'10명 이상','30억 이상','2025-04-02 06:10:43','전시/컨벤션/세미나'),(26,34,'10명 미만','30억 이상','2025-04-02 06:28:39','프로모션 기획'),(27,35,'30명 이상','50억 이상','2025-04-10 15:48:08','서빙'),(28,36,'10명 미만','10억 이상','2025-04-16 01:42:30','서빙'),(32,37,'10명 이상','50억 이상','2025-04-16 07:22:32','마케팅/광고/홍보'),(34,38,'30명 이상','10억 미만','2025-04-24 06:40:20','매장 관리'),(39,39,'10명 이상','10억 이상','2025-04-24 09:34:08','MD/쇼핑몰 운영'),(40,40,'10명 미만','30억 이상','2025-04-25 06:22:26',''),(41,41,'30명 이상','50억 이상','2025-04-25 06:32:42','고객상담/인바운드'),(81,43,'30명 이상','30억 이상','2025-06-11 05:16:26','매장 관리'),(84,47,'300명 이상','30억 이상','2025-10-22 01:17:13','아이스크림/디저트,휴대폰/전자기기 매장,놀이공원/테마파크');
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
  `corp_introduce` varchar(100) NOT NULL,
  `corp_different` varchar(100) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `corp_id_unique` (`corp_id`),
  KEY `user_id` (`corp_id`),
  CONSTRAINT `corp_intro_ibfk_1` FOREIGN KEY (`corp_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=82 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_intro`
--

LOCK TABLES `corp_intro` WRITE;
/*!40000 ALTER TABLE `corp_intro` DISABLE KEYS */;
INSERT INTO `corp_intro` VALUES (1,1,'11','11'),(3,4,'22','22'),(4,7,'호ㅓ호ㅓㅎ','호ㅓ호ㅓㅗㅎ'),(5,8,'00','00'),(6,16,'fdsfdsv','vdsvdsvds'),(7,24,'ㅎㅎㅇㄹㅎㅇㄹ','ㅠㅍ츞츛ㅍ'),(8,25,'gfgdgdbvcbcbcvb','fewfewfewf'),(10,26,'4324','4324'),(11,27,'vcxvxf','ds'),(13,28,'gdfgdf','gdfg'),(14,29,'ㄹㅇㄴㄹㄴㅍㅊㅌㅍ','ㅍㅊㅌㅍㅊㅌㅍ'),(15,30,'dgfd','gfdbfdb'),(16,31,'vcbc','dfsfdsf'),(17,32,'gfdgdfg','bvcbcvbvc'),(21,35,'nnbnvn','rgegegr'),(22,36,'fjdskfjdsjfdsi3u549823u5892759823jkfdnskjhjkdhfjkdsahfkjdashkfjsnvm,cxnvm,nzkjjhvkdfhkdjshfdxvnbm,xc','fjdslfjdsaufioawenuofcmvnm,cxvnkzsjifdjklsjflksjfdsjfjdsfjkldsjfklsjvklcnxzkvnrieszjfkljsklfcvkcmxzv'),(25,37,'hgfhf','fhf'),(26,38,'fdsfs','cxvcxvcxv'),(31,39,'cxvcx','vcxvcx'),(32,41,'djdke','xkkdld'),(42,34,'bcbvcb12','ewfewfew12'),(53,43,'bvcbvcb12312','bvcbvcbc2121'),(69,47,'가나다 운동 회사','회원들의 건강한 체력을 위한 체력단력 회사 입니다. 우리는 100KG 이상 회원을 70KG으로 만들어 드립니다'),(81,49,'gfdgd','bfdbfdb');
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
  CONSTRAINT `corp_keywords_ibfk_1` FOREIGN KEY (`corp_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=93 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_keywords`
--

LOCK TABLES `corp_keywords` WRITE;
/*!40000 ALTER TABLE `corp_keywords` DISABLE KEYS */;
INSERT INTO `corp_keywords` VALUES (1,1,'개발','E: 외향,S: 감각,T: 사고,J: 판단','사고적인,센치한,논리적인','11',NULL,NULL,'152','슬림탄탄','귀여운','전자담배','가끔 마셔요','천주교','문제 해결 능력','2025-02-06 07:09:44'),(60,7,'블록체인, AI 연구, 보안','I: 내향,S: 감각,T: 사고,P: 인식','사고적인,센치한','ㅏㅓㅘㅗ',NULL,NULL,'172','슬림탄탄','귀여운','비흡연','안 마셔요','무교','문제 해결 능력','2025-02-27 08:14:40'),(62,8,'개발, 보안, AI 연구','E: 외향,S: 감각,T: 사고,P: 인식','사고적인,센치한','000',NULL,NULL,'173','슬림탄탄','귀여운','금연중','즐기는 편','기독교','팀워크/협업','2025-02-27 08:22:19'),(63,24,'데이터 분석, IT 운영','I: 내향,N: 직관,T: 사고,J: 판단','사고적인,센치한','사랑해요',NULL,NULL,'158','보통','귀여운','전자담배','즐기는 편','천주교','문제 해결 능력','2025-03-25 06:58:15'),(64,25,'개발','I: 내향,N: 직관,T: 사고,J: 판단','사고적인,센치한','bfgfgfgfd',NULL,NULL,'165','슬림탄탄','귀여운','비흡연','즐기는 편','기독교','문제 해결 능력','2025-03-26 02:45:05'),(65,26,'데이터 분석','E: 외향,S: 감각,F: 감정,J: 판단','사고적인,센치한,논리적인','4324324',NULL,NULL,'159','보통','섹시한','비흡연','안 마셔요','기독교','팀워크/협업','2025-03-26 04:48:26'),(66,27,'데이터 분석','E: 외향,N: 직관,T: 사고,J: 판단','사고적인','fdsfs',NULL,NULL,'152','보통','귀여운','전자담배','안 마셔요','무교','팀워크/협업','2025-03-26 04:59:09'),(67,28,'데이터 분석','I: 내향,N: 직관,F: 감정,J: 판단','사고적인,센치한','gdgdfgd',NULL,NULL,'173','슬림한','귀여운','전자담배','즐기는 편','기독교','문제 해결 능력','2025-03-26 05:18:18'),(69,29,'개발, 데이터 분석, 보안','I: 내향,S: 감각,F: 감정,P: 인식','사고적인,센치한,논리적인','ㄹㅇㄴㄹㅇㄴㄹㅇㄴ',NULL,NULL,'177','슬림탄탄','귀여운','금연중','즐기는 편','천주교','팀워크/협업','2025-03-27 05:30:49'),(70,30,'개발','I: 내향,N: 직관,T: 사고,P: 인식','사고적인','gdfbdfbdf',NULL,NULL,'175','슬림한','귀여운','금연중','가끔 마셔요','기독교','문제 해결 능력','2025-04-01 07:44:26'),(71,31,'개발, 보안','E: 외향,N: 직관,F: 감정,J: 판단','사고적인','gfdggfd',NULL,NULL,'155','슬림한','귀여운','전자담배','안 마셔요','무교','문제 해결 능력','2025-04-01 07:53:58'),(73,35,'개발, 보안','E: 외향,S: 감각,T: 사고,J: 판단','사고적인,센치한,논리적인','사랑해요',NULL,NULL,'183','슬림한','섹시한','전자담배','즐기는 편','천주교','커뮤니케이션 능력','2025-04-10 15:48:10'),(74,36,'개발, 데이터 분석, 보안','E: 외향,S: 감각,T: 사고,P: 인식','사고적인,센치한','buck;lcxbjlkcvubugifouiofdjgklfjdxlkgjxklbduilgumioxugiojgkldjx;libido;kgjkld;jell;dxjbkxjgklb;dxjgg',NULL,NULL,'179','보통','귀여운','전자담배','즐기는 편','무교','문제 해결 능력','2025-04-16 01:42:31'),(77,37,'보안','E: 외향,N: 직관,T: 사고,J: 판단','사고적인,센치한,논리적인','gfdgdfg',NULL,NULL,'153','보통','섹시한','금연중','안 마셔요','천주교','커뮤니케이션 능력','2025-04-16 07:22:35'),(78,38,'개발, 보안','E: 외향,S: 감각,F: 감정,J: 판단','사고적인,센치한','gfdgdfg',NULL,NULL,'160','보통','섹시한','비흡연','즐기는 편','무교','커뮤니케이션 능력','2025-04-24 06:40:22'),(80,39,'개발','E: 외향,S: 감각,F: 감정,J: 판단','사고적인,센치한,논리적인','ㄹ유ㅠㄹㅇ','ㄹㅇㅎㅇ륲','츅ㅎㄱㄷㅎㄱㄷ','151','보통','귀여운','금연중','가끔 마셔요','무교','문제 해결 능력','2025-04-24 09:34:10'),(81,41,'개발, 보안','I: 내향,S: 감각,F: 감정,P: 인식','사고적인,센치한','dkdkd',NULL,NULL,'168','슬림한','섹시한','비흡연','가끔 마셔요','기독교','커뮤니케이션 능력','2025-04-25 06:32:44'),(88,34,'개발, 데이터 분석, AI 연구','E: 외향,N: 직관,F: 감정,J: 판단','사고적인','vvdfvfd12',NULL,NULL,'156','슬림한','청순한','전자담배','가끔 마셔요','천주교','커뮤니케이션 능력','2025-05-13 05:30:44'),(89,43,'예술/미디어','E: 외향,N: 직관,F: 감정,P: 인식','사고적인,센치한,논리적인','nb1111111','65478','65477','167','슬림탄탄','섹시한','비흡연','금주','기독교','팀워크/협업','2025-06-10 05:06:03'),(91,47,'패션/뷰티','E: 외향,N: 직관','차분한,낙천적인,신뢰적인','','','',NULL,NULL,NULL,NULL,NULL,NULL,NULL,'2025-10-22 01:34:22'),(92,49,NULL,NULL,NULL,'','','',NULL,NULL,NULL,NULL,NULL,NULL,NULL,'2025-11-06 01:36:40');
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
  CONSTRAINT `corp_target_ibfk_1` FOREIGN KEY (`corp_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=168 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `corp_target`
--

LOCK TABLES `corp_target` WRITE;
/*!40000 ALTER TABLE `corp_target` DISABLE KEYS */;
INSERT INTO `corp_target` VALUES (1,1,'여성','경력이있어요','한국인','알바, 정규직, 계약직, 파견직, 인턴','서울 전체','서빙, 매장 관리/판매','1개월','20대,30대,40대','상관없음','협의','과장','재택 근무','월–토 격주','09:00~18:00','연차 15일','4대 보험','2025-02-06 07:09:34'),(3,4,'여성','경력이있어요','일본인','알바, 정규직, 계약직, 파견직, 인턴','서울 전체','호텔/리조트/숙박','1개월','','상관없음','상관없음','대리','지방 사업장','프로젝트 계약 6개월','09:00~18:00','창립기념일','4대 보험','2025-02-07 08:36:42'),(4,7,'상관없어요','경력이있어요','한국인','계약직, 파견직, 정규직, 인턴','경기 전체, 강남구','바리스타, 주방장/조리사, 고객상담/인바운드','3개월','','00-01-01','협의','대리','지방 사업장','월–금 주 5일','09:00~18:00','주말·공휴일','4대 보험','2025-02-27 08:14:26'),(5,8,'여성','경력이있어요','일본인','알바, 정규직, 계약직, 파견직, 인턴','강남구','여행/캠프/레포츠, 쇼핑몰인바운드, 서빙','1개월','','상관없음','상관없음','사원','본사','월–금 주 5일','10:00~19:00','주말·공휴일','식대·간식','2025-02-27 08:22:09'),(6,16,'상관없어요','경력이있어요','일본인','정규직, 알바','계양구','캐셔/카운터, 프로그래머, 방송스텝/촬영보조','6개월 이상','','상관없음','협의','과장','본사','프로젝트 계약 6개월','09:00~18:00','창립기념일','통신비 지원','2025-03-04 09:12:52'),(7,24,'남성','경력이있어요','중국인','알바, 정규직, 계약직, 파견직, 인턴','고성군','공사/건설현장','6개월 이상','','25-03-25','최저시급 이상','대리','재택 근무','월–금 주 5일','09:00~18:00','창립기념일','통신비 지원','2025-03-25 06:58:15'),(8,25,'상관없어요','경력이있어요','중국인','알바, 정규직, 인턴, 파견직, 계약직','강릉시','주방장/조리사, 인테리어/리모델링','5개월','','25-03-26','최저시급 이상','대리','본사','월–토 격주','08:00~17:00','연차 15일','통신비 지원','2025-03-26 02:45:05'),(9,26,'여성','경력이있어요','중국인','','','','1개월','','상관없음','상관없음','과장','지방 사업장','월–금 주 5일','10:00~19:00','연차 15일','4대 보험','2025-03-26 04:48:25'),(10,27,'여성','경력이있어요','한국인','알바, 정규직, 계약직, 파견직, 인턴','동해시','전기/배관/설비','3개월','','25-03-26','협의','사원','재택 근무','프로젝트 계약 6개월','09:00~18:00','주말·공휴일','식대·간식','2025-03-26 04:59:09'),(11,28,'상관없어요','상관없어요','일본인','알바, 정규직, 파견직, 인턴, 계약직','고성군','고객상담/인바운드','3개월','','상관없음','최저시급 이상','과장','재택 근무','월–토 격주','09:00~18:00','연차 15일','식대·간식','2025-03-26 05:18:18'),(13,29,'상관없어요','경력이있어요','일본인','알바, 정규직, 계약직, 파견직, 인턴','서울 전체','서버/시스템 관리','4개월','','상관없음','상관없음','과장','지방 사업장','월–토 격주','09:00~18:00','창립기념일','식대·간식','2025-03-27 05:30:49'),(14,30,'남성','신입이에요','한국인','알바, 파견직, 인턴, 계약직, 정규직','서울 전체','매장 관리','4개월','','상관없음','협의','대리','지방 사업장','프로젝트 계약 6개월','09:00~18:00','연차 15일','식대·간식','2025-04-01 07:44:26'),(15,31,'여성','신입이에요','일본인','알바','서울 전체','방문영업','5개월','','상관없음','상관없음','대리','재택 근무','월–금 주 5일','09:00~18:00','연차 15일','4대 보험','2025-04-01 07:53:58'),(17,35,'상관없어요','경력이있어요','중국인','정규직, 계약직, 파견직','서울 전체','놀이공원/테마파크','6개월 이상','30대','상관없음','최저시급 이상','대리','본사','프로젝트 계약 6개월','08:00~17:00','연차 15일','4대 보험','2025-04-10 15:48:10'),(18,36,'남성','신입이에요','한국인','인턴, 파견직, 계약직, 정규직, 알바','서울 전체','서빙','6개월 이상','30대','상관없음','최저시급 이상','대리','지방 사업장','월–금 주 5일','10:00~19:00','연차 15일','4대 보험','2025-04-16 01:42:31'),(21,37,'남성','상관없어요','일본인','알바, 파견직','동구','피부관리/마사지','3개월','20대','상관없음','최저시급 이상','대리','지방 사업장','월–토 격주','08:00~17:00','주말·공휴일','통신비 지원','2025-04-16 07:22:35'),(22,38,'여성','경력이있어요','한국인','알바, 정규직, 파견직','서울 전체','바이럴/SNS 마케팅','4개월','60대','상관없음','협의','사원','지방 사업장','프로젝트 계약 6개월','10:00~19:00','연차 15일','식대·간식','2025-04-24 06:40:22'),(24,39,'남성','경력이있어요','한국인','계약직, 파견직, 인턴','서울 전체','주방보조/설거지','4개월','40대','상관없음','상관없음','대리','지방 사업장','프로젝트 계약 6개월','10:00~19:00','연차 15일','4대 보험','2025-04-24 09:34:10'),(25,41,'남성','경력이있어요','한국인','알바, 정규직, 계약직','서구','편의점','5개월','50대','상관없음','상관없음','사원','재택 근무','월–토 격주','08:00~17:00','창립기념일','식대·간식','2025-04-25 06:32:43'),(32,34,'여성','경력이있어요','중국인','알바, 정규직, 계약직, 파견직, 인턴','고성군, 인천 전체, 서울 전체','고객상담/인바운드, 회계보조, 제조/가공/조립','2개월','20대','25-05-13','협의','과장','재택 근무','월–토 격주','08:00~17:00','주말·공휴일','4대 보험','2025-05-13 05:30:44'),(33,43,'여성','경력이있어요','2','아르바이트','경기 하남,경기 평택,울산 중구','캐셔/카운터,의류/잡화/쥬얼리,가구/인테리어,영업,운전·운송·배송','1개월','20대.,10대','즉시 가능','협의','과장,주니어 엔지니어','지방 사업장','월–토 격주','2교대','창립기념일,주말·공휴일','식대·간식,통신비 지원','2025-06-04 05:59:29'),(142,47,'상관없어요','경력이있어요','0','정규직','광주 서구,경남 진주,경북 포항','직업훈련 강사,평생교육 강사,중국어/일본어 강사','1개월','30대,20대,10대','한달 내 가능','최저시급 이상','본부장',NULL,'월–금 주 5일','08:00~17:00','주말·공휴일,출산·육아휴직,연차 15일','4대 보험,식대·간식,통신비 지원','2025-10-22 01:26:26'),(165,49,'','',NULL,NULL,NULL,NULL,'',NULL,'','',NULL,NULL,NULL,NULL,NULL,NULL,'2025-11-06 01:36:32');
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
) ENGINE=InnoDB AUTO_INCREMENT=381 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `daily_active_users`
--

LOCK TABLES `daily_active_users` WRITE;
/*!40000 ALTER TABLE `daily_active_users` DISABLE KEYS */;
INSERT INTO `daily_active_users` VALUES (1,'136',NULL,'user','2025-10-31','2025-10-31 03:05:06'),(2,'136',NULL,'user','2025-10-31','2025-10-31 03:05:33'),(3,'136',NULL,'user','2025-10-31','2025-10-31 03:14:09'),(4,'136',NULL,'user','2025-10-31','2025-10-31 03:19:35'),(5,'136',NULL,'user','2025-10-31','2025-10-31 04:00:40'),(6,'136',NULL,'user','2025-10-31','2025-10-31 04:01:11'),(7,'136',NULL,'user','2025-10-31','2025-10-31 04:04:43'),(8,'136',NULL,'user','2025-10-31','2025-10-31 04:07:11'),(9,'136',NULL,'user','2025-10-31','2025-10-31 04:14:08'),(10,'136',NULL,'user','2025-10-31','2025-10-31 04:40:54'),(11,'136',NULL,'user','2025-10-31','2025-10-31 04:43:34'),(12,'136',NULL,'user','2025-10-31','2025-10-31 04:54:50'),(13,'136',NULL,'user','2025-10-31','2025-10-31 04:54:56'),(14,'136',NULL,'user','2025-10-31','2025-10-31 04:55:18'),(15,'136',NULL,'user','2025-10-31','2025-10-31 06:26:58'),(16,'136',NULL,'user','2025-10-31','2025-10-31 06:32:38'),(17,'136',NULL,'user','2025-10-31','2025-10-31 06:32:44'),(18,'136',NULL,'user','2025-10-31','2025-10-31 06:33:04'),(19,'136',NULL,'user','2025-10-31','2025-10-31 06:42:44'),(20,'136',NULL,'user','2025-10-31','2025-10-31 06:45:14'),(21,'136',NULL,'user','2025-10-31','2025-10-31 06:45:40'),(22,'136',NULL,'user','2025-10-31','2025-10-31 06:51:35'),(23,'136',NULL,'user','2025-10-31','2025-10-31 06:54:09'),(24,'136',NULL,'user','2025-10-31','2025-10-31 06:59:27'),(25,'136',NULL,'user','2025-10-31','2025-10-31 06:59:39'),(26,'136',NULL,'user','2025-10-31','2025-10-31 07:05:12'),(27,'136',NULL,'user','2025-10-31','2025-10-31 07:06:29'),(28,'136',NULL,'user','2025-10-31','2025-10-31 07:07:32'),(29,'136',NULL,'user','2025-10-31','2025-10-31 07:07:42'),(30,'136',NULL,'user','2025-10-31','2025-10-31 07:07:53'),(31,'136',NULL,'user','2025-10-31','2025-10-31 07:08:17'),(32,'136',NULL,'user','2025-10-31','2025-10-31 07:08:25'),(33,'136',NULL,'user','2025-10-31','2025-10-31 07:15:56'),(34,'136',NULL,'user','2025-10-31','2025-10-31 07:20:51'),(35,NULL,'43','corp','2025-10-31','2025-10-31 13:07:13'),(36,'136',NULL,'user','2025-10-31','2025-10-31 13:15:08'),(37,NULL,'43','corp','2025-10-31','2025-10-31 13:15:08'),(38,NULL,'29','corp','2025-11-01','2025-11-01 08:22:49'),(39,'62',NULL,'user','2025-11-02','2025-11-02 07:33:45'),(40,'62',NULL,'user','2025-11-02','2025-11-02 07:35:45'),(41,'62',NULL,'user','2025-11-02','2025-11-02 07:54:34'),(42,'62',NULL,'user','2025-11-02','2025-11-02 08:03:08'),(43,NULL,'29','corp','2025-11-02','2025-11-02 09:33:26'),(44,'62',NULL,'user','2025-11-02','2025-11-02 09:49:08'),(45,NULL,'29','corp','2025-11-02','2025-11-02 13:06:13'),(46,NULL,'29','corp','2025-11-02','2025-11-02 13:15:14'),(47,'134',NULL,'user','2025-11-03','2025-11-03 02:21:03'),(48,'134',NULL,'user','2025-11-03','2025-11-03 03:06:37'),(49,'59',NULL,'user','2025-11-03','2025-11-03 04:11:25'),(50,NULL,'43','corp','2025-11-03','2025-11-03 05:38:31'),(51,NULL,'43','corp','2025-11-03','2025-11-03 05:39:56'),(52,NULL,'43','corp','2025-11-03','2025-11-03 05:40:03'),(53,'131',NULL,'user','2025-11-03','2025-11-03 05:49:49'),(54,'131',NULL,'user','2025-11-04','2025-11-04 00:15:34'),(55,'131',NULL,'user','2025-11-04','2025-11-04 00:15:59'),(56,'59',NULL,'user','2025-11-04','2025-11-04 00:41:29'),(57,'59',NULL,'user','2025-11-04','2025-11-04 00:43:50'),(58,'59',NULL,'user','2025-11-04','2025-11-04 00:46:41'),(59,'59',NULL,'user','2025-11-04','2025-11-04 02:37:56'),(60,'59',NULL,'user','2025-11-04','2025-11-04 02:39:05'),(61,'59',NULL,'user','2025-11-04','2025-11-04 02:39:46'),(62,'59',NULL,'user','2025-11-04','2025-11-04 02:44:57'),(63,'59',NULL,'user','2025-11-04','2025-11-04 02:45:23'),(64,'59',NULL,'user','2025-11-04','2025-11-04 02:45:30'),(65,'59',NULL,'user','2025-11-04','2025-11-04 02:46:35'),(66,'59',NULL,'user','2025-11-04','2025-11-04 02:47:58'),(67,'59',NULL,'user','2025-11-04','2025-11-04 02:48:14'),(68,'59',NULL,'user','2025-11-04','2025-11-04 02:48:26'),(69,'59',NULL,'user','2025-11-04','2025-11-04 02:49:02'),(70,'59',NULL,'user','2025-11-04','2025-11-04 02:51:20'),(71,'59',NULL,'user','2025-11-04','2025-11-04 02:55:01'),(72,'59',NULL,'user','2025-11-04','2025-11-04 02:55:30'),(73,'59',NULL,'user','2025-11-04','2025-11-04 02:55:58'),(74,'59',NULL,'user','2025-11-04','2025-11-04 02:57:15'),(75,'59',NULL,'user','2025-11-04','2025-11-04 02:59:22'),(76,'59',NULL,'user','2025-11-04','2025-11-04 03:01:57'),(77,'59',NULL,'user','2025-11-04','2025-11-04 03:04:47'),(78,'59',NULL,'user','2025-11-04','2025-11-04 03:04:53'),(79,'59',NULL,'user','2025-11-04','2025-11-04 03:08:13'),(80,'62',NULL,'user','2025-11-04','2025-11-04 03:09:55'),(81,'59',NULL,'user','2025-11-04','2025-11-04 03:10:55'),(82,'59',NULL,'user','2025-11-04','2025-11-04 03:13:36'),(83,'59',NULL,'user','2025-11-04','2025-11-04 03:16:29'),(84,'59',NULL,'user','2025-11-04','2025-11-04 03:18:18'),(85,'59',NULL,'user','2025-11-04','2025-11-04 04:42:11'),(86,'59',NULL,'user','2025-11-04','2025-11-04 04:47:37'),(87,'59',NULL,'user','2025-11-04','2025-11-04 04:52:26'),(88,'59',NULL,'user','2025-11-04','2025-11-04 04:52:52'),(89,'59',NULL,'user','2025-11-04','2025-11-04 04:55:45'),(90,'59',NULL,'user','2025-11-04','2025-11-04 04:56:15'),(91,'59',NULL,'user','2025-11-04','2025-11-04 05:12:33'),(92,'59',NULL,'user','2025-11-04','2025-11-04 05:12:38'),(93,'59',NULL,'user','2025-11-04','2025-11-04 05:13:36'),(94,'59',NULL,'user','2025-11-04','2025-11-04 05:21:22'),(95,'59',NULL,'user','2025-11-04','2025-11-04 05:22:06'),(96,'59',NULL,'user','2025-11-04','2025-11-04 05:22:31'),(97,'59',NULL,'user','2025-11-04','2025-11-04 05:23:51'),(98,'59',NULL,'user','2025-11-04','2025-11-04 05:28:49'),(99,'59',NULL,'user','2025-11-04','2025-11-04 05:29:25'),(100,'59',NULL,'user','2025-11-04','2025-11-04 05:37:16'),(101,'59',NULL,'user','2025-11-04','2025-11-04 05:37:22'),(102,'59',NULL,'user','2025-11-04','2025-11-04 05:37:41'),(103,'59',NULL,'user','2025-11-04','2025-11-04 05:43:57'),(104,'59',NULL,'user','2025-11-04','2025-11-04 05:48:10'),(105,'59',NULL,'user','2025-11-04','2025-11-04 05:50:47'),(106,'59',NULL,'user','2025-11-04','2025-11-04 06:02:26'),(107,'59',NULL,'user','2025-11-04','2025-11-04 06:06:36'),(108,'59',NULL,'user','2025-11-04','2025-11-04 06:29:53'),(109,'59',NULL,'user','2025-11-04','2025-11-04 06:29:59'),(110,'59',NULL,'user','2025-11-04','2025-11-04 06:30:06'),(111,'59',NULL,'user','2025-11-04','2025-11-04 06:30:29'),(112,'59',NULL,'user','2025-11-04','2025-11-04 06:30:34'),(113,'59',NULL,'user','2025-11-04','2025-11-04 06:32:41'),(114,'59',NULL,'user','2025-11-04','2025-11-04 06:32:47'),(115,'59',NULL,'user','2025-11-04','2025-11-04 06:37:37'),(116,'59',NULL,'user','2025-11-04','2025-11-04 06:37:43'),(117,'59',NULL,'user','2025-11-04','2025-11-04 06:42:16'),(118,'59',NULL,'user','2025-11-04','2025-11-04 06:47:12'),(119,'59',NULL,'user','2025-11-04','2025-11-04 06:49:29'),(120,'59',NULL,'user','2025-11-04','2025-11-04 06:52:59'),(121,'59',NULL,'user','2025-11-04','2025-11-04 06:53:09'),(122,NULL,'43','corp','2025-11-04','2025-11-04 06:55:33'),(123,'59',NULL,'user','2025-11-04','2025-11-04 06:59:04'),(124,'59',NULL,'user','2025-11-04','2025-11-04 06:59:22'),(125,'59',NULL,'user','2025-11-04','2025-11-04 06:59:48'),(126,'59',NULL,'user','2025-11-04','2025-11-04 07:03:05'),(127,NULL,'43','corp','2025-11-04','2025-11-04 07:05:12'),(128,NULL,'43','corp','2025-11-04','2025-11-04 07:17:17'),(129,NULL,'43','corp','2025-11-04','2025-11-04 07:17:23'),(130,NULL,'43','corp','2025-11-04','2025-11-04 07:19:09'),(131,NULL,'43','corp','2025-11-04','2025-11-04 07:19:20'),(132,'59',NULL,'user','2025-11-04','2025-11-04 07:21:46'),(133,'59',NULL,'user','2025-11-04','2025-11-04 07:24:01'),(134,'59',NULL,'user','2025-11-04','2025-11-04 07:26:08'),(135,'59',NULL,'user','2025-11-04','2025-11-04 07:27:22'),(136,'59',NULL,'user','2025-11-04','2025-11-04 07:30:23'),(137,'59',NULL,'user','2025-11-04','2025-11-04 07:31:09'),(138,NULL,'43','corp','2025-11-04','2025-11-04 07:42:41'),(139,NULL,'43','corp','2025-11-04','2025-11-04 07:45:17'),(140,NULL,'43','corp','2025-11-04','2025-11-04 08:23:41'),(141,NULL,'43','corp','2025-11-04','2025-11-04 08:24:50'),(142,NULL,'43','corp','2025-11-04','2025-11-04 08:41:20'),(143,NULL,'43','corp','2025-11-04','2025-11-04 08:41:33'),(144,NULL,'43','corp','2025-11-04','2025-11-04 08:51:02'),(145,NULL,'43','corp','2025-11-04','2025-11-04 08:54:44'),(146,NULL,'43','corp','2025-11-04','2025-11-04 08:56:45'),(147,NULL,'43','corp','2025-11-04','2025-11-04 08:58:31'),(148,'62',NULL,'user','2025-11-04','2025-11-04 13:01:47'),(149,'62',NULL,'user','2025-11-04','2025-11-04 13:02:03'),(150,'62',NULL,'user','2025-11-04','2025-11-04 13:10:22'),(151,'62',NULL,'user','2025-11-04','2025-11-04 13:10:43'),(152,'62',NULL,'user','2025-11-04','2025-11-04 13:25:08'),(153,'62',NULL,'user','2025-11-04','2025-11-04 13:34:18'),(154,'59',NULL,'user','2025-11-04','2025-11-04 14:52:50'),(155,NULL,'43','corp','2025-11-05','2025-11-05 00:56:50'),(156,'59',NULL,'user','2025-11-05','2025-11-05 00:56:59'),(157,'59',NULL,'user','2025-11-05','2025-11-05 00:57:49'),(158,NULL,'43','corp','2025-11-05','2025-11-05 01:00:33'),(159,NULL,'43','corp','2025-11-05','2025-11-05 01:00:59'),(160,NULL,'43','corp','2025-11-05','2025-11-05 01:05:24'),(161,NULL,'43','corp','2025-11-05','2025-11-05 01:07:10'),(162,'59',NULL,'user','2025-11-05','2025-11-05 01:14:50'),(163,'59',NULL,'user','2025-11-05','2025-11-05 01:17:43'),(164,'59',NULL,'user','2025-11-05','2025-11-05 01:19:39'),(165,'59',NULL,'user','2025-11-05','2025-11-05 01:24:27'),(166,'59',NULL,'user','2025-11-05','2025-11-05 01:30:38'),(167,'59',NULL,'user','2025-11-05','2025-11-05 01:32:10'),(168,'59',NULL,'user','2025-11-05','2025-11-05 01:34:06'),(169,NULL,'43','corp','2025-11-05','2025-11-05 01:46:28'),(170,NULL,'43','corp','2025-11-05','2025-11-05 01:55:57'),(171,NULL,'43','corp','2025-11-05','2025-11-05 01:58:43'),(172,NULL,'43','corp','2025-11-05','2025-11-05 01:59:59'),(173,NULL,'43','corp','2025-11-05','2025-11-05 02:02:13'),(174,NULL,'43','corp','2025-11-05','2025-11-05 02:02:49'),(175,NULL,'43','corp','2025-11-05','2025-11-05 02:04:13'),(176,NULL,'43','corp','2025-11-05','2025-11-05 02:06:12'),(177,NULL,'43','corp','2025-11-05','2025-11-05 02:08:31'),(178,NULL,'43','corp','2025-11-05','2025-11-05 02:13:53'),(179,NULL,'43','corp','2025-11-05','2025-11-05 02:15:51'),(180,'59',NULL,'user','2025-11-05','2025-11-05 02:48:03'),(181,'59',NULL,'user','2025-11-05','2025-11-05 02:49:10'),(182,'59',NULL,'user','2025-11-05','2025-11-05 02:50:13'),(183,'59',NULL,'user','2025-11-05','2025-11-05 02:50:25'),(184,'59',NULL,'user','2025-11-05','2025-11-05 02:54:03'),(185,'59',NULL,'user','2025-11-05','2025-11-05 02:54:38'),(186,'59',NULL,'user','2025-11-05','2025-11-05 04:27:40'),(187,'59',NULL,'user','2025-11-05','2025-11-05 04:27:49'),(188,'62',NULL,'user','2025-11-05','2025-11-05 06:16:36'),(189,'62',NULL,'user','2025-11-05','2025-11-05 06:17:44'),(190,'139',NULL,'user','2025-11-05','2025-11-05 07:29:15'),(191,'62',NULL,'user','2025-11-05','2025-11-05 07:41:43'),(192,'62',NULL,'user','2025-11-05','2025-11-05 07:44:53'),(193,'139',NULL,'user','2025-11-05','2025-11-05 07:48:49'),(194,'139',NULL,'user','2025-11-05','2025-11-05 07:49:01'),(195,'62',NULL,'user','2025-11-05','2025-11-05 07:52:22'),(196,'62',NULL,'user','2025-11-05','2025-11-05 08:18:02'),(197,'139',NULL,'user','2025-11-05','2025-11-05 08:19:10'),(198,'139',NULL,'user','2025-11-05','2025-11-05 08:19:45'),(199,'139',NULL,'user','2025-11-05','2025-11-05 08:20:48'),(200,'62',NULL,'user','2025-11-05','2025-11-05 08:22:46'),(201,'139',NULL,'user','2025-11-05','2025-11-05 08:22:51'),(202,'62',NULL,'user','2025-11-05','2025-11-05 08:24:54'),(203,'139',NULL,'user','2025-11-05','2025-11-05 08:25:00'),(204,'139',NULL,'user','2025-11-05','2025-11-05 08:26:58'),(205,'139',NULL,'user','2025-11-05','2025-11-05 08:30:19'),(206,'62',NULL,'user','2025-11-05','2025-11-05 08:30:45'),(207,'139',NULL,'user','2025-11-05','2025-11-05 08:30:51'),(208,'139',NULL,'user','2025-11-05','2025-11-05 08:31:05'),(209,'62',NULL,'user','2025-11-05','2025-11-05 08:32:07'),(210,'139',NULL,'user','2025-11-05','2025-11-05 08:32:13'),(211,'62',NULL,'user','2025-11-05','2025-11-05 08:38:28'),(212,'139',NULL,'user','2025-11-05','2025-11-05 08:38:28'),(213,'139',NULL,'user','2025-11-05','2025-11-05 08:38:34'),(214,'139',NULL,'user','2025-11-05','2025-11-05 08:40:50'),(215,'62',NULL,'user','2025-11-05','2025-11-05 08:40:51'),(216,'139',NULL,'user','2025-11-05','2025-11-05 08:41:02'),(217,'139',NULL,'user','2025-11-05','2025-11-05 08:41:42'),(218,'139',NULL,'user','2025-11-05','2025-11-05 08:45:08'),(219,'59',NULL,'user','2025-11-05','2025-11-05 08:51:11'),(220,'139',NULL,'user','2025-11-05','2025-11-05 08:52:22'),(221,'139',NULL,'user','2025-11-05','2025-11-05 08:54:25'),(222,'59',NULL,'user','2025-11-05','2025-11-05 09:03:05'),(223,'59',NULL,'user','2025-11-05','2025-11-05 11:10:03'),(224,'59',NULL,'user','2025-11-05','2025-11-05 11:13:03'),(225,'139',NULL,'user','2025-11-05','2025-11-05 11:19:57'),(226,'139',NULL,'user','2025-11-05','2025-11-05 11:26:43'),(227,'139',NULL,'user','2025-11-05','2025-11-05 11:29:27'),(228,'139',NULL,'user','2025-11-05','2025-11-05 11:31:57'),(229,'139',NULL,'user','2025-11-05','2025-11-05 11:34:42'),(230,'139',NULL,'user','2025-11-05','2025-11-05 11:38:43'),(231,'139',NULL,'user','2025-11-05','2025-11-05 11:40:33'),(232,'139',NULL,'user','2025-11-05','2025-11-05 11:44:54'),(233,'139',NULL,'user','2025-11-05','2025-11-05 11:46:24'),(234,'139',NULL,'user','2025-11-05','2025-11-05 11:46:34'),(235,'139',NULL,'user','2025-11-05','2025-11-05 12:01:59'),(236,'139',NULL,'user','2025-11-05','2025-11-05 12:11:56'),(237,'139',NULL,'user','2025-11-05','2025-11-05 12:13:44'),(238,'139',NULL,'user','2025-11-05','2025-11-05 12:13:57'),(239,'139',NULL,'user','2025-11-05','2025-11-05 12:15:00'),(240,'139',NULL,'user','2025-11-05','2025-11-05 12:15:13'),(241,'139',NULL,'user','2025-11-05','2025-11-05 12:17:29'),(242,'139',NULL,'user','2025-11-05','2025-11-05 12:21:59'),(243,'139',NULL,'user','2025-11-05','2025-11-05 12:41:46'),(244,'139',NULL,'user','2025-11-05','2025-11-05 12:44:58'),(245,'139',NULL,'user','2025-11-05','2025-11-05 12:45:22'),(246,'139',NULL,'user','2025-11-05','2025-11-05 12:49:00'),(247,'139',NULL,'user','2025-11-05','2025-11-05 12:49:48'),(248,'139',NULL,'user','2025-11-05','2025-11-05 12:50:12'),(249,'139',NULL,'user','2025-11-05','2025-11-05 12:59:32'),(250,'139',NULL,'user','2025-11-05','2025-11-05 13:00:40'),(251,'139',NULL,'user','2025-11-05','2025-11-05 13:02:17'),(252,'139',NULL,'user','2025-11-05','2025-11-05 13:03:13'),(253,'139',NULL,'user','2025-11-05','2025-11-05 13:03:45'),(254,'139',NULL,'user','2025-11-05','2025-11-05 13:04:13'),(255,'139',NULL,'user','2025-11-05','2025-11-05 13:05:27'),(256,'139',NULL,'user','2025-11-05','2025-11-05 13:06:08'),(257,'62',NULL,'user','2025-11-06','2025-11-06 00:56:30'),(258,'139',NULL,'user','2025-11-06','2025-11-06 01:10:59'),(259,'139',NULL,'user','2025-11-06','2025-11-06 01:18:34'),(260,'139',NULL,'user','2025-11-06','2025-11-06 01:20:12'),(261,'59',NULL,'user','2025-11-06','2025-11-06 01:29:10'),(262,NULL,'49','corp','2025-11-06','2025-11-06 01:37:01'),(263,NULL,'49','corp','2025-11-06','2025-11-06 01:37:37'),(264,NULL,'49','corp','2025-11-06','2025-11-06 01:40:09'),(265,'62',NULL,'user','2025-11-06','2025-11-06 01:43:38'),(266,'139',NULL,'user','2025-11-06','2025-11-06 01:43:43'),(267,'139',NULL,'user','2025-11-06','2025-11-06 01:47:28'),(268,'62',NULL,'user','2025-11-06','2025-11-06 01:47:28'),(269,'139',NULL,'user','2025-11-06','2025-11-06 01:54:44'),(270,'62',NULL,'user','2025-11-06','2025-11-06 01:54:45'),(271,'139',NULL,'user','2025-11-06','2025-11-06 02:06:04'),(272,'62',NULL,'user','2025-11-06','2025-11-06 02:06:07'),(273,'139',NULL,'user','2025-11-06','2025-11-06 02:08:23'),(274,'62',NULL,'user','2025-11-06','2025-11-06 02:08:25'),(275,'139',NULL,'user','2025-11-06','2025-11-06 02:47:39'),(276,'62',NULL,'user','2025-11-06','2025-11-06 02:47:40'),(277,'139',NULL,'user','2025-11-06','2025-11-06 02:47:46'),(278,'139',NULL,'user','2025-11-06','2025-11-06 02:57:12'),(279,'139',NULL,'user','2025-11-06','2025-11-06 02:57:53'),(280,NULL,'51','corp','2025-11-06','2025-11-06 03:15:38'),(281,'139',NULL,'user','2025-11-06','2025-11-06 04:42:29'),(282,NULL,'51','corp','2025-11-06','2025-11-06 04:42:29'),(283,'62',NULL,'user','2025-11-06','2025-11-06 04:42:30'),(284,NULL,'51','corp','2025-11-06','2025-11-06 04:42:35'),(285,NULL,'51','corp','2025-11-06','2025-11-06 04:43:00'),(286,NULL,'54','corp','2025-11-06','2025-11-06 05:23:33'),(287,'62',NULL,'user','2025-11-06','2025-11-06 05:36:09'),(288,NULL,'54','corp','2025-11-06','2025-11-06 05:47:20'),(289,NULL,'54','corp','2025-11-06','2025-11-06 05:49:12'),(290,'140',NULL,'user','2025-11-06','2025-11-06 06:20:27'),(291,'140',NULL,'user','2025-11-06','2025-11-06 06:21:36'),(292,'140',NULL,'user','2025-11-06','2025-11-06 06:22:36'),(293,'140',NULL,'user','2025-11-06','2025-11-06 06:27:27'),(294,'140',NULL,'user','2025-11-06','2025-11-06 06:29:14'),(295,'140',NULL,'user','2025-11-06','2025-11-06 06:29:43'),(296,'62',NULL,'user','2025-11-06','2025-11-06 06:30:51'),(297,'62',NULL,'user','2025-11-06','2025-11-06 06:35:45'),(298,'139',NULL,'user','2025-11-06','2025-11-06 06:35:46'),(299,'62',NULL,'user','2025-11-06','2025-11-06 06:37:50'),(300,'139',NULL,'user','2025-11-06','2025-11-06 06:37:51'),(301,'62',NULL,'user','2025-11-06','2025-11-06 06:57:26'),(302,'139',NULL,'user','2025-11-06','2025-11-06 06:57:27'),(303,'139',NULL,'user','2025-11-06','2025-11-06 06:58:21'),(304,'62',NULL,'user','2025-11-06','2025-11-06 06:58:22'),(305,'140',NULL,'user','2025-11-06','2025-11-06 07:06:51'),(306,'140',NULL,'user','2025-11-06','2025-11-06 07:07:23'),(307,'140',NULL,'user','2025-11-06','2025-11-06 07:08:47'),(308,'140',NULL,'user','2025-11-06','2025-11-06 07:09:23'),(309,'140',NULL,'user','2025-11-06','2025-11-06 07:12:47'),(310,'140',NULL,'user','2025-11-06','2025-11-06 07:15:45'),(311,'140',NULL,'user','2025-11-06','2025-11-06 07:22:40'),(312,'140',NULL,'user','2025-11-06','2025-11-06 07:24:10'),(313,'140',NULL,'user','2025-11-06','2025-11-06 07:24:40'),(314,'140',NULL,'user','2025-11-06','2025-11-06 07:25:16'),(315,'140',NULL,'user','2025-11-06','2025-11-06 07:25:29'),(316,'140',NULL,'user','2025-11-06','2025-11-06 07:25:46'),(317,'140',NULL,'user','2025-11-06','2025-11-06 07:43:36'),(318,'140',NULL,'user','2025-11-06','2025-11-06 07:48:56'),(319,'140',NULL,'user','2025-11-06','2025-11-06 07:49:18'),(320,'62',NULL,'user','2025-11-06','2025-11-06 07:50:19'),(321,'140',NULL,'user','2025-11-06','2025-11-06 07:50:19'),(322,'139',NULL,'user','2025-11-06','2025-11-06 07:50:20'),(323,'140',NULL,'user','2025-11-06','2025-11-06 07:50:26'),(324,'140',NULL,'user','2025-11-06','2025-11-06 07:52:37'),(325,'140',NULL,'user','2025-11-06','2025-11-06 07:56:27'),(326,'140',NULL,'user','2025-11-06','2025-11-06 07:59:47'),(327,'140',NULL,'user','2025-11-06','2025-11-06 08:02:25'),(328,'139',NULL,'user','2025-11-06','2025-11-06 08:03:14'),(329,'140',NULL,'user','2025-11-06','2025-11-06 08:03:14'),(330,'62',NULL,'user','2025-11-06','2025-11-06 08:03:14'),(331,'140',NULL,'user','2025-11-06','2025-11-06 08:03:23'),(332,'140',NULL,'user','2025-11-06','2025-11-06 08:05:04'),(333,'62',NULL,'user','2025-11-06','2025-11-06 08:05:06'),(334,'139',NULL,'user','2025-11-06','2025-11-06 08:05:09'),(335,'140',NULL,'user','2025-11-06','2025-11-06 08:05:12'),(336,'140',NULL,'user','2025-11-06','2025-11-06 08:08:37'),(337,'140',NULL,'user','2025-11-06','2025-11-06 08:13:04'),(338,'140',NULL,'user','2025-11-06','2025-11-06 08:14:08'),(339,'62',NULL,'user','2025-11-06','2025-11-06 08:22:11'),(340,'139',NULL,'user','2025-11-06','2025-11-06 08:22:14'),(341,NULL,'43','corp','2025-11-06','2025-11-06 08:25:56'),(342,'62',NULL,'user','2025-11-06','2025-11-06 08:30:54'),(343,'139',NULL,'user','2025-11-06','2025-11-06 08:30:55'),(344,NULL,'43','corp','2025-11-06','2025-11-06 08:30:55'),(345,'140',NULL,'user','2025-11-06','2025-11-06 08:34:45'),(346,'139',NULL,'user','2025-11-06','2025-11-06 08:38:20'),(347,'62',NULL,'user','2025-11-06','2025-11-06 08:38:21'),(348,'140',NULL,'user','2025-11-06','2025-11-06 08:44:12'),(349,'62',NULL,'user','2025-11-06','2025-11-06 08:45:37'),(350,'140',NULL,'user','2025-11-06','2025-11-06 08:48:58'),(351,'62',NULL,'user','2025-11-06','2025-11-06 12:56:04'),(352,'62',NULL,'user','2025-11-06','2025-11-06 13:01:23'),(353,'62',NULL,'user','2025-11-06','2025-11-06 13:21:44'),(354,'62',NULL,'user','2025-11-07','2025-11-07 09:12:25'),(355,'139',NULL,'user','2025-11-07','2025-11-07 10:32:55'),(356,'62',NULL,'user','2025-11-07','2025-11-07 12:45:26'),(357,'139',NULL,'user','2025-11-07','2025-11-07 12:45:27'),(358,'140',NULL,'user','2025-11-07','2025-11-07 12:45:27'),(359,'139',NULL,'user','2025-11-07','2025-11-07 12:45:37'),(360,'62',NULL,'user','2025-11-07','2025-11-07 12:50:10'),(361,'140',NULL,'user','2025-11-07','2025-11-07 12:50:13'),(362,'62',NULL,'user','2025-11-08','2025-11-08 13:10:54'),(363,'62',NULL,'user','2025-11-08','2025-11-08 13:11:24'),(364,'62',NULL,'user','2025-11-08','2025-11-08 14:04:44'),(365,NULL,'29','corp','2025-11-08','2025-11-08 14:06:27'),(366,NULL,'29','corp','2025-11-08','2025-11-08 14:07:46'),(367,NULL,'29','corp','2025-11-08','2025-11-08 15:27:18'),(368,NULL,'29','corp','2025-11-08','2025-11-08 15:40:56'),(369,NULL,'29','corp','2025-11-08','2025-11-08 15:46:40'),(370,NULL,'29','corp','2025-11-08','2025-11-08 17:37:48'),(371,NULL,'29','corp','2025-11-08','2025-11-08 19:05:26'),(372,NULL,'29','corp','2025-11-08','2025-11-08 19:06:35'),(373,NULL,'29','corp','2025-11-08','2025-11-08 19:13:54'),(374,NULL,'29','corp','2025-11-08','2025-11-08 19:54:39'),(375,NULL,'29','corp','2025-11-08','2025-11-08 20:37:50'),(376,NULL,'29','corp','2025-11-09','2025-11-09 04:54:38'),(377,NULL,'29','corp','2025-11-09','2025-11-09 06:59:29'),(378,NULL,'29','corp','2025-11-09','2025-11-09 07:04:18'),(379,'62',NULL,'user','2025-11-09','2025-11-09 09:47:14'),(380,'62',NULL,'user','2025-11-09','2025-11-09 09:49:14');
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
-- Table structure for table `employee_affiliations`
--

DROP TABLE IF EXISTS `employee_affiliations`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `employee_affiliations` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `corp_id` int NOT NULL,
  `affiliation_code` varchar(50) DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  KEY `corp_id` (`corp_id`),
  CONSTRAINT `employee_affiliations_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `employee_affiliations_ibfk_2` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `employee_affiliations`
--

LOCK TABLES `employee_affiliations` WRITE;
/*!40000 ALTER TABLE `employee_affiliations` DISABLE KEYS */;
INSERT INTO `employee_affiliations` VALUES (1,61,29,'corp000000029'),(2,62,29,'corp000000029'),(3,63,29,'corp000000029'),(5,65,29,'corp000000029');
/*!40000 ALTER TABLE `employee_affiliations` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `employee_roles`
--

DROP TABLE IF EXISTS `employee_roles`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `employee_roles` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `corp_id` int NOT NULL,
  `role` enum('일반','매니저','관리자') NOT NULL,
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  KEY `corp_id` (`corp_id`),
  CONSTRAINT `employee_roles_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `employee_roles_ibfk_2` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `employee_roles`
--

LOCK TABLES `employee_roles` WRITE;
/*!40000 ALTER TABLE `employee_roles` DISABLE KEYS */;
INSERT INTO `employee_roles` VALUES (1,61,29,'일반'),(2,62,29,'매니저'),(3,63,29,'관리자'),(5,65,29,'일반');
/*!40000 ALTER TABLE `employee_roles` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `employee_salary`
--

DROP TABLE IF EXISTS `employee_salary`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `employee_salary` (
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
  CONSTRAINT `employee_salary_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `employee_salary_ibfk_2` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `employee_salary`
--

LOCK TABLES `employee_salary` WRITE;
/*!40000 ALTER TABLE `employee_salary` DISABLE KEYS */;
INSERT INTO `employee_salary` VALUES (1,61,29,'시급',15000,0,'2025-04-21 07:36:45'),(2,62,29,'연봉',2800000,100000,'2025-04-02 12:47:18'),(3,63,29,'일급',150000,0,'2025-04-21 04:06:18'),(5,65,29,'시급',13500,0,'2025-04-02 12:47:18');
/*!40000 ALTER TABLE `employee_salary` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `employee_salary_allowances`
--

DROP TABLE IF EXISTS `employee_salary_allowances`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `employee_salary_allowances` (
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
-- Dumping data for table `employee_salary_allowances`
--

LOCK TABLES `employee_salary_allowances` WRITE;
/*!40000 ALTER TABLE `employee_salary_allowances` DISABLE KEYS */;
/*!40000 ALTER TABLE `employee_salary_allowances` ENABLE KEYS */;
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
INSERT INTO `etjob_match_condition` VALUES (1,'62','user','신유민','male',36,'서울시,부산시','fdssfdsf',NULL,'15,000','gdgdg','2025-10-12 09:10:19','2025-10-13 07:29:00'),(11,'29','corp','권상주의 백두산맥 김치찜','none',NULL,'서울 강남구 테헤란로 440','서버/시스템 관리',NULL,'상관없음',NULL,'2025-10-13 07:48:12','2025-10-13 07:49:56'),(13,'123','user','aasdwq','none',25,'서울 강남구','서빙',6,'10000',NULL,'2025-10-27 14:46:17','2025-10-27 14:46:17');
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
INSERT INTO `etjob_match_history` VALUES (1,'62','user','29','corp','match','start','2025-10-12 09:10:19','2025-10-12 09:10:19'),(2,'62','user','29','corp','match','end','2025-10-12 09:10:32','2025-10-12 09:10:32'),(3,'62','user','29','corp','match','cancel','2025-10-12 09:13:30','2025-10-12 09:13:30'),(4,'62','user','29','corp','match','start','2025-10-12 09:13:34','2025-10-12 09:13:34'),(5,'62','user','29','corp','match','end','2025-10-12 09:13:36','2025-10-12 09:13:36'),(6,'62','user','29','corp','match','cancel','2025-10-12 09:13:44','2025-10-12 09:13:44'),(7,'62','user','29','corp','match','start','2025-10-12 09:13:47','2025-10-12 09:13:47'),(8,'62','user','29','corp','match','cancel','2025-10-12 09:14:42','2025-10-12 09:14:42'),(9,'62','user','29','corp','match','start','2025-10-12 09:14:46','2025-10-12 09:14:46'),(10,'62','user','29','corp','match','end','2025-10-12 09:15:05','2025-10-12 09:15:05'),(11,'62','user','29','corp','match','cancel','2025-10-12 09:16:15','2025-10-12 09:16:15'),(12,'62','user','29','corp','match','start','2025-10-12 09:16:19','2025-10-12 09:16:19'),(13,'62','user','29','corp','match','end','2025-10-12 09:16:21','2025-10-12 09:16:21'),(14,'62','user','29','corp','match','cancel','2025-10-12 09:17:59','2025-10-12 09:17:59'),(15,'62','user','29','corp','match','start','2025-10-12 09:18:03','2025-10-12 09:18:03'),(16,'62','user','29','corp','match','end','2025-10-12 09:18:04','2025-10-12 09:18:04'),(17,'62','user','29','corp','work','start','2025-10-12 09:18:04','2025-10-12 09:18:04'),(18,'123','user','29','corp','match','start','2025-10-27 14:46:17','2025-10-27 14:46:17');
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
INSERT INTO `etjob_match_info` VALUES (1,'62','user','29','corp','match','cancel','2025-10-12 09:13:30','2025-10-12 09:10:19'),(2,'62','user','29','corp','match','cancel','2025-10-12 09:13:44','2025-10-12 09:13:34'),(3,'62','user','29','corp','match','cancel','2025-10-12 09:14:42','2025-10-12 09:13:47'),(4,'62','user','29','corp','match','cancel','2025-10-12 09:16:15','2025-10-12 09:14:46'),(5,'62','user','29','corp','match','cancel','2025-10-12 09:17:59','2025-10-12 09:16:19'),(6,'62','user','29','corp','work','start','2025-10-12 09:18:04','2025-10-12 09:18:03'),(7,'123','user','29','corp','match','start','2025-10-27 14:46:17','2025-10-27 14:46:17');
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
) ENGINE=InnoDB AUTO_INCREMENT=127 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `favorites`
--

LOCK TABLES `favorites` WRITE;
/*!40000 ALTER TABLE `favorites` DISABLE KEYS */;
INSERT INTO `favorites` VALUES (3,'53','4','2025-03-04 09:36:25'),(11,'53','5','2025-03-04 09:51:22'),(16,'30','1','2025-03-05 06:16:33'),(17,'55','1','2025-03-05 06:17:38'),(18,'56','1','2025-03-05 06:18:28'),(21,'53','3','2025-03-19 06:30:01'),(36,'62','6','2025-04-04 06:56:27'),(37,'62','16','2025-04-07 01:40:53'),(38,'62','30','2025-04-07 09:48:27'),(39,'62','34','2025-04-07 09:49:57'),(45,'69','35','2025-04-23 09:23:04'),(46,'69','37','2025-04-23 09:45:41'),(47,'69','36','2025-04-24 02:30:59'),(49,'69','34','2025-04-24 02:46:28'),(50,'69','31','2025-04-24 02:46:32'),(51,'62','4','2025-04-24 07:39:27'),(52,'62','38','2025-04-24 07:42:54'),(54,'62','28','2025-04-24 07:47:11'),(56,'65','37','2025-04-24 08:49:08'),(57,'65','35','2025-04-24 08:50:46'),(58,'65','4','2025-04-24 08:52:44'),(59,'65','34','2025-04-24 08:57:42'),(61,'65','1','2025-04-24 09:07:21'),(62,'65','27','2025-04-24 09:08:34'),(63,'65','31','2025-04-24 09:08:57'),(64,'65','7','2025-04-24 09:09:21'),(66,'61','25','2025-05-03 10:10:08'),(70,'61','37','2025-05-18 04:36:38'),(74,'62','26','2025-05-20 06:19:32'),(78,'62','25','2025-05-20 06:23:57'),(82,'62','7','2025-05-20 07:30:44'),(92,'77','34','2025-05-21 06:49:45'),(104,'73','29','2025-05-28 05:30:07'),(105,'65','29','2025-05-28 05:30:57'),(107,'59','38','2025-06-11 07:49:48'),(109,'78','41','2025-06-27 06:54:31'),(110,'78','4','2025-06-27 06:54:43'),(111,'78','43','2025-06-27 06:58:43'),(113,'66','7','2025-08-08 02:55:36'),(115,'66','43','2025-09-11 02:37:54'),(117,'77','43','2025-09-11 06:44:32'),(118,'59','43','2025-09-23 05:56:26'),(119,'62','41','2025-10-08 22:46:49'),(120,'62','39','2025-10-09 03:32:56'),(121,'62','37','2025-10-09 03:33:11'),(122,'62','31','2025-10-09 16:18:33'),(123,'1','1','2025-10-12 13:59:34'),(124,'136','43','2025-10-31 00:41:58'),(125,'62','1','2025-11-02 08:13:19'),(126,'62','29','2025-11-02 08:13:46');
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
) ENGINE=InnoDB AUTO_INCREMENT=114 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `favorites_corp`
--

LOCK TABLES `favorites_corp` WRITE;
/*!40000 ALTER TABLE `favorites_corp` DISABLE KEYS */;
INSERT INTO `favorites_corp` VALUES (11,'1','55','2025-02-18 04:29:28'),(12,'1','30','2025-02-18 05:45:19'),(13,'1','52','2025-02-18 09:28:22'),(16,'1','56','2025-03-05 06:19:09'),(17,'1','51','2025-03-20 06:28:08'),(34,'24','61','2025-04-03 07:29:38'),(35,'1','4','2025-04-03 09:44:15'),(36,'30','52','2025-04-03 12:55:23'),(37,'30','51','2025-04-03 12:55:28'),(38,'24','62','2025-04-03 13:03:31'),(39,'24','52','2025-04-03 13:03:47'),(40,'24','65','2025-04-03 13:04:16'),(41,'24','22','2025-04-07 01:42:45'),(44,'34','65','2025-04-08 07:00:47'),(46,'34','51','2025-04-09 07:16:39'),(48,'29','23','2025-04-11 09:17:48'),(50,'37','54','2025-04-23 09:21:03'),(51,'37','55','2025-04-23 09:22:23'),(54,'37','67','2025-04-23 09:51:06'),(56,'37','51','2025-04-24 02:14:28'),(57,'37','61','2025-04-24 02:16:36'),(59,'37','56','2025-04-24 02:20:54'),(60,'37','3','2025-04-24 07:24:12'),(61,'37','69','2025-04-24 07:24:26'),(62,'37','26','2025-04-24 07:31:39'),(64,'37','6','2025-04-24 07:30:23'),(66,'37','24','2025-04-24 07:31:53'),(67,'34','28','2025-04-25 06:46:29'),(69,'34','62','2025-05-13 02:32:57'),(82,'34','1','2025-05-22 06:14:35'),(92,'29','65','2025-05-28 05:23:15'),(93,'43','19','2025-06-19 08:45:30'),(94,'43','1','2025-06-26 02:30:41'),(95,'43','78','2025-06-27 07:01:08'),(97,'43','77','2025-07-03 07:52:06'),(99,'43','96','2025-08-08 06:14:49'),(100,'43','100','2025-08-13 07:13:19'),(101,'43','97','2025-08-21 09:11:51'),(102,'43','66','2025-09-11 05:49:12'),(105,'29','108','2025-09-16 12:10:16'),(106,'29','56','2025-10-09 08:44:03'),(112,'43','59','2025-10-31 00:41:04'),(113,'29','62','2025-11-02 08:36:10');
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
) ENGINE=InnoDB AUTO_INCREMENT=19 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `fcm_tokens`
--

LOCK TABLES `fcm_tokens` WRITE;
/*!40000 ALTER TABLE `fcm_tokens` DISABLE KEYS */;
INSERT INTO `fcm_tokens` VALUES (1,'user','66','eNeIQLtbQxKNZsEO9JHY40:APA91bEjEIv33AshdUJwlQm0iWAKwmASUCWgPf5qIBUdzJsnnaPFHgSLB9LT0s4VOocQtYrOKYm1oXQp-VCqfycgnopdrWMbP4FIOMc38bGczS5H2ty1EYo','flutter_app_66',0,'2025-09-23 05:42:16','2025-10-14 01:32:07'),(2,'corp','43','c86foX01VULLos76nZ6Qqr:APA91bFiyljbdTP5N4hOAsCbf8_BoceVK0Mv_HdbLimIEO4p5ETb8tEF5UopBxjGdXX_W06QflLQI2OWa3F3DcArM7brbdNnS199PXhXR8g2clFA3fHNHx0','flutter_app_43',1,'2025-09-23 05:52:40','2025-11-06 08:50:11'),(3,'user','59','d09M_67ij02-qSTiRafeCG:APA91bGiRz4T_HPjQ9cO_u0Q7dnlJcdUsQI4Vdx2k30VzNQwRu0GNkctYVaD3cf2CRuaj50wES2A7lcFkfYiBydufLRCrtevYEq745LH8Wpq9w-Du8IZH5Y','flutter_app_59',1,'2025-09-23 05:55:23','2025-11-06 01:29:06'),(4,'user','77','fx4nmvuPx0hJl3Jyiu39uA:APA91bGTKzf9_nNxKlfH8XULS6isWTfRu7mEz9n3QFGGpvzJoNGpwOtHQm18zXtpj0pr2ZsXEK0m9PFsxda6P_rgIjyYvDSOzdhyNBjv3OsrWJT--GCBN8Q','flutter_app_77',1,'2025-09-23 06:48:03','2025-09-25 02:11:49'),(5,'corp','29','dgeeLkOwQG6Z8SnsXGNiau:APA91bFU_XL1D_0frGT9Nv2BLQPaPzdmlc0Wzgby6vUH6gW_F-fFa2uKU-dMmf2PJlwkt7GZRViMPBOLGbO43R8ycvb8dPygvIFKV2AuHU5iNC3UHOWO2dk','flutter_app_29',0,'2025-09-25 06:18:38','2025-11-09 09:50:05'),(6,'user','62','dgeeLkOwQG6Z8SnsXGNiau:APA91bFU_XL1D_0frGT9Nv2BLQPaPzdmlc0Wzgby6vUH6gW_F-fFa2uKU-dMmf2PJlwkt7GZRViMPBOLGbO43R8ycvb8dPygvIFKV2AuHU5iNC3UHOWO2dk','flutter_app_62',1,'2025-10-06 02:37:05','2025-11-09 09:50:06'),(7,'user','61','dgeeLkOwQG6Z8SnsXGNiau:APA91bFU_XL1D_0frGT9Nv2BLQPaPzdmlc0Wzgby6vUH6gW_F-fFa2uKU-dMmf2PJlwkt7GZRViMPBOLGbO43R8ycvb8dPygvIFKV2AuHU5iNC3UHOWO2dk','flutter_app_61',0,'2025-10-12 08:46:05','2025-11-09 09:50:05'),(8,'user','133','cmCRqAjBZUc-v0qFbSLGaU:APA91bF8slACdrk_41WyA3ZBjUk-fhcRLix8i2ZN_L3wdtxzIIzf0ufMmjweMrRa5Ylo5MIUtSi9B0kit-pGKVuSscYp7fndZpaJI_87ZSWQMlTI1CYYISQ','flutter_app_133',1,'2025-10-17 06:55:31','2025-10-30 01:29:38'),(9,'user','134','dEFpN4EduE54t1IebYw9mY:APA91bEdw_524JVy3aPkTCZEudu8v083vxFtnsVmkDA5elqlWYi1dg1mbHbBXrJNZ3ZYtGVEBWU8Ur7evOUMUomM0TQbbroEkwIDkDfwUblWJmqVb-raUGs','flutter_app_134',0,'2025-10-20 01:10:53','2025-11-04 00:15:53'),(10,'user','135','dEFpN4EduE54t1IebYw9mY:APA91bEdw_524JVy3aPkTCZEudu8v083vxFtnsVmkDA5elqlWYi1dg1mbHbBXrJNZ3ZYtGVEBWU8Ur7evOUMUomM0TQbbroEkwIDkDfwUblWJmqVb-raUGs','flutter_app_135',0,'2025-10-20 02:15:44','2025-11-04 00:15:53'),(11,'user','136','dEFpN4EduE54t1IebYw9mY:APA91bEdw_524JVy3aPkTCZEudu8v083vxFtnsVmkDA5elqlWYi1dg1mbHbBXrJNZ3ZYtGVEBWU8Ur7evOUMUomM0TQbbroEkwIDkDfwUblWJmqVb-raUGs','flutter_app_136',0,'2025-10-20 07:29:40','2025-11-04 00:15:53'),(12,'corp','47','dEFpN4EduE54t1IebYw9mY:APA91bEdw_524JVy3aPkTCZEudu8v083vxFtnsVmkDA5elqlWYi1dg1mbHbBXrJNZ3ZYtGVEBWU8Ur7evOUMUomM0TQbbroEkwIDkDfwUblWJmqVb-raUGs','flutter_app_47',0,'2025-10-21 02:19:05','2025-11-04 00:15:53'),(13,'user','131','dEFpN4EduE54t1IebYw9mY:APA91bEdw_524JVy3aPkTCZEudu8v083vxFtnsVmkDA5elqlWYi1dg1mbHbBXrJNZ3ZYtGVEBWU8Ur7evOUMUomM0TQbbroEkwIDkDfwUblWJmqVb-raUGs','flutter_app_131',1,'2025-11-03 05:49:45','2025-11-04 00:15:53'),(14,'user','139','cQ0xIo8noEtzukaBbYQ4tq:APA91bF2Zx_0N_2eZYf139pI52v2-B616tZTk6bvLnYd1TMXYdWvcqHJu6hIDG2WLJ8MY80i0YlQK1ODPOCk4R9h45CkNzvWZyOs5yZtRAZehRX_eeUC4ZQ','flutter_app_139',1,'2025-11-05 04:49:31','2025-11-06 02:57:49'),(15,'corp','49','cQ0xIo8noEtzukaBbYQ4tq:APA91bF2Zx_0N_2eZYf139pI52v2-B616tZTk6bvLnYd1TMXYdWvcqHJu6hIDG2WLJ8MY80i0YlQK1ODPOCk4R9h45CkNzvWZyOs5yZtRAZehRX_eeUC4ZQ','flutter_app_49',0,'2025-11-06 01:35:51','2025-11-06 02:57:49'),(16,'corp','51','eZQSuwbaV0TggM-B8SDsQY:APA91bEZmjZ_9BBNMP5QABmZB3S_-wYmgg_H77V9AxARkLSyMhKJjRGIk3a5cuQ8JxqHcmYsLag2wNLPlJttoF2TzTSS3_dLFi1Co_lxSm6Qh5rtnVwJk6A','flutter_app_51',1,'2025-11-06 03:06:01','2025-11-06 04:42:56'),(17,'corp','54','eXuIrOLevkojtiyWBDbzxh:APA91bGUTAsoRL45OOov6azu75CNSceoy6UwTCmLYdL4R9BLys4VeYR6HxnQvfZ86ikpiFXntbT0u9RfrvrReQ0rT1Sj5CVwMPDwlwt4aHta3SYigGUwJpg','flutter_app_54',1,'2025-11-06 05:02:30','2025-11-06 05:49:08'),(18,'user','140','c86foX01VULLos76nZ6Qqr:APA91bFiyljbdTP5N4hOAsCbf8_BoceVK0Mv_HdbLimIEO4p5ETb8tEF5UopBxjGdXX_W06QflLQI2OWa3F3DcArM7brbdNnS199PXhXR8g2clFA3fHNHx0','flutter_app_140',0,'2025-11-06 06:16:04','2025-11-06 08:50:11');
/*!40000 ALTER TABLE `fcm_tokens` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `hrm_events`
--

DROP TABLE IF EXISTS `hrm_events`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `hrm_events` (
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
  PRIMARY KEY (`id`),
  KEY `corp_id` (`corp_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `hrm_events_ibfk_1` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`),
  CONSTRAINT `hrm_events_ibfk_2` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=331 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `hrm_events`
--

LOCK TABLES `hrm_events` WRITE;
/*!40000 ALTER TABLE `hrm_events` DISABLE KEYS */;
INSERT INTO `hrm_events` VALUES (289,29,61,NULL,'박영준 출근 (10:00 ~ 07:00)','출근','2025-05-01','10:00:00','07:00:00',0),(291,29,61,'박영준','박영준 출근','출근','2025-04-01','09:00:00','18:00:00',0),(292,29,61,'박영준','박영준 출근','출근','2025-04-02','09:00:00','18:00:00',0),(293,29,61,'박영준','박영준 출근','출근','2025-04-03','09:00:00','18:00:00',0),(294,29,61,'박영준','박영준 출근','출근','2025-04-04','09:00:00','18:00:00',0),(295,29,61,'박영준','박영준 휴가','휴가','2025-04-06','00:00:00','23:59:00',1),(296,29,61,'박영준','박영준 출근','출근','2025-04-07','09:00:00','18:00:00',0),(297,29,61,'박영준','박영준 출근','출근','2025-04-08','09:00:00','18:00:00',0),(298,29,61,'박영준','박영준 출근','출근','2025-04-09','09:00:00','18:00:00',0),(299,29,61,'박영준','박영준 출근','출근','2025-04-10','09:00:00','18:00:00',0),(300,29,61,'박영준','박영준 출근','출근','2025-04-11','09:00:00','18:00:00',0),(301,29,61,'박영준','회의 참석','일반','2025-04-12','13:00:00','15:00:00',0),(302,29,61,'박영준','박영준 휴가','휴가','2025-04-13','09:00:00','14:00:00',0),(303,29,61,'박영준','박영준 출근','출근','2025-04-14','09:00:00','18:00:00',0),(304,29,61,'박영준','박영준 출근','출근','2025-04-15','09:00:00','18:00:00',0),(305,29,61,'박영준','박영준 출근','출근','2025-04-16','09:00:00','18:00:00',0),(306,29,61,'박영준','박영준 출근','출근','2025-04-17','09:00:00','18:00:00',0),(307,29,61,'박영준','박영준 출근','출근','2025-04-18','09:00:00','18:00:00',0),(308,29,61,'박영준','외근 일정','일반','2025-04-19','10:00:00','12:00:00',0),(309,29,61,'박영준','박영준 휴가','휴가','2025-04-20','00:00:00','23:59:00',1),(310,29,61,'박영준','박영준 출근','출근','2025-04-21','09:00:00','18:00:00',0),(311,29,61,'박영준','박영준 출근','출근','2025-04-22','09:00:00','18:00:00',0),(312,29,61,'박영준','박영준 출근','출근','2025-04-23','09:00:00','18:00:00',0),(313,29,61,'박영준','박영준 출근','출근','2025-04-24','09:00:00','18:00:00',0),(314,29,61,'박영준','박영준 출근','출근','2025-04-25','09:00:00','18:00:00',0),(315,29,61,'박영준','고객 미팅','일반','2025-04-26','14:00:00','16:00:00',0),(316,29,61,'박영준','박영준 휴가','휴가','2025-04-27','00:00:00','23:59:00',1),(317,29,61,'박영준','박영준 출근','출근','2025-04-28','09:00:00','18:00:00',0),(318,29,61,'박영준','박영준 출근','출근','2025-04-29','09:00:00','18:00:00',0),(319,29,61,'박영준','박영준 출근','출근','2025-04-30','09:00:00','18:00:00',0),(323,29,61,'박영준','박영준 출근 (10:00:00 ~ 07:00:00)','출근','2025-05-06','10:00:00','07:00:00',0),(325,29,62,'신유민','신유민 출근 (10:00:00 ~ 19:00:00)','출근','2025-05-07','10:00:00','19:00:00',0),(326,29,62,'신유민12','신유민12 출근 (10:00:00 ~ 19:00:00)','출근','2025-05-08','10:00:00','19:00:00',0),(327,29,61,'박영준','박영준 출근 (10:00:00 ~ 07:00:00)','출근','2025-05-09','10:00:00','07:00:00',0),(328,29,62,'신유민','신유민 출근 (10:00:00 ~ 19:00:00)','출근','2025-06-06','10:00:00','19:00:00',0),(329,29,62,'신유민','신유민 출근 (10:00:00 ~ 19:00:00)','출근','2025-06-19','10:00:00','19:00:00',0),(330,29,62,'신유민','신유민 출근 (10:00:00 ~ 19:00:00)','출근','2025-06-20','10:00:00','19:00:00',0);
/*!40000 ALTER TABLE `hrm_events` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `hrm_events_requests`
--

DROP TABLE IF EXISTS `hrm_events_requests`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `hrm_events_requests` (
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
  PRIMARY KEY (`id`),
  KEY `corp_id` (`corp_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `fk_hrm_events_requests_corp` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`),
  CONSTRAINT `hrm_events_requests_ibfk_1` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`),
  CONSTRAINT `hrm_events_requests_ibfk_2` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `hrm_events_requests`
--

LOCK TABLES `hrm_events_requests` WRITE;
/*!40000 ALTER TABLE `hrm_events_requests` DISABLE KEYS */;
INSERT INTO `hrm_events_requests` VALUES (1,29,61,NULL,'dddd','휴가','2025-04-29',NULL,NULL,1,'대기'),(2,29,62,'신유민','휴가','휴가','2025-05-07','09:00:00','18:00:00',0,'대기'),(3,29,62,'신유민12','week meating','일반','2025-05-09','00:00:00','23:59:00',1,'대기'),(4,29,61,'박영준','출근','출근','2025-05-06','10:00:00','19:00:00',0,'대기');
/*!40000 ALTER TABLE `hrm_events_requests` ENABLE KEYS */;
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
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_job_apply_once` (`post_id`,`user_id`),
  KEY `idx_job_apply_post` (`post_id`,`status`,`created_at` DESC),
  KEY `idx_job_apply_user` (`user_id`,`created_at` DESC),
  KEY `idx_job_apply_user_type` (`user_type`),
  KEY `idx_job_apply_post_user_type` (`post_id`,`user_id`,`user_type`),
  CONSTRAINT `fk_job_apply_post` FOREIGN KEY (`post_id`) REFERENCES `job_post` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_job_apply_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=45 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_apply`
--

LOCK TABLES `job_apply` WRITE;
/*!40000 ALTER TABLE `job_apply` DISABLE KEYS */;
INSERT INTO `job_apply` VALUES (38,52,62,'user','지원합니다.','accepted',NULL,'2025-10-31 02:52:47.214','2025-10-31 02:53:29.695',0,0,0,0,'in_progress',NULL),(39,55,29,'corp','지원합니다.','accepted',NULL,'2025-11-02 07:55:32.441','2025-11-02 07:59:02.299',0,0,0,0,'in_progress',NULL),(40,54,29,'corp','지원합니다.','accepted',NULL,'2025-11-02 13:08:59.493','2025-11-04 03:12:34.611',0,0,0,0,'in_progress',NULL),(43,56,29,'corp','지원합니다.','accepted',NULL,'2025-11-09 07:04:48.390','2025-11-09 07:05:03.051',0,0,0,0,'in_progress',NULL),(44,57,61,'user','지원합니다.','accepted',NULL,'2025-11-09 09:49:57.667','2025-11-09 09:50:14.975',0,0,0,0,'in_progress',NULL);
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
  CONSTRAINT `fk_job_match_corp` FOREIGN KEY (`corp_id`) REFERENCES `company` (`id`),
  CONSTRAINT `fk_job_match_post` FOREIGN KEY (`post_id`) REFERENCES `job_post` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_job_match_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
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
) ENGINE=InnoDB AUTO_INCREMENT=58 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_post`
--

LOCK TABLES `job_post` WRITE;
/*!40000 ALTER TABLE `job_post` DISABLE KEYS */;
INSERT INTO `job_post` VALUES (52,'corp',29,NULL,'short_term','asdasdas','12c1323c12',NULL,'서울 강남구 테헤란로 440',NULL,NULL,11111,'task','KRW','2025-10-31 00:00:00.000','2025-10-31 00:00:00.000',1,10,'open',NULL,'2025-10-31 02:51:57.999','2025-11-02 13:44:02.253','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/job_post/corp/29/1761879117692-bca17579-7f5a-44f7-90fd-33f101eb66fb-compressed.jpg','job_post/corp/29/1761879117692-bca17579-7f5a-44f7-90fd-33f101eb66fb-compressed.jpg','도와드림',NULL,NULL),(53,'user',NULL,62,'freelancer','아무나 시간되시는분','아무나 오세요~~',NULL,'retg',NULL,NULL,5000,'task','KRW','2025-11-19 00:00:00.000','2025-11-19 00:00:00.000',1,6,'open',NULL,'2025-11-01 08:28:34.351','2025-11-02 13:11:50.502','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/job_post/user/62/1761985714076-33f782ea-0dc4-4440-bced-b11e48419eb6-compressed.jpg','job_post/user/62/1761985714076-33f782ea-0dc4-4440-bced-b11e48419eb6-compressed.jpg','도와드림',NULL,NULL),(54,'user',NULL,62,'errand','하실래요??','야구 좋아하시는분 아무나 말씀해주세요',NULL,'retg',NULL,NULL,11111,'task','KRW','2025-11-03 00:00:00.000','2025-11-03 00:00:00.000',1,15,'open',NULL,'2025-11-02 07:36:04.893','2025-11-09 07:03:16.130','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/job_post/user/62/1762245163110-992edd2d-8f01-4353-a6bf-5f8eb161d5cf-compressed.jpg','job_post/user/62/1762245163110-992edd2d-8f01-4353-a6bf-5f8eb161d5cf-compressed.jpg','도와드림','출근','평일만'),(55,'user',NULL,62,'freelancer','ㅁㄴㅇㅁㄴㅇㅁ','ㅁㄴㅇㅁㄴㅇㅁㄴ',NULL,'retg',NULL,NULL,11111,'day','KRW','2025-11-03 00:00:00.000','2025-11-03 00:00:00.000',1,8,'open',NULL,'2025-11-02 07:54:58.391','2025-11-09 07:02:44.675','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/job_post/user/62/1762246158243-0717e68c-674c-4e52-8f14-2a59430f5deb-compressed.jpg','job_post/user/62/1762246158243-0717e68c-674c-4e52-8f14-2a59430f5deb-compressed.jpg','함께해요','출근','상관없음'),(56,'user',NULL,62,'short_term','아 나는 뭘로 해야할까','아라라라라라라라',NULL,'retg',NULL,NULL,50000,'task','KRW','2025-11-09 00:00:00.000','2025-11-09 00:00:00.000',1,5,'open',NULL,'2025-11-09 07:04:28.516','2025-11-09 09:48:02.036','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/job_post/user/62/1762671868316-d3ee2369-cec0-4e1f-b0b7-b74806185639-compressed.jpg','job_post/user/62/1762671868316-d3ee2369-cec0-4e1f-b0b7-b74806185639-compressed.jpg','함께해요',NULL,NULL),(57,'user',NULL,62,'errand','가나다라마바사','다시 적어봅니다.',NULL,'retg',NULL,NULL,5000,'hour','KRW','2025-11-09 00:00:00.000','2025-11-09 00:00:00.000',1,4,'open',NULL,'2025-11-09 09:49:25.621','2025-11-09 09:50:32.522','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/job_post/user/62/1762681765312-b0ec6885-96d0-4b52-ad01-43fa2d89ef8f-compressed.jpg','job_post/user/62/1762681765312-b0ec6885-96d0-4b52-ad01-43fa2d89ef8f-compressed.jpg','도와드림',NULL,NULL);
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
) ENGINE=InnoDB AUTO_INCREMENT=276 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_preferences`
--

LOCK TABLES `job_preferences` WRITE;
/*!40000 ALTER TABLE `job_preferences` DISABLE KEYS */;
INSERT INTO `job_preferences` VALUES (1,22,'정규직, 계약직','서울시, 부산시','서빙, 주방보조',NULL,NULL,'협의','2025-02-04 08:48:11'),(2,24,'알바,정규직','고양시 덕양구','쇼핑몰인바운드',NULL,NULL,'최저시급 이상','2025-02-04 09:11:12'),(3,25,'정규직, 계약직','서울시, 부산시','서빙, 주방보조',NULL,NULL,'최저시급 이상','2025-02-04 09:26:46'),(4,21,'정규직, 계약직','서울시, 부산시','서빙, 주방보조',NULL,NULL,'최저시급 이상','2025-02-04 15:25:48'),(7,51,'알바,정규직,계약직,파견직,인턴','강남구','서빙','1개월','상관없음','협의','2025-02-05 07:39:48'),(8,52,'알바,정규직,계약직,파견직,인턴','서울 전체','서빙,주차유도/안내','1개월','상관없음','최저시급 이상','2025-02-06 04:48:18'),(9,53,'알바,계약직,파견직,인턴,정규직','서울 전체','서빙,금형/사출/프레스/사상','1개월','상관없음','상관없음','2025-02-06 05:55:56'),(10,30,'알바,계약직,파견직,인턴,정규직','서울 전체,경기 전체,인천 전체','서빙,매장 관리/판매,고객상담/인바운드','1개월','상관없음','협의','2025-02-06 07:11:00'),(11,55,'알바,정규직,계약직,파견직,인턴','서울 전체,경기 전체,인천 전체','서빙,매장 관리/판매,놀이공원/테마파크','1개월','상관없음','최저시급 이상','2025-02-12 08:56:32'),(12,56,'알바,정규직,계약직,파견직,인턴','서울 전체,경기 전체,인천 전체','서빙,매장 관리/판매,요가/필라테스 강사','1개월','상관없음','협의','2025-02-19 07:30:15'),(13,61,'계약직,정규직,파견직','강남구,강릉시,세종 전체','주방보조/설거지,서빙,서버/시스템 관리','1개월','202025-05-','협의','2025-03-07 08:07:08'),(15,62,'정규직,계약직','서울시,부산시','서빙,주방보조','1개월','20202025-0','협의','2025-03-25 06:07:19'),(16,65,'정규직,파견직,인턴','서울 전체,고성군','사무보조,고객상담/인바운드,전기/배관/설비','6개월 이상','상관없음','최저시급 이상','2025-03-27 09:37:19'),(17,66,'정규직, 계약직','서울시, 부산시','서빙, 주방보조','6개월 이상','상관없음','협의','2025-04-09 08:40:59'),(18,67,'정규직, 계약직','서울시, 부산시','서빙, 주방보조','1개월','2025-05-13','상관없음','2025-04-16 01:38:53'),(19,68,'정규직, 계약직','서울시, 부산시','서빙, 주방보조',NULL,NULL,'최저시급 이상','2025-04-16 04:57:10'),(23,69,'정규직, 계약직','서울시, 부산시','서빙, 주방보조','3개월','상관없음','상관없음','2025-04-16 07:01:59'),(95,28,'정규직, 계약직','서울시, 부산시','서빙, 주방보조',NULL,NULL,'상관없음','2025-05-13 07:05:39'),(135,73,'정규직,계약직','서울 전체','캐셔/카운터','6개월 이상','2025-05-19','협의','2025-05-19 07:24:53'),(158,74,'','','','','','협의','2025-05-20 05:34:14'),(168,75,'','','','1개월','2025-05-20','협의','2025-05-20 06:39:30'),(170,76,'','','','','','협의','2025-05-20 08:21:38'),(177,59,'아르바이트','경기 수원,서울 영등포,경기 용인','양식 셰프,간호조무사/간호사,원무/코디네이터','1개월','즉시 가능','협의','2025-05-21 05:32:41'),(178,77,'','','','','','협의','2025-05-21 05:37:42'),(212,63,NULL,NULL,NULL,NULL,NULL,'최저시급 이상','2025-06-18 09:56:19'),(216,96,'아르바이트','서울 강남','버스/셔틀운전,반려동물미용,헤어디자이너','1년 이상','일주일 내 가능','최저시급 이상','2025-07-16 08:27:28'),(218,97,'아르바이트','서울 강서','서빙,주방장/조리사,주방보조/설거지','2개월','일주일 내 가능','최저시급 이상','2025-07-16 08:32:51'),(220,100,'정규직','서울 강동','주방장/조리사','1년 이상','즉시 가능','상관없음','2025-07-17 07:45:51'),(230,136,'아르바이트','강원 원주','주방장/조리사,양식 셰프,소믈리에','2개월','일주일 내 가능','최저시급 이상','2025-10-20 07:31:59'),(232,134,'인턴','세종 고운동,강원 원주,충북 제천','주방장/조리사,자동차 부품 조립,포장/패킹','2개월','일주일 내 가능','최저시급 이상','2025-10-21 00:43:13'),(241,139,NULL,'경남 진주',NULL,NULL,NULL,NULL,'2025-11-05 11:45:07'),(261,140,'교대근무,단기근무,시간선택제','인천 송도,세종 고운동,대전 서구','체육 강사,취업/면접 컨설팅,직업훈련 강사','1년 이상','일주일 내 가능','협의','2025-11-06 07:07:46');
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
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
INSERT INTO `match_corp_card_cache` VALUES (1,'30','1','{\"isLiked\": true, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/30-1738825835937-0dc5fb12-73dc-4153-9a74-a36de4d8b8f1-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T061522Z&X-Amz-Expires=3600&X-Amz-Signature=c45c45bbe3732d2de19558dc76272b026097a4c0c38b85243ff4e30b94558d69&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 30, \"address\": \"321\", \"userName\": \"88\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"11\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/30-1738825835937-0dc5fb12-73dc-4153-9a74-a36de4d8b8f1-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T061525Z&X-Amz-Expires=3600&X-Amz-Signature=e3e01091a21adfff33247a84833cc9a77d9e1a3ed82b4bf6c34c86a81eac2782&X-Amz-SignedHeaders=host\", \"userIntro\": \"11\", \"hasApplied\": false, \"matchScore\": {\"total\": 14, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 2, \"career\": 3, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"11\"}, \"faceComment\": null, \"summaryText\": \"기업과 사용자 간의 매칭 요약은 다음과 같습니다. 총점 14점 중 경력, MBTI, 근무 기간 등에서 중점을 둔 것으로 보입니다. 그러나 위치, 직종, 근무 형태 등 중요하다고 여겨질 요소에서는 낮은 점수를 받았습니다. 따라서, 기업의 간접 정보와 사용자의 직접 정보를 모두 고려한 평가 결과, 전체적인 적합도는 60% 정도로 평가됩니다. 기업과 사용자 간의 주요 매칭 요소에 대한 세부 평가가 필요합니다.\"}','2025-03-05 06:15:26','2025-03-05 06:15:27'),(3,'56','1','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/56-1739950178596-0f0e3cf5-cc87-444b-adf5-6b8970d7528c-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T061522Z&X-Amz-Expires=3600&X-Amz-Signature=02d4bdb9ab0dcc490780a49f5a505ff8f0374b92170dbf7a5ecd1a50dfa67630&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 56, \"address\": \"서울 용산구 양녕로 446\", \"userName\": \"123\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"11\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/56-1739950178596-0f0e3cf5-cc87-444b-adf5-6b8970d7528c-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T061533Z&X-Amz-Expires=3600&X-Amz-Signature=af7291f6bdfff5a50e8baf26d81b4a853bc87ce8ed65e07c16e51580309f790b&X-Amz-SignedHeaders=host\", \"userIntro\": \"나는 자랑스러운 태극기 앞에\", \"hasApplied\": false, \"matchScore\": {\"total\": 14, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 2, \"career\": 3, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"11\"}, \"faceComment\": null, \"summaryText\": \"이 사용자와 기업의 매칭 점수는 14점이며,企業 소개와 차별점은 각각 11점입니다. 사용자의 소개에서 나타나는 자랑스러운 태극기 앞에의 언급은 상관관계가ังไม 높아 보이며, 매칭 점수의 평가는 중간 수준으로 나타납니다. 사용자는 경력과 MBTI, appeal에 강점을 가지고 있으며, 기간 관련 사항에 높은 점수를 가지고 있습니다.Enterprise의 소개와 차별점이 높지만, 사용자의 매칭 점수가 완벽하게 일치하지 않아 60% 정도의 적합도를 평가됩니다.\"}','2025-03-05 06:15:33','2025-03-05 06:15:34'),(5,'55','1','{\"isLiked\": true, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg\", \"companyData\": {\"userId\": 55, \"address\": \"경기 성남시 분당구 대왕판교로606번길 45\", \"userName\": \"이장호\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"11\", \"userImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg\", \"userIntro\": \"서비스 직군을 좋아하고 일을 열심히 하고 돈이 필요 없습니다.\", \"hasApplied\": false, \"matchScore\": {\"total\": 13, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 2, \"career\": 2, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"11\"}, \"faceComment\": null, \"summaryText\": \"이 사용자는 서비스 직군을 좋아하고 열심히 일하며 돈이 필요하지 않습니다. 公司는 서비스 직군과 관련된 요소에서 높지 않은 점수를 받았습니다. 그러나 매칭 점수는 13점으로 총점이 17점 중에서 비교적 높은 점수입니다. 특히 기간과 MBTI 유형에서 높은 점수를 받았습니다. 따라서, 이 회사와 사용자는 умеренно 적합한 매칭으로 볼 수 있습니다. 그러나 사용자의 요구와 公司의 특징을 자세히 고려해야 합니다.\"}','2025-03-05 06:15:39','2025-03-05 06:15:39'),(7,'52','16','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T084040Z&X-Amz-Expires=3600&X-Amz-Signature=325b0fc69b8486340cb6786c93f1494838654fe99ef2ec952f92cebd82e283bd&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 52, \"address\": \"3213\", \"userName\": \"123\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"fdsfdsv\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T084150Z&X-Amz-Expires=3600&X-Amz-Signature=71d949be0337e80681aef3b3e9dbbd4e87bfe5212849f84f06004c9ebf59a87a&X-Amz-SignedHeaders=host\", \"userIntro\": \"gfgfdg\", \"hasApplied\": false, \"matchScore\": {\"total\": 9, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 5, \"appeal\": 0, \"career\": 4, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"vdsvdsvds\"}, \"faceComment\": null, \"summaryText\": \"AI 요약 로딩 중...\"}','2025-03-05 08:41:51','2025-03-05 08:41:51'),(8,'30','16','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/30-1738825835937-0dc5fb12-73dc-4153-9a74-a36de4d8b8f1-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T092452Z&X-Amz-Expires=3600&X-Amz-Signature=19aac52ae0d92d3d09c8f3c8205b5ef6f5d5800215dd17971a185a21d1a765f6&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 30, \"address\": \"321\", \"userName\": \"88\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"fdsfdsv\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/30-1738825835937-0dc5fb12-73dc-4153-9a74-a36de4d8b8f1-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T092923Z&X-Amz-Expires=3600&X-Amz-Signature=d08a3b19d8bdc301d3a236df02261511be061cc2f238c63b17bec5fadd446bb1&X-Amz-SignedHeaders=host\", \"userIntro\": \"11\", \"hasApplied\": false, \"matchScore\": {\"total\": 8, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 5, \"appeal\": 0, \"career\": 3, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"vdsvdsvds\"}, \"faceComment\": null, \"summaryText\": \"이 사용자는 해당 회사와의 매칭 점수를 8점으로 받았습니다. 사용자의 정보와 회사의 소개 및 차별점을 비교했을 때, 회사와 사용자의 매칭 적합도는 평균 이상으로 판단됩니다. 사용자의 개별 점수 중 MBTI 관련 점수가 cao로 높게 나왔으며, 경력도 어느 정도 점수를 받았습니다. 하지만 다른 항목에서는 낮은 점수를 받았습니다. 회사의 소개와 차별점을 고려하면, 사용자의 관심사와 회사의 특징이 어느 정도 일치하는 것으로 보입니다.企業와 사용자 간의 매칭은 중간 이상의 적합도를 보입니다.\"}','2025-03-05 09:29:23','2025-03-05 09:29:24'),(10,'51','16','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/51-1738741174387-eb685bdb-c8e1-4d53-9d4e-7cb14babd2d9-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T092452Z&X-Amz-Expires=3600&X-Amz-Signature=748d48fc0164c4ad09c0d0d0ca44b0bc415ad90b74d268c40bf11124792d25df&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 51, \"address\": \"321\", \"userName\": \"123\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"fdsfdsv\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/51-1738741174387-eb685bdb-c8e1-4d53-9d4e-7cb14babd2d9-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T092930Z&X-Amz-Expires=3600&X-Amz-Signature=3cafd5c9c542b76df1bd5b4164e670d2f3f2156cfe578d458680199482e89386&X-Amz-SignedHeaders=host\", \"userIntro\": \"fdsfds\", \"hasApplied\": false, \"matchScore\": {\"total\": 8, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 5, \"appeal\": 0, \"career\": 3, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"vdsvdsvds\"}, \"faceComment\": null, \"summaryText\": \"회사의 총점은 8점이며, MBTI 점수가 가장 높습니다. 기업과 사용자 간의 매칭 요약은 다음과 같습니다. 사용자는 경력, MBTI 등에 높은 가중치를 둔 것으로 보이며, 회사 역시 이에 부합하는 특성을 가지고 있습니다. 그러나 회사와 사용자 간의 정보가有限하여 정확한 매칭 점수를 평가하기는 어렵습니다. 이 점수를 바탕으로 기업과 사용자의 적합도를 평가하면, 사용자의 경력과 회사에 대한 이해도가 높아 매칭 점수가 긍정적인 것으로 보입니다. 하지만 더 많은 정보가 필요하여 точ확한 평가는 어려울 것 같습니다.\"}','2025-03-05 09:29:30','2025-03-05 09:29:31'),(12,'51','1','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/51-1738741174387-eb685bdb-c8e1-4d53-9d4e-7cb14babd2d9-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250320%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250320T062750Z&X-Amz-Expires=3600&X-Amz-Signature=cceb192848d4d30c217ae4f856c032440e90ce98d8c9916eb3c2248bd6d868a0&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 51, \"address\": \"321\", \"userName\": \"123\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"11\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/51-1738741174387-eb685bdb-c8e1-4d53-9d4e-7cb14babd2d9-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250320%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250320T062806Z&X-Amz-Expires=3600&X-Amz-Signature=d391728702597a1b94cfee406966b928f256a619aaeea7f6540978a5737393c3&X-Amz-SignedHeaders=host\", \"userIntro\": \"fdsfds\", \"hasApplied\": false, \"matchScore\": {\"total\": 11, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 2, \"career\": 3, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"11\"}, \"faceComment\": null, \"summaryText\": \"이번 매칭 평가에서는 회사와 사용자 간의 적합도를 살펴보겠습니다. 회사와 사용자 간의 매칭 점수는 총 11점이며, 주요 매칭 요인은 기간과 경력입니다. 회사와 사용자는 경력 및 기간면에서 일치성이 있으므로, 해당 매칭은 양쪽에 적합한 것으로 판단됩니다. 사용자와 회사 매칭 적합도는 60%로 평가됩니다.\"}','2025-03-20 06:28:06','2025-03-20 06:28:07'),(14,'54','1','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/55-1739350566378-1dec5c65-b093-496f-867a-8e6b12c9dfbf-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250321%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250321T051313Z&X-Amz-Expires=3600&X-Amz-Signature=4c06638090bc87ac9e795540c52681ffbc7f08244de3e4ad7687a07c6b272aee&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 54, \"address\": \"서울 금천구 독산로 24\", \"userName\": \"백두팔\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"11\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/55-1739350566378-1dec5c65-b093-496f-867a-8e6b12c9dfbf-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250321%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250321T051524Z&X-Amz-Expires=3600&X-Amz-Signature=0c0b3dba5632f7672dcd68292f425906a5b658c6917f86fe0f8fef8398f62b7e&X-Amz-SignedHeaders=host\", \"userIntro\": \"안녕하세요 저는 어렸을 적부터 강인함을 몸에 두루두루 두루치기요\", \"hasApplied\": false, \"matchScore\": {\"total\": 7, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 2, \"career\": 1, \"jobExp\": 1, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"11\"}, \"faceComment\": null, \"summaryText\": \"이 회사의 세부 점수는 총 7점입니다. 기업 소개와 차별점 모두 11이라고 밝혔으며, 사용자는 강인함을 강조했습니다. 그러나 세부 점수중 career, mbti, appeal 점수만 높고 다른 점수는 낮습니다. 따라서 이 기업과 사용자는 MBTI나 직업에 대한 호기심 등 일부 측면에서만 잘 맞을 수 있습니다. 강인함을 강조하는 사용자는 이 회사의 직업이나 회사생활에 대한 요구와 다소 일치하지 않아 전체 적합도는 보통 수준으로評估됩니다.\"}','2025-03-21 05:15:24','2025-03-21 05:15:25'),(16,'62','24','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/62-1742882839319-9ce52e0a-9e1d-45a1-acb5-9476325b0261-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T065913Z&X-Amz-Expires=3600&X-Amz-Signature=4424b920c0465a77b131d5462630814f49b9a46b380aee0b38a187505fe0f3b1&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 62, \"address\": \"retg\", \"userExp\": [\"개발\", \"데이터 분석\"], \"userName\": \"456\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"ㅎㅎㅇㄹㅎㅇㄹ\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/62-1742882839319-9ce52e0a-9e1d-45a1-acb5-9476325b0261-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T065926Z&X-Amz-Expires=3600&X-Amz-Signature=d1328185ef186ee2ac715e45696a8acbd0336437de3e0b60c7d9411c841e58da&X-Amz-SignedHeaders=host\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"hasApplied\": false, \"matchScore\": {\"total\": 10, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 0, \"career\": 1, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅠㅍ츞츛ㅍ\"}, \"faceComment\": null, \"summaryText\": \"이 회사의 세부 점수와 유저 소개, 기업 정보를 바탕으로 기업과 사용자 간의 매칭 요약은 다음과 같습니다. \\n\\n유저와 기업의.mbti, 경력, 근무 기간 부분에서 일부 일치하는 점을 찾을 수 있습니다. 하지만 위치, 직무, 근무 형태, 급여 부분에서는 다소 차이가 있는 것으로 보입니다. 전체적으로 10점 만점에 10점을 기준으로 하면, 6점이라고 할 수 있습니다. 이로서, 사용자와 Unternehmen의 매칭 적합도는 60% 정도입니다.\"}','2025-03-25 06:59:26','2025-03-25 06:59:27'),(18,'54','24','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/55-1739350566378-1dec5c65-b093-496f-867a-8e6b12c9dfbf-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T070007Z&X-Amz-Expires=3600&X-Amz-Signature=b929bf94a0c79ba2e7e900458d6970d97326c3c30b929561e8a50bc8c5d6a189&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 54, \"address\": \"서울 금천구 독산로 24\", \"userExp\": [\"개발\", \"데이터 분석\"], \"userName\": \"백두팔\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"ㅎㅎㅇㄹㅎㅇㄹ\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/55-1739350566378-1dec5c65-b093-496f-867a-8e6b12c9dfbf-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T070035Z&X-Amz-Expires=3600&X-Amz-Signature=16808291e001a6b09ee564a1e465ef31647202f3e430890749c334f4ba6e843d&X-Amz-SignedHeaders=host\", \"userIntro\": \"안녕하세요 저는 어렸을 적부터 강인함을 몸에 두루두루 두루치기요\", \"hasApplied\": false, \"matchScore\": {\"total\": 3, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 1, \"career\": 1, \"jobExp\": 1, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅠㅍ츞츛ㅍ\"}, \"faceComment\": null, \"summaryText\": \"기업과 사용자 간의 매칭 요약은 다음과 같습니다. 사용자의 강인함과 도전정신과 기업의 차별점인 혁신적인 접근법은 잘 매칭됩니다. 그러나 사용자의 정보와 기업의 세부 정보를 더 비교하면 더 좋은 결과가 나올 수 있습니다. 사용자의 강인함과 기업의 소개와 차별점은 매칭이 잘 되어 보입니다.企業과 사용자 간의 적합도는 사용자의 경력과 업무 경험을 고려하면 7~8점 정도로 평가됩니다. Однако 사용자의 위치와 직무 및 작업 유형,薪水에 대한 정보가 부족하여 더 자세한 평가가 필요합니다.\"}','2025-03-25 07:00:35','2025-03-25 07:00:37'),(20,'52','24','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T093656Z&X-Amz-Expires=3600&X-Amz-Signature=10c0eae90ad05e1cf7df65e6a02d8ae9f96d7cbead6caf19bcc5b05dc1f8b851&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 52, \"address\": \"3213\", \"userExp\": [\"개발\", \"데이터 분석\"], \"userName\": \"123\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"ㅎㅎㅇㄹㅎㅇㄹ\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T093727Z&X-Amz-Expires=3600&X-Amz-Signature=0d47eba022162c201200ae7e1abb528c7ac18dce22502d7ca4be79fc6992a264&X-Amz-SignedHeaders=host\", \"userIntro\": \"gfgfdg\", \"hasApplied\": false, \"matchScore\": {\"total\": 6, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 1, \"career\": 4, \"jobExp\": 1, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅠㅍ츞츛ㅍ\"}, \"faceComment\": null, \"summaryText\": \"이 기업과 사용자는 총 6점의 매칭 점수를 기록했습니다. 주요 매칭 요소는 경력과 직무 경험입니다. 기업은 사용자의 경력과 경험에 대한 높은 점수를 부여했습니다. 하지만 위치, 직무 유형, 근무 유형 등 다른 요소에서는 낮은 점수를 받았습니다. 이는 사용자가 이 기업의직업 요구 사항에完全하게 부합하지 않는 것을 의미합니다.enterprise의 차별점은 유연한 근무 환경과 경력 개발 기회입니다. 사용자는 이러한 기업의 특징에 관심을 보입니다. 하지만 사용자의 경력과 경험을 고려할 때, 기업과 사용자 간의 매칭 점수는 6점 밖에 되지 않아, 더욱 체계적인 평가와 고려가 필요합니다.\"}','2025-03-25 09:37:27','2025-03-25 09:37:28'),(22,'61','24','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/61-1741334805017-342f0d8a-db04-4197-bf98-22141996b049-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T093858Z&X-Amz-Expires=3600&X-Amz-Signature=df075b092ded87864af90f08782e4335f49cdaa22b3221fd14c1f9eee44fec6e&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 61, \"address\": \"5435\", \"userExp\": [\"개발\", \"보안\", \"AI 연구\"], \"userName\": \"fdf\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"ㅎㅎㅇㄹㅎㅇㄹ\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/61-1741334805017-342f0d8a-db04-4197-bf98-22141996b049-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T093902Z&X-Amz-Expires=3600&X-Amz-Signature=64091459374c571259271a04701194b1684934477a2204fb14909efec9f94efb&X-Amz-SignedHeaders=host\", \"userIntro\": \"ㅠㅍ츞ㅊ\", \"hasApplied\": false, \"matchScore\": {\"total\": 7, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 1, \"career\": 1, \"jobExp\": 0, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅠㅍ츞츛ㅍ\"}, \"faceComment\": null, \"summaryText\": \"회사와 사용자의 매칭 요약은 다음과 같습니다. 총점 7점 중, 경력과 회사에 대한 Appeal에서는 높은 점수를 받았으나, 위치, 직무, 근무 유형, 업무 경험, 시작일, 급여, 기간 등에서는 낮은 점수를 받았습니다. 회사에서는 독특한 차별점을 보였으며, 사용자의 소개도 회사에 대한 호기심을 나타냅니다. 이러한 요인들을 고려하면, 사용자와 회사의 적합도는 60%로 평가되며, 사용자는 회사에 대한 흥미를 가지고 있으나, 여러 가지 조건이 맞아떨어지지 않아 부분적으로만 일치하는 것으로 보입니다.\"}','2025-03-25 09:39:02','2025-03-25 09:39:04'),(24,'52','25','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250326%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250326T025326Z&X-Amz-Expires=3600&X-Amz-Signature=d1c2b86f41c359a6f15c71aee4e7bca707718560c0dc3de073651fb3b77d918c&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 52, \"address\": \"3213\", \"userExp\": [\"개발\", \"데이터 분석\"], \"userName\": \"123\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"gfgdgdbvcbcbcvb\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250326%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250326T030254Z&X-Amz-Expires=3600&X-Amz-Signature=2da7247ef4cb78ae8855d904dce13f9afc10d3e68ad3582bb46bb46b49b144c4&X-Amz-SignedHeaders=host\", \"userIntro\": \"gfgfdg\", \"hasApplied\": false, \"matchScore\": {\"total\": 5, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 0, \"career\": 4, \"jobExp\": 1, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"fewfewfewf\"}, \"faceComment\": null, \"summaryText\": \"기업과 사용자 간의 매칭 요약은 다음과 같습니다. 사용자의 경력과 근무 경험에 따라 일부 점수가 매겨졌습니다. 그러나 위치, 업무, 근무 형태, 성격 유형, 매력, 시작 날짜, 보수, 기간 등 다양한 기준에서는 일치하지 않아 5점 만점에 5점을 얻지 못했습니다.\\n\\n企業 소개와 차별점은 제공되었으나, 사용자와 직접적인 연결점은ไม 발견되지 않았습니다. 따라서, 더 자세한 정보가 필요합니다. 현재로서는 사용자와 기업의 적합도는 낮은 편으로 보입니다. 더 자세한 정보와 분석이 필요합니다.\"}','2025-03-26 03:02:54','2025-03-26 03:02:55'),(26,'65','24','{\"isLiked\": true, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/65-1743068239286-6ba5ffb1-42d5-441e-b851-dd4563a98a32-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250402%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250402T141202Z&X-Amz-Expires=3600&X-Amz-Signature=f0f147d5093739aa10913ff829010c2eaa18872ff06a2c772ed303679c9ae19d&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 65, \"address\": \"서울 강남구 테헤란로 440\", \"userExp\": [\"개발\", \"데이터 분석\"], \"userName\": \"123\", \"birthdate\": \"2019-08-20T00:00:00.000Z\", \"corpIntro\": \"ㅎㅎㅇㄹㅎㅇㄹ\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/65-1743068239286-6ba5ffb1-42d5-441e-b851-dd4563a98a32-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250402%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250402T141211Z&X-Amz-Expires=3600&X-Amz-Signature=0b6c9ddb41697b752fa10925ddc6af08688d6f4c89b8f98cc2e3ef6f21d28027&X-Amz-SignedHeaders=host\", \"userIntro\": \"ㅠㅇㄹㅎ류ㅠㅇ\", \"hasApplied\": false, \"matchScore\": {\"total\": 11, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 1, \"career\": 1, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅠㅍ츞츛ㅍ\"}, \"faceComment\": null, \"summaryText\": \"총점 11점 중 5점을 차지하는 기간이 가장 높은 점수를 받아, 해당 기업이 장기간 동안 일할 수 있는 기회를 제공한다는 것을 알 수 있습니다. 그 외에 mbti 점수도 3점을 받아, 개인의 성격 특성과 일하는 방식에 대한 고려가 있는 것으로 보입니다. 하지만, 사용자 정보와 기업 정보의 내용은 명확하지 않아, 더 자세한 매칭 요약은 difícil합니다. 하지만, 사용자의 성격과 장기간 일할 수 있는 기회가 있는企業와의 매칭은 좋다고 평가할 수 있습니다.\"}','2025-04-02 14:12:12','2025-04-02 14:12:12'),(29,'26','29','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg\", \"companyData\": {\"userId\": 26, \"address\": \"11\", \"userName\": \"55\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"ㄹㅇㄴㄹㄴㅍㅊㅌㅍ\", \"userImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg\", \"hasApplied\": false, \"matchScore\": {\"total\": 10, \"detail\": {\"job\": 5, \"pay\": 0, \"mbti\": 0, \"appeal\": 0, \"career\": 0, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 5, \"startDate\": 0}}, \"corpDifferent\": \"ㅍㅊㅌㅍㅊㅌㅍ\"}, \"faceComment\": null, \"summaryText\": \"기업 및 사용자 매칭 평가 요약:\\n제공된 정보를 기반으로,企业 소개와 차별점이 상세하게 설명되어 있으나, 사용자 개인 소개가 없음에도 불구하고, 일자리와 업무 유형에서 높은 점수를 획득하여 10점 중 10점을獲得했다. 따라서, 직업 및 업무 유형에 강한 매칭이 이루어졌다고 할 수 있음.企业와 사용자 간의 적합도는 50%로算할 수 있음.\"}','2025-04-03 04:48:47','2025-04-03 04:48:48'),(31,'63','24','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg\", \"companyData\": {\"userId\": 63, \"address\": \"32424\", \"isLiked\": false, \"userName\": \"강감찬\", \"birthdate\": \"1899-11-30T00:00:00.000Z\", \"corpIntro\": \"ㅎㅎㅇㄹㅎㅇㄹ\", \"userImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg\", \"hasApplied\": false, \"matchScore\": {\"total\": 0, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 0, \"career\": 0, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅠㅍ츞츛ㅍ\"}, \"faceComment\": null, \"summaryText\": \"기업과 사용자 간의 매칭 요약을 위해 제공된 모든 항목의 점수는 0점으로, 이는 둘 사이의 적합도가 매우 낮거나 정보가 부족함을 나타냅니다. 기업의 소개와 차별점, 사용자의 개인 소개는 제공되지 않았기 때문에 추가적인 평가가 어렵습니다. 제공된 정보만으로는 둘 사이의 적합도를 평가하기가 어렵지만, 모두 0점이라는 점으로 미루어 보아 현재로서는 둘 사이의 매칭 적합도가 낮은 것으로 평가됩니다. 더 자세한 정보가 필요합니다.\"}','2025-04-03 07:28:23','2025-04-03 07:28:24'),(33,'4','1','{\"isLiked\": true, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg\", \"companyData\": {\"userId\": 4, \"address\": \"fd\", \"isLiked\": false, \"userName\": \"aa\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"11\", \"userImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg\", \"hasApplied\": false, \"matchScore\": {\"total\": 0, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 0, \"career\": 0, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"11\"}, \"faceComment\": null, \"summaryText\": \"기업과 사용자 간의 매칭 점수는 0점입니다. 이는 두 측면에서 아무런 일치점이나 유사성이 발견되지 않았음을 의미합니다. 기업에 대한 소개와 차별점이 있으나, 개인 소개가 없어 비교할 데이터가 부족합니다. 따라서, 기업과 사용자의 적합도는 평가할 수 없습니다. 더욱详细한 정보가 필요합니다.\"}','2025-04-03 09:44:15','2025-04-03 09:44:16'),(35,'52','30','{\"isLiked\": true, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250403%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250403T125500Z&X-Amz-Expires=3600&X-Amz-Signature=8a575a23a9c1bf27ec53e4525d86151222de863a3aaebcaaefd24e59eadf4895&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 52, \"address\": \"3213\", \"isLiked\": false, \"userExp\": [\"개발\", \"데이터 분석\"], \"userName\": \"123\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"dgfd\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250403%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250403T125522Z&X-Amz-Expires=3600&X-Amz-Signature=9dfada7b506e1114d2a25e6878fdf6f600ecc6714aa224dd46df0f0e89241cc2&X-Amz-SignedHeaders=host\", \"userIntro\": \"gfgfdg\", \"hasApplied\": false, \"matchScore\": {\"total\": 6, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 0, \"career\": 4, \"jobExp\": 1, \"period\": 1, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"gfdbfdb\"}, \"faceComment\": null, \"summaryText\": \"企業와 사용자 간의 매칭 요약은 다음과 같습니다. \\ncareer 점수는 4점으로 높지만, 다른 категор리 점수가 낮아 총점은 6점입니다. \\ndgfd 기업은 gfdbfdb의 차별점을 가지고 있으며, gfgfdg 사용자는 이에 매력을 느낄 수 있습니다. \\n기업과 사용자 간의 적합도는 60%로 중간 수준입니다. 사용자의 경력과 기업의 특성이 잘 맞을 때 더 높은 매칭 점수를 기대할 수 있습니다.\"}','2025-04-03 12:55:22','2025-04-03 12:55:24'),(37,'51','30','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/51-1738741174387-eb685bdb-c8e1-4d53-9d4e-7cb14babd2d9-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250403%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250403T125500Z&X-Amz-Expires=3600&X-Amz-Signature=c24bc1b9ad312b3b0cc2c4a5d1866515f47ac4159a5d8bfd19d5e90964c02230&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 51, \"address\": \"321\", \"isLiked\": false, \"userExp\": [\"개발\", \"데이터 분석\"], \"userName\": \"123\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"dgfd\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/51-1738741174387-eb685bdb-c8e1-4d53-9d4e-7cb14babd2d9-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250403%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250403T125526Z&X-Amz-Expires=3600&X-Amz-Signature=c57e5d6c015583328524ec4f362236dbc8b47ffdf6bdc266ebc4896c46ff42a1&X-Amz-SignedHeaders=host\", \"userIntro\": \"fdsfds\", \"hasApplied\": false, \"matchScore\": {\"total\": 6, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 1, \"career\": 3, \"jobExp\": 1, \"period\": 1, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"gfdbfdb\"}, \"faceComment\": null, \"summaryText\": \"기업과 사용자 간의 매칭 요약은 다음과 같습니다. 사용자의 경력과 업무 경험, 입사 예정일 및 근무 기간의 요구와 일치하는 부분이 있습니다. Unternehmen의 장점은 경력 Developemen에 중점을 둔 것으로 보이며, 사용자는 이 점을 높이 평가합니다. 그러나 위치, 직무, 근무 유형, 성격 유형 등의 다른 요소에서는 일치하지 않는 부분이 있습니다. \\n총점 6점에서 보듯이, 약 60% 정도의 부합 정도로 중점을 둔 사항에 대해 일치하는 부분이 보이고 있습니다.\"}','2025-04-03 12:55:26','2025-04-03 12:55:27'),(39,'22','24','{\"isLiked\": true, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/22-1738658881941-e1c1d943-a44f-4f7e-9125-9de5fc490069-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250407%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250407T014236Z&X-Amz-Expires=3600&X-Amz-Signature=09b9e177c9498766d5b82e4ef10c914591a9b7cc41b7a1423883b90cca905bf1&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 22, \"address\": \"321\", \"isLiked\": false, \"userExp\": [], \"userName\": \"22\", \"birthdate\": \"1987-02-02T00:00:00.000Z\", \"corpIntro\": \"ㅎㅎㅇㄹㅎㅇㄹ\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/22-1738658881941-e1c1d943-a44f-4f7e-9125-9de5fc490069-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250407%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250407T014244Z&X-Amz-Expires=3600&X-Amz-Signature=d445c8c1e235f5194da6936273dbe894b13e79cd3bf40ea5fe644e7f8801afcd&X-Amz-SignedHeaders=host\", \"userIntro\": \"\", \"hasApplied\": false, \"matchScore\": {\"total\": 1, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 0, \"career\": 1, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅠㅍ츞츛ㅍ\"}, \"faceComment\": null, \"summaryText\": \"기업과 사용자 간의 매칭 요약은 다음과 같습니다. \\n\\n총점 1점 중 1점을 차지하는 커리어가 가장 높은 점수를 기록했습니다. 이는 사용자의 경력과 기업의 요구가 어느 정도 일치한다는 것을 의미합니다. 그러나他の 항목에서는 일치하는 점수가不存在하여 더详한 информации가 필요합니다.\\n\\nenterprise와 사용자 간의 적합도는 약 10% 수준으로 낮습니다. 사용자의 경력과 기업의 요구가 부분적으로 일치하지만, 위치, 업무, 근무 형태, 성격 유형, 지원 동기, 근무 경험, 시작 날짜, 급여, 기간 등 다른 사항에서는 일치하는 점수가不存在합니다. 따라서 더 많은 정보가 필요하여 사용자와 기업의 더 자세한 소개가 필요합니다.\"}','2025-04-07 01:42:44','2025-04-07 01:42:46'),(41,'62','29','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": 84, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/62-1742882839319-9ce52e0a-9e1d-45a1-acb5-9476325b0261-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250407%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250407T092921Z&X-Amz-Expires=3600&X-Amz-Signature=2b03c39d10061c645b141e67dcfc76c77b74841873b9799737883e1814580882&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 62, \"address\": \"retg\", \"isLiked\": false, \"userExp\": [\"개발\", \"데이터 분석\"], \"userName\": \"신유민\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"ㄹㅇㄴㄹㄴㅍㅊㅌㅍ\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/62-1742882839319-9ce52e0a-9e1d-45a1-acb5-9476325b0261-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250407%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250407T092923Z&X-Amz-Expires=3600&X-Amz-Signature=4c193e84f3c8161deb746d9c4a4cffb6919e6d58f1ba8e5b42a82a5dee802516&X-Amz-SignedHeaders=host\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"hasApplied\": true, \"matchScore\": {\"total\": 4, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 0, \"career\": 1, \"jobExp\": 2, \"period\": 1, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅍㅊㅌㅍㅊㅌㅍ\"}, \"faceComment\": \"84점: 고양이형, 예리한 눈+가는 턱이 도시적. 독립적이지만 감수성 있어 조화 이루면 인기와 성취 모두 기대돼요.\", \"summaryText\": \"AI 요약 로딩 중...\"}','2025-04-07 09:29:26','2025-04-07 09:29:26'),(42,'54','29','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/55-1739350566378-1dec5c65-b093-496f-867a-8e6b12c9dfbf-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250407%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250407T092927Z&X-Amz-Expires=3600&X-Amz-Signature=d721b13a3d4e0affb65c96b998b76b097f339e2819c7cfe5f05571b788fb9d30&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 54, \"address\": \"서울 금천구 독산로 24\", \"isLiked\": false, \"userExp\": [\"개발\", \"데이터 분석\"], \"userName\": \"백두팔\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"ㄹㅇㄴㄹㄴㅍㅊㅌㅍ\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/55-1739350566378-1dec5c65-b093-496f-867a-8e6b12c9dfbf-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250407%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250407T092932Z&X-Amz-Expires=3600&X-Amz-Signature=4459c2c876436142c2e9967a9b1532e5f5876236c56ebb1507d3aa89036c90bd&X-Amz-SignedHeaders=host\", \"userIntro\": \"안녕하세요 저는 어렸을 적부터 강인함을 몸에 두루두루 두루치기요\", \"hasApplied\": false, \"matchScore\": {\"total\": 15, \"detail\": {\"job\": 5, \"pay\": 0, \"mbti\": 0, \"appeal\": 2, \"career\": 1, \"jobExp\": 2, \"period\": 0, \"location\": 0, \"workType\": 5, \"startDate\": 0}}, \"corpDifferent\": \"ㅍㅊㅌㅍㅊㅌㅍ\"}, \"faceComment\": null, \"summaryText\": \"이 회사와 사용자의 매칭 요약은 다음과 같습니다. 사용자는 강인함을 몸에 두루두루 두루치기요로 소개하며, 회사 점수 중 job과 workType에서 높은 점수를 기록했습니다. 그러나 location, mbti, startDate, pay, period에서 thấp은 점수를 보였습니다. 총점은 15점 중 15점을 획득했으며, 이는 좋은 매칭 점수입니다. 그러나 사용자 소개와 기업 소개가 너무 단편적이라 더 자세한 정보를 필요로 합니다. 전체적으로는 사용자가 회사에 관심을 가질 수 있는 요소가 존재하지만, 더 많은 정보가 필요합니다.\"}','2025-04-07 09:29:32','2025-04-07 09:29:33'),(44,'2','29','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg\", \"companyData\": {\"userId\": 2, \"address\": \"fd\", \"isLiked\": false, \"userName\": \"ㅎㄹㅇ\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"ㄹㅇㄴㄹㄴㅍㅊㅌㅍ\", \"userImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_image.jpg\", \"hasApplied\": false, \"matchScore\": {\"total\": 10, \"detail\": {\"job\": 5, \"pay\": 0, \"mbti\": 0, \"appeal\": 0, \"career\": 0, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 5, \"startDate\": 0}}, \"corpDifferent\": \"ㅍㅊㅌㅍㅊㅌㅍ\"}, \"faceComment\": null, \"summaryText\": \"이 사용자와 기업은 총점 10점 중 10점을 획득하였습니다. 사용자의 정보가 없어 개인별 맞춤형 평가가 어려우나, 제공된 정보를 바탕으로 기업과 사용자 간의 일치율은 100%입니다. 그러나 사용자의 상세 정보가 отсутств하여 종합적인 평가를 하기 어렵습니다. 일자리 유형과 직무 분야에서만 높은 점수를 획득하였으며, 다른 요소에서는 낮은 점수를 받았습니다. 더 자세한 사용자 정보가 필요합니다.\"}','2025-04-07 09:29:37','2025-04-07 09:29:38'),(46,'65','29','{\"isLiked\": true, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/65-1743068239286-6ba5ffb1-42d5-441e-b851-dd4563a98a32-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250407%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250407T093137Z&X-Amz-Expires=3600&X-Amz-Signature=b8ebed9999f7f6eee1f5383ca8d881e3107a7dbef1d7b5222ca30d2af52ca0d3&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 65, \"address\": \"서울 강남구 테헤란로 440\", \"isLiked\": true, \"userExp\": [\"개발\", \"데이터 분석\"], \"userName\": \"진병천\", \"birthdate\": \"2019-08-20T00:00:00.000Z\", \"corpIntro\": \"ㄹㅇㄴㄹㄴㅍㅊㅌㅍ\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/65-1743068239286-6ba5ffb1-42d5-441e-b851-dd4563a98a32-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250407%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250407T093138Z&X-Amz-Expires=3600&X-Amz-Signature=ce7c10e51d8d0af5a8fac86ba77083746925785b576c345c15952faa463c3305&X-Amz-SignedHeaders=host\", \"userIntro\": \"ㅠㅇㄹㅎ류ㅠㅇ\", \"hasApplied\": false, \"matchScore\": {\"total\": 6, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 2, \"career\": 1, \"jobExp\": 2, \"period\": 1, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅍㅊㅌㅍㅊㅌㅍ\"}, \"faceComment\": null, \"summaryText\": \"사용자와 기업의 매칭 점수는 6점입니다. 사용자의 경력과 직무 경험, 기업의 매력과 근무 기간에서 높은 점수를 획득하였습니다. 그러나 위치, 직무, 근무 형태, 성격 유형, 근무 시작일, 급여, 계약 기간 등에서는 낮은 점수를 받았습니다. 이 정보를 바탕으로 본다면, 사용자와 기업의 매칭은 부분적으로 일치하지만, 일부 요소에서는 다소 불일치가 존재하는 것으로 보입니다. 따라서, 사용자와 기업의 적합도는 중간 정도로 평가할 수 있습니다.\"}','2025-04-07 09:31:38','2025-04-07 09:31:40'),(48,'65','34','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": null, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/65-1743068239286-6ba5ffb1-42d5-441e-b851-dd4563a98a32-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250408%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250408T070033Z&X-Amz-Expires=3600&X-Amz-Signature=795d061461afa69e0379ca3857871c254f25569c7722366daa55fad8c3cca6d9&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 65, \"address\": \"서울 강남구 테헤란로 440\", \"isLiked\": false, \"userExp\": [\"개발\", \"데이터 분석\"], \"userName\": \"진병천\", \"birthdate\": \"2019-08-20T00:00:00.000Z\", \"corpIntro\": \"bcbvcb\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/65-1743068239286-6ba5ffb1-42d5-441e-b851-dd4563a98a32-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250408%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250408T070036Z&X-Amz-Expires=3600&X-Amz-Signature=d9c5629bae2f0c6a9f9d27984bafb0b6be90b1b23375bfc1ebd355941ae284e3&X-Amz-SignedHeaders=host\", \"userIntro\": \"ㅠㅇㄹㅎ류ㅠㅇ\", \"hasApplied\": false, \"matchScore\": {\"total\": 11, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 2, \"career\": 1, \"jobExp\": 2, \"period\": 3, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ewfewfew\"}, \"faceComment\": null, \"summaryText\": \"기업과 사용자 간의 매칭 요약은 다음과 같습니다. 전체 점수는 11점이며, 사용자의 MBTI와 경력, appeal, jobExp 점수가 높습니다. 그러나 location, job, workType 등의 점수가 낮으로 나타나 사용자의 요구와 Unternehmen의 제공 서비스가 다소 부합하지 않는 것으로 보입니다. 따라서 총점 11점 중 8점을 획득하여 72.7%의 적합도를 가지며, 사용자와 Unternehmen 간의 매칭은 부분적으로만 적합한 것으로 평가됩니다.\"}','2025-04-08 07:00:37','2025-04-08 07:00:38'),(50,'62','34','{\"isLiked\": false, \"userData\": {\"userName\": \"이름 없음\", \"userIntro\": \"개인 소개 없음\"}, \"faceScore\": 84, \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/62-1742882839319-9ce52e0a-9e1d-45a1-acb5-9476325b0261-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250408%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250408T090825Z&X-Amz-Expires=3600&X-Amz-Signature=f1301fb2785964fde41ee9d0bbbb53569ea44ad7e0fcd69c7c81b18bf28a53d3&X-Amz-SignedHeaders=host\", \"companyData\": {\"userId\": 62, \"address\": \"retg\", \"isLiked\": false, \"userExp\": [\"개발\", \"데이터 분석\"], \"userName\": \"신유민\", \"birthdate\": \"1989-08-20T00:00:00.000Z\", \"corpIntro\": \"bcbvcb\", \"userImage\": \"https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/62-1742882839319-9ce52e0a-9e1d-45a1-acb5-9476325b0261-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250408%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250408T090831Z&X-Amz-Expires=3600&X-Amz-Signature=d99e8eb43ae1a70ce81cb858be9822ce064165053a7e5c195bcd1632426fca48&X-Amz-SignedHeaders=host\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"hasApplied\": true, \"matchScore\": {\"total\": 9, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 0, \"career\": 1, \"jobExp\": 2, \"period\": 3, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ewfewfew\"}, \"faceComment\": \"84점: 고양이형, 예리한 눈+가는 턱이 도시적. 독립적이지만 감수성 있어 조화 이루면 인기와 성취 모두 기대돼요.\", \"summaryText\": \"기업과 사용자 간의 매칭 요약은 다음과 같습니다. 사용자의 경력과 경험은 기업에서 요구하는 사항에 부합하는 요소는 있으나, 사용자의 위치와 직무 등은 기업의 조건과 다소 부합하지 않습니다. MBTI와 기간 등은 사용자와 기업에서 원하는 사항에 어느 정도 부합합니다. 그러나 사용자의 소개와 기업의 소개에는 충분한 정보가 없어 정확한 매칭 점수는 9점이므로,enterprise와 사용자의 매칭은 50% 정도로 평가 됩니다.\"}','2025-04-08 09:08:33','2025-04-08 09:08:34');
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
INSERT INTO `match_user_card_cache` VALUES (1,'53','6','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/6-1737450590074-0a67c443-9465-4820-b339-2380ca0abb9b-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T060513Z&X-Amz-Expires=3600&X-Amz-Signature=bd98edf23dbdce1d9e1c25c2399e23b93bef784efe4a4bd43f8cf789f1efe404&X-Amz-SignedHeaders=host\", \"isApplied\": true, \"companyData\": {\"corpId\": 6, \"applied\": true, \"corpName\": \"gfdfg\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/6-1737450590074-0a67c443-9465-4820-b339-2380ca0abb9b-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T060518Z&X-Amz-Expires=3600&X-Amz-Signature=fe7da2acf25176b08655c1718eaeff1755474929cb3fca19b1415dfcc01b24a9&X-Amz-SignedHeaders=host\", \"corpIntro\": \"fdsfdsv\", \"userIntro\": \"hfdgdf\", \"corpAdrees\": \"서울 성동구 난계로 67\", \"matchScore\": {\"total\": 8, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 5, \"appeal\": 0, \"career\": 3, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"vdsvdsvds\"}, \"summaryText\": \"매칭 요약: \\n이 사용자는 기업과 8점의 매칭 điểm수를 보였습니다. 위치와 업무 유형이 일치하지 않으며, 직업 경험과 시작 일자, 급여, 근무 기간 등이 일치하지 않는 것으로 보입니다. HOWEVER, mbti와 경력 등에서 일부 일치하는 점을 보이고 있습니다. \\n\\n적합도: \\n직장 및 작업 유형 등에서 일치하지 않는 점이 많아,企業과 사용자 간의 적합도는 약 20% 정도로 평가할 수 있습니다. 사용자의자기소개와企業소개,企業의차별점 등을 고려하여 더 높은 매칭 점수를 얻으려면, 사용자의 경력과 mbti를 고려하여 기업이 사용자에게 제공할 수 있는 내용을 강조할 필요가 있습니다.\"}','2025-03-05 06:05:19','2025-03-05 06:05:19'),(2,'53','5','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": true, \"companyData\": {\"corpId\": 5, \"applied\": true, \"corpName\": \"00\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"00\", \"userIntro\": \"hfdgdf\", \"corpAdrees\": \"00\", \"matchScore\": {\"total\": 11, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 2, \"career\": 3, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"00\"}, \"summaryText\": \"총점은 11점입니다. 사용자와 기업의 매칭 요약은如下입니다. \\n\\n- 경력, 기간, Appeal 측면에서는 사용자와 기업이 일치하는 부분이 있습니다. 그러나 사용자의 관심사나 성향 등에서의 매칭 점수는 낮게 나왔습니다. \\n- 이러한 점을 고려하여 유저와 기업의 적합도는 중간 정도로 평가됩니다. \\n\\n회사가 제공하는 경력 개발의 기회나 업무의 안정성 등은 사용자의 경력 및 관심사와 어느 정도 일치합니다. 그러나 사용자의 성격이나 업무 유형 등에서의 일치는 낮습니다. 따라서, استخدام자와 기업의 매칭은 부분적인 일치만 존재하며, 더욱 자세한 정보가 필요합니다.\"}','2025-03-05 06:05:34','2025-03-05 06:05:34'),(3,'53','4','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/4-1738917382419-b19a9c1e-4e3d-4f46-86ee-cec6c20a354a-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T060513Z&X-Amz-Expires=3600&X-Amz-Signature=01a11f44289509540cb0eeb4a6098e1bd5297682a1a65785365fa9a230260c87&X-Amz-SignedHeaders=host\", \"isApplied\": true, \"companyData\": {\"corpId\": 4, \"applied\": true, \"corpName\": \"6546\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/4-1738917382419-b19a9c1e-4e3d-4f46-86ee-cec6c20a354a-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T060537Z&X-Amz-Expires=3600&X-Amz-Signature=264e2bc29a2bf016d738a19e03b6923063cfb7c6014371f4b11757000e208c00&X-Amz-SignedHeaders=host\", \"corpIntro\": \"호ㅓ호ㅓㅎ\", \"userIntro\": \"hfdgdf\", \"corpAdrees\": \"6546\", \"matchScore\": {\"total\": 4, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 0, \"career\": 3, \"jobExp\": 0, \"period\": 1, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"호ㅓ호ㅓㅗㅎ\"}, \"summaryText\": \"기업의 총점은 4점이며, 이는 다소 낮은 편입니다. 사용자와 기업의 매칭 점수는 주로 경력(career)과 기간(period) 부분에서 결정되었습니다. 기업의 소개와 차별점, 사용자의 자기소개와의 일치率는 낮아 보입니다. 따라서 사용자와 기업 간의 적합도는 약 20% 정도로 평가됩니다. 더욱详细한 정보가 필요합니다.\"}','2025-03-05 06:05:38','2025-03-05 06:05:38'),(4,'53','3','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 3, \"applied\": false, \"corpName\": \"22\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"22\", \"userIntro\": \"hfdgdf\", \"corpAdrees\": \"22\", \"matchScore\": {\"total\": 13, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 5, \"appeal\": 0, \"career\": 3, \"jobExp\": 0, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"22\"}, \"summaryText\": \"Empresa와 사용자 간의 매칭 결과를 요약하면 다음과 같습니다. \\n\\n총점 13점에서 mbti와 period 항목이 각각 5점으로 높습니다. 따라서 사용자의 성격 유형과 근무 형태가企業의 요구 사항과 일치합니다. 그러나 위치, 직무, 근무 형태, 근무 기간, 급여 등 다른 항목에서 낮은 점수를 받았습니다.\\n\\n이러한 점을 고려하면 기업과 사용자 간의 적합도는 약 40%로 평가됩니다. 사용자는 기업의 要求 사항 일부에 부합하지만, 其他 요소에서는 큰 차이를 보이는 것으로 나타납니다. 두 가지 모두를 중시하는 기업과 사용자가 서로를 이해하고, 서로의차이점을 보완한다면 더好的匹配이 될 수 있을 것 같습니다.\"}','2025-03-05 06:05:59','2025-03-05 06:05:59'),(5,'53','1','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T060513Z&X-Amz-Expires=3600&X-Amz-Signature=8fc8d5568459d2db50762abbba8768b45154cd7d8053b75bb00230849e770682&X-Amz-SignedHeaders=host\", \"isApplied\": false, \"companyData\": {\"corpId\": 1, \"applied\": false, \"corpName\": \"11\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T060607Z&X-Amz-Expires=3600&X-Amz-Signature=f12af7fbeea78023703d26feec7b1989cd2f587a3d7bee9f9f20fc2e96463b6e&X-Amz-SignedHeaders=host\", \"corpIntro\": \"11\", \"userIntro\": \"hfdgdf\", \"corpAdrees\": \"11\", \"matchScore\": {\"total\": 11, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 2, \"career\": 3, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"11\"}, \"summaryText\": \"제공된 정보를 바탕으로 기업과 사용자 간의 매칭을 평가하면, 총점은 11점입니다. 사용자의 경력 및 근무 기간에 대한 점수는 높은 편이며, 기업의 소개와 차별점 также 높은 점수를 받았습니다. 그러나 사용자의 자기소개는 매우 짧아 정확한 매칭을 위해 더 많은 정보가 필요해 보입니다. 기업의 매력요소와 사용자의 경력 및 근무 기간은 잘 맞는 것으로 보이지만, 다른 요소에 대해서는 더 많은 정보가 필요합니다. 매칭 적합도는 60% 내외로 평가됩니다.\"}','2025-03-05 06:06:08','2025-03-05 06:06:08'),(6,'30','1','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T061622Z&X-Amz-Expires=3600&X-Amz-Signature=3a99093a90c9a44d0674d792c78bd18cde10845ff5b8a3f1ed7f6d492c673cc2&X-Amz-SignedHeaders=host\", \"isApplied\": false, \"companyData\": {\"corpId\": 1, \"applied\": false, \"corpName\": \"11\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T061629Z&X-Amz-Expires=3600&X-Amz-Signature=81d25385e710b3b64d54a65f2f1e2510f21efc4d0af28c6f0b7e441aad39ff0f&X-Amz-SignedHeaders=host\", \"corpIntro\": \"11\", \"userIntro\": \"11\", \"corpAdrees\": \"11\", \"matchScore\": {\"total\": 14, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 2, \"career\": 3, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"11\"}, \"summaryText\": \"企業과의 매칭 평가 결과, 총점은 14점입니다. 기업 소개, 기업 차별점, 사용자 자기소개 모두 11점으로 높은 평가를 받았습니다.しかし, 기업과 사용자의 세부 사항의 일치도는 14점으로 다소 낮은 편입니다. 특히, 위치, 직무, 근무 형태, 근무\"}','2025-03-05 06:16:31','2025-03-05 06:16:31'),(7,'55','1','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T061729Z&X-Amz-Expires=3600&X-Amz-Signature=d90768876defb6e3286ae3cef86d1f5a8a2dce723c8498a6a81ef428db7b7db2&X-Amz-SignedHeaders=host\", \"isApplied\": false, \"companyData\": {\"corpId\": 1, \"applied\": false, \"corpName\": \"11\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T061735Z&X-Amz-Expires=3600&X-Amz-Signature=f93431f268e508af9af19fa5f5b884ce4435ef3533588c79fab48f2dfa41bad6&X-Amz-SignedHeaders=host\", \"corpIntro\": \"11\", \"userIntro\": \"서비스 직군을 좋아하고 일을 열심히 하고 돈이 필요 없습니다.\", \"corpAdrees\": \"11\", \"matchScore\": {\"total\": 13, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 2, \"career\": 2, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"11\"}, \"summaryText\": \"총점 13점 중 5점을 차지하는 기간 점수와 3점의 MBTI 점수가 높은 것으로 보아, Unternehmen Introduction 및 Enterprise 차별점이 좋은 기업으로 보입니다. 또한, 사용자 자기소개서에서 서비스 직군을 좋아하고 일을 열심히 하며 돈이 필요 없다고 한 점을 고려하면, 사용자의 valore와 기업의 introducción이 일치하는 부분이 있습니다. 그러나, career 점수와 appeal 점수가 낮아 사용자의 경력과 직무의 특성이 기업과 완전히 일치하는지는 확인이 필요합니다.因此, 기업과 사용자 간의 적합도는 약 60% 정도로 평가됩니다.\"}','2025-03-05 06:17:37','2025-03-05 06:17:37'),(8,'56','1','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T061822Z&X-Amz-Expires=3600&X-Amz-Signature=0f25214d4a9ba2953ffea36196160e3ad8fa7a878addd9b79781fa25e96d536d&X-Amz-SignedHeaders=host\", \"isApplied\": false, \"companyData\": {\"corpId\": 1, \"applied\": false, \"corpName\": \"11\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250305%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250305T061826Z&X-Amz-Expires=3600&X-Amz-Signature=dca6f14151e964f8a8d04b354994e8c94855111a95d23d552b543c779dad72c8&X-Amz-SignedHeaders=host\", \"corpIntro\": \"11\", \"userIntro\": \"나는 자랑스러운 태극기 앞에\", \"corpAdrees\": \"11\", \"matchScore\": {\"total\": 14, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 2, \"career\": 3, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"11\"}, \"summaryText\": \"회사는 총 14점 중 11점을 차별점과 소개에서 획득하였습니다. 하지만 사용자와의 매칭 점수는 14점 중 3점만이 career와 mbti에서득alg됩니다. 이것은 사용자의 자기소개와 기업의 소개가 크게 일치하지 않음을 시사합니다. 따라서 매칭 적합도는 약 30% 수준으로 낮습니다.\"}','2025-03-05 06:18:27','2025-03-05 06:18:27'),(9,'21','4','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/4-1738917382419-b19a9c1e-4e3d-4f46-86ee-cec6c20a354a-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T020938Z&X-Amz-Expires=3600&X-Amz-Signature=c3297face7478a52c61bcd8549b99599c0730771d495d19b9cf77cbd624d466f&X-Amz-SignedHeaders=host\", \"isApplied\": false, \"companyData\": {\"corpId\": 4, \"applied\": false, \"corpJobs\": [\"바리스타\", \"주방장/조리사\", \"고객상담/인바운드\"], \"corpName\": \"6546\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/4-1738917382419-b19a9c1e-4e3d-4f46-86ee-cec6c20a354a-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T020955Z&X-Amz-Expires=3600&X-Amz-Signature=b10f2fb31de69275151876be6c13142368c94823fe16e0dd3b9645038f8bb6f6&X-Amz-SignedHeaders=host\", \"corpIntro\": \"호ㅓ호ㅓㅎ\", \"userIntro\": \"\", \"corpAdrees\": \"6546\", \"matchScore\": {\"total\": 0, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 0, \"career\": 0, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"호ㅓ호ㅓㅗㅎ\"}, \"summaryText\": \"기업과 사용자 간의 매칭 요약은 다음과 같습니다. 현재 제공된 정보를 바탕으로, 총점은 0점이며, 모든 평가 항목에서 0점을 기록하고 있습니다. 이는 사용자의 자기소개와 기업의 소개가 서로 일치하거나 매칭되는 요소가 존재하지 않는다는 것을 의미합니다.\\n\\n-enterprise 소개와 차별점에 대한 정보만 제공되어서, 더 자세한 분석은 어려워 보입니다. 사용자의 정보가 제공되지 않아 회사와의 매칭 점수를 계산할 수 없습니다.\\n\\n추가적인 정보가 필요할 것으로 보이며, 사용자의 자기소개와 더详한 기업 정보가 제공된다면, 보다 정확하고详细한 매칭 분석이 가능할 것입니다.\"}','2025-03-25 02:09:57','2025-03-25 02:09:57'),(10,'62','6','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/6-1737450590074-0a67c443-9465-4820-b339-2380ca0abb9b-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T061002Z&X-Amz-Expires=3600&X-Amz-Signature=bf6ed0cc8f8ecda69f9612d3055509d48cec54ed291e6371b1e3effe05925f54&X-Amz-SignedHeaders=host\", \"isApplied\": false, \"companyData\": {\"corpId\": 6, \"applied\": false, \"corpJobs\": [\"캐셔/카운터\", \"프로그래머\", \"방송스텝/촬영보조\"], \"corpName\": \"gfdfg\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/6-1737450590074-0a67c443-9465-4820-b339-2380ca0abb9b-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T061008Z&X-Amz-Expires=3600&X-Amz-Signature=97419d82034fc0dfaab442b87edc9333fdb4a9757e34e7a8bbe01198967e4b0b&X-Amz-SignedHeaders=host\", \"corpIntro\": \"fdsfdsv\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"서울 성동구 난계로 67\", \"matchScore\": {\"total\": 11, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 5, \"appeal\": 0, \"career\": 1, \"jobExp\": 0, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"vdsvdsvds\"}, \"summaryText\": \"기업은 사용자와의 총점 11점 중 12가지 항목에서 차별점과 경력을 제외하고는 대부분 낮은 점수를 보였습니다. 기업의 소개와 차별점은 fdsfdsv와 vdsvdsvds로 각각 소개되었으나, 사용자의 자기소개와의 연결고리는 확인되지 않았습니다. 사용자의 자기소개를 보고하면 ㅜㅜ퓨ㅜㅠ풒로 감정적인 측면이 강한 것으로 보입니다. 따라서 이 기업과 사용자의 매칭은 MBTI와 기간에서만 어느 정도의 호응을 보였습니다. 하지만, 사용자의 감정적인 자기소개와 기업 소개 및 차별점은 서로 연관성이 낮아 매칭 적합도가 낮은 것으로 평가됩니다. 매칭 점수는 11점 중 5점(MBTI 5점, 기간 5점, 경력 1점)을 얻었지만, 사용자의 자기소개와 기업의 정보가 서로 연결되어 있지 않아 적합도가 낮습니다.\"}','2025-03-25 06:10:10','2025-03-25 06:10:10'),(11,'62','5','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 5, \"applied\": false, \"corpJobs\": [\"여행/캠프/레포츠\", \"쇼핑몰인바운드\", \"서빙\"], \"corpName\": \"00\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"00\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"00\", \"matchScore\": {\"total\": 3, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 1, \"career\": 1, \"jobExp\": 1, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"00\"}, \"summaryText\": \"기업과 사용자 간의 매칭 요약은 다음과 같습니다. 총점 3점 중, 경력 및 업무 매력도, 취업 경험 등 몇몇 단면에서 일치하는 항목이 있지만, 대다수의 항목에서 부합하지 않는 것으로 나타났습니다. 기업과 사용자 간의 전체적인 적합도는 낮은 편입니다. 더 자세한 정보가 필요합니다.\"}','2025-03-25 06:10:20','2025-03-25 06:10:20'),(12,'62','1','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T061002Z&X-Amz-Expires=3600&X-Amz-Signature=086ee84773a70dc2006f0568dd609334dfe2abb37faf38643d280d5783bdc5c3&X-Amz-SignedHeaders=host\", \"isApplied\": false, \"companyData\": {\"corpId\": 1, \"applied\": false, \"corpJobs\": [\"서빙\", \"매장 관리/판매\"], \"corpName\": \"11\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T061024Z&X-Amz-Expires=3600&X-Amz-Signature=683f55f4a61e62887cc9621f5dbce2b43829c2029d296ef5d2a60c51c25e859d&X-Amz-SignedHeaders=host\", \"corpIntro\": \"11\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"11\", \"matchScore\": {\"total\": 2, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 0, \"career\": 1, \"jobExp\": 1, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"11\"}, \"summaryText\": \"이 사용자는 해당 기업과 career, jobExpAspectRatio점에서 2점의 매칭 점수를 얻었습니다.그러나 다른 항목에서는 매칭 点이 отсутств했습니다. 사용자의 자기소개가 불충분하여Precise한 평가가 어려웠습니다. 사용자와 기업의 소개, 차별점이 부족하여, 사용자의 선호도와 관심사를 정확하게 파악하기 어렵습니다. 따라서,企业와 사용자의 매칭 적합도는較低로 평가되며, 더 많은 정보가 필요합니다.\"}','2025-03-25 06:10:25','2025-03-25 06:10:25'),(13,'62','7','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/7-1740644014526-9afcd2af-1908-4135-a310-74cf80947add-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T070045Z&X-Amz-Expires=3600&X-Amz-Signature=d3743eb536741a9a55914a0c62b9549632060e1c899e07d234299ef8daa7624b&X-Amz-SignedHeaders=host\", \"isApplied\": false, \"companyData\": {\"corpId\": 7, \"applied\": false, \"corpJobs\": [\"공사/건설현장\"], \"corpName\": \"567\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/7-1740644014526-9afcd2af-1908-4135-a310-74cf80947add-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T070052Z&X-Amz-Expires=3600&X-Amz-Signature=60c09f319e6777d616a7e38a7efe5952c58f250b2dcc10f477b8a63e73ed0649&X-Amz-SignedHeaders=host\", \"corpIntro\": \"ㅎㅎㅇㄹㅎㅇㄹ\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"4324\", \"matchScore\": {\"total\": 10, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 0, \"career\": 1, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅠㅍ츞츛ㅍ\"}, \"summaryText\": \"사용자와 기업의 매칭 요약입니다. 총점 10점 중 10점이 맞았습니다. 기업의 차별점과 사용자의 자기소개가 동일하지 않지만, 기타 요소를 고려한 결과 높은 점수를 받았습니다. 따라서, 이 기업은 사용자에게 적합한 회사입니다.ただ, 사용자와 기업의 소개글이 다르므로, 면접을 통해มากกว 자세히 알아보는 것이 좋습니다.\"}','2025-03-25 07:00:53','2025-03-25 07:00:53'),(14,'62','4','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/4-1738917382419-b19a9c1e-4e3d-4f46-86ee-cec6c20a354a-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T090603Z&X-Amz-Expires=3600&X-Amz-Signature=a9c7f344d683270b52c119c921f7e2a0fa39436ddc6c2b5c3ed9f9606621dbe9&X-Amz-SignedHeaders=host\", \"isApplied\": false, \"companyData\": {\"corpId\": 4, \"applied\": false, \"corpJobs\": [\"바리스타\", \"주방장/조리사\", \"고객상담/인바운드\"], \"corpName\": \"6546\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/4-1738917382419-b19a9c1e-4e3d-4f46-86ee-cec6c20a354a-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250325%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250325T090747Z&X-Amz-Expires=3600&X-Amz-Signature=e954084886aa1df4116a0044ec745ff633b1817403460417c017e61dab736d8c&X-Amz-SignedHeaders=host\", \"corpIntro\": \"호ㅓ호ㅓㅎ\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"6546\", \"matchScore\": {\"total\": 6, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 1, \"career\": 1, \"jobExp\": 0, \"period\": 1, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"호ㅓ호ㅓㅗㅎ\"}, \"summaryText\": \"총점 6점의 매칭 결과를 바탕으로 기업과 사용자 간의 적합도를 평가하였습니다. 사용자의 자기소개와 기업 소개, 차별점을 고려하였을 때, 사용자의 취향과 관심사와 기업의 비전 및 문화가 부분적으로 일치하는 것으로 판단됩니다. 특히, MBTI 점수 3점은 사용자가 기업文化에 잘適應할 수 있을 것으로 예상됩니다. 그러나 다른 분야의 점수가 낮아 전체적인 적합도는 중간 수준으로 평가됩니다.\"}','2025-03-25 09:07:49','2025-03-25 09:07:49'),(15,'21','3','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 3, \"applied\": false, \"corpJobs\": [\"호텔/리조트/숙박\"], \"corpName\": \"22\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"22\", \"userIntro\": \"\", \"corpAdrees\": \"22\", \"matchScore\": {\"total\": 5, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 5, \"appeal\": 0, \"career\": 0, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"22\"}, \"summaryText\": \"기업과 사용자 간의 매칭 요약은 다음과 같습니다. \\n\\n企業의 총 점수는 5점이며, 이는 MBTI 점수에서 비롯되었습니다. 기업介绍と企業 차별점은 공통적으로 \\\"22\\\"로 표시되어 특이한 점이 없습니다. 사용자의 자기소개는 제공되지 않아详한 매칭 분석이 어렵습니다.企業과 사용자 간의 적합도는 5점 만점에 5점으로評価되며, 이는 MBTI에 대한 일치가 있음을 나타냅니다. Однако, 다른 평가 항목이 0점인 점을 고려하면 아직 많은 정보가 부족하다는 것을 의미합니다.\"}','2025-03-25 09:49:44','2025-03-25 09:49:44'),(16,'62','12','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 12, \"applied\": false, \"category\": \"오픈마켓 관리\", \"corpJobs\": [\"고객상담/인바운드\"], \"corpName\": \"13421\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"gdfgdf\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"43242\", \"matchScore\": {\"total\": 4, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 1, \"career\": 1, \"jobExp\": 1, \"period\": 1, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"gdfg\"}, \"summaryText\": \"이 기업과 사용자 간의 매칭 요약은 다음과 같습니다. 사용자의 자기 소개와 기업의 차별점이 서로 관련성이 없어 매칭 점수가 낮은 편입니다. 그러나 사용자의 경력과 经験 및 일하는 방식에 대한 호기가 기업에서 요구하는 사항과 일치하여 경력 및 경험 부분에서 높은 점수를 받았습니다. 기업의 총 매칭 점수는 4점으로, 사용자와의 적합도는 중간 정도입니다. 사용자는 기업의 구체적인 소개나 채용 정보 등에 대한 고려가 필요합니다.\"}','2025-03-26 07:57:24','2025-03-26 07:57:24'),(17,'62','8','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/8-1740644500513-bc903649-1d52-47e1-bd51-70426ba47006-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250328%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250328T022241Z&X-Amz-Expires=3600&X-Amz-Signature=b48dbbc46249a01ab3230972c58e472cc5e3b55de2fec4ae724bb486676a3c7d&X-Amz-SignedHeaders=host\", \"isApplied\": false, \"companyData\": {\"corpId\": 8, \"applied\": false, \"category\": \"놀이공원/테마파크\", \"corpJobs\": [\"주방장/조리사\", \"인테리어/리모델링\"], \"corpName\": \"890000\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/8-1740644500513-bc903649-1d52-47e1-bd51-70426ba47006-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250328%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250328T022250Z&X-Amz-Expires=3600&X-Amz-Signature=f986b9704748cc1301a5e15349cd08e2b076353b0306cb1c0a3b689d969d0cae&X-Amz-SignedHeaders=host\", \"corpIntro\": \"gfgdgdbvcbcbcvb\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"7657\", \"matchScore\": {\"total\": 7, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 2, \"career\": 1, \"jobExp\": 1, \"period\": 3, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"fewfewfewf\"}, \"summaryText\": \"해당 Unternehmen의 총점은 7점이며, 특히 appeal과 period 항목에서 높은 점수를 획득했습니다. 기업 소개와 차별점은 각각 gfgdgdbvcbcbcvb와 fewfewfewf로 나타났습니다. 사용자의 자기소개는 ㅜㅜ퓨ㅜㅠ풒로 나타났습니다. Unternehmen과 사용자의 매칭 점수는 총 7점 중 7점 만점에 7점을 획득하여 Unternehmen과 사용자의 적합도는 높습니다.\"}','2025-03-28 02:22:52','2025-03-28 02:22:52'),(18,'62','16','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 16, \"applied\": false, \"category\": \"프로모션 기획\", \"corpJobs\": [\"고객상담/인바운드\"], \"corpName\": \"qaz\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"bcbvcb\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"서울 종로구 종로 1\", \"matchScore\": {\"total\": 9, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 0, \"career\": 1, \"jobExp\": 2, \"period\": 3, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ewfewfew\"}, \"summaryText\": \"회사의 세부 점수와 총점을 고려하여 기업과 사용자 간의 매칭 요약을 진행했습니다. 총점 9점 중 가장 높은 점수를 받은 항목은 MBTI(3점)와 경력(1점), 경력 경험(2점), 기간(3점)입니다. 이는 사용자가 해당entreprise의企業 소개와 차별점에 대한 이해가 부족하지만,企業의 기업 문화와 일하는 방식에 대해 잘 알고 있다고 판단할 수 있습니다.enterprise의 문화에 대한 이해가 필요합니다. 따라서, 기업과 사용자 간의 적합도는 60%정도 될 것으로 판단됩니다.\"}','2025-04-02 08:52:25','2025-04-02 08:52:25'),(19,'5','3','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 3, \"applied\": false, \"category\": null, \"corpJobs\": [\"호텔/리조트/숙박\"], \"corpName\": \"22\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"22\", \"userIntro\": \"\", \"corpAdrees\": \"22\", \"matchScore\": {\"total\": 5, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 5, \"appeal\": 0, \"career\": 0, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"22\"}, \"summaryText\": \"이 사용자와 기업의 매칭 점수는 총 5점 중 5점입니다. 이는 MBTI 유형의 완벽한 일치로 인해 발생했습니다. 그러나 다른 요소인 위치, 경력, 직무, 근무 형태, 매력, 직무 경험, 입사일, 급여, 기간 등은 점수를 획득하지 못했습니다. enterprise 소개와 차별점은 22로 나타났습니다. 사용자의 자기소개는 제공되지 않았습니다. 이러한 정보를 바탕으로 사용자와 기업의 매칭 적합도는 MBTI 유형에만 따라 높은 편이지만, 다른 요소에서 낮은 점수를 얻은 것으로 보아 보다 多様한 정보가 필요해 보입니다.\"}','2025-04-03 13:02:11','2025-04-03 13:02:11'),(20,'5','6','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/6-1737450590074-0a67c443-9465-4820-b339-2380ca0abb9b-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250403%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250403T130201Z&X-Amz-Expires=3600&X-Amz-Signature=a5fb8c7c52236cd13f04f11ef47a1866e0c4d66a442341b7134303b5a0eb48e1&X-Amz-SignedHeaders=host\", \"isApplied\": false, \"companyData\": {\"corpId\": 6, \"applied\": false, \"category\": null, \"corpJobs\": [\"캐셔/카운터\", \"프로그래머\", \"방송스텝/촬영보조\"], \"corpName\": \"gfdfg\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/6-1737450590074-0a67c443-9465-4820-b339-2380ca0abb9b-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250403%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250403T130220Z&X-Amz-Expires=3600&X-Amz-Signature=72e7a5292e6a874355986480a35a1ac532ef5229a3c1c072ee3ef1c735563878&X-Amz-SignedHeaders=host\", \"corpIntro\": \"fdsfdsv\", \"userIntro\": \"\", \"corpAdrees\": \"서울 성동구 난계로 67\", \"matchScore\": {\"total\": 5, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 5, \"appeal\": 0, \"career\": 0, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"vdsvdsvds\"}, \"summaryText\": \"총점 5점 중 5점을 کسب한 점수는 MBTI에 관한 것으로, 이는 사용자의 성격 유형과 기업의 문화에 대한 매칭 度를 반영합니다. 기업은 유ника한 차별점을 가지고 있으며, 기업 소개에서 fdsfdsv라는 키워드를 통해 기업의 비전과 미션을 이해할 수 있습니다. 사용자와 기업의 매칭 적합도는 5점을 기준으로 약 100%로 평가되며, 이는 두 당사자 간의 완전한 일치度를 의미합니다. 다만, 다른 요소들에서는 0점이므로 더 다양한 조건에서의 평가가 필요합니다.\"}','2025-04-03 13:02:21','2025-04-03 13:02:21'),(21,'62','3','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 3, \"applied\": false, \"category\": null, \"corpJobs\": [\"호텔/리조트/숙박\"], \"corpName\": \"22\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"22\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"22\", \"matchScore\": {\"total\": 6, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 5, \"appeal\": 0, \"career\": 1, \"jobExp\": 0, \"period\": 0, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"22\"}, \"summaryText\": \"이 사용자는 해당 기업과 총 6점의 매칭 점수를 가지고 있습니다. 주로 MBTI(5점)와 경력(1점) 항목에서高점을 획득했습니다. 그러나 다른 항목에서는 낮은 점수를 기록했습니다..enterprise 소개와 차별점 항목에서는 22라는 의미 모를 숫자만 있어서 자세한 정보를 파악하기 어렵습니다. 사용자의 자기소개는 한문자만 있어서 정확한 정보를 제공하지 못하고 있습니다. 사용자의 경력과 MBTI가 일치하는 만큼, 해당 기업의 특징과 사용자의 경력을 잘 조합한다면 좋은 성과를 낼 수 있을 가능성이 있습니다.하지만, 더详細한 정보가 필요합니다. 기업과 사용자 간의 적합도는 60%로 평가됩니다.\"}','2025-04-04 07:05:40','2025-04-04 07:05:40'),(22,'62','13','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 13, \"applied\": false, \"category\": \"웹/모바일 디자인\", \"corpJobs\": [\"서버/시스템 관리\"], \"corpName\": \"4213\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"ㄹㅇㄴㄹㄴㅍㅊㅌㅍ\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"서울 강남구 테헤란로 440\", \"matchScore\": {\"total\": 4, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 0, \"career\": 1, \"jobExp\": 2, \"period\": 1, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅍㅊㅌㅍㅊㅌㅍ\"}, \"summaryText\": \"기업과 사용자의 매칭 요약입니다. \\n企業소개와 차별점은 제공되었으나, 사용자의 자기소개는 불 rõ합니다. \\n총점 4점 중 경력과 기간이 높은 점수를 보였습니다. \\n이러한 정보를 바탕으로 기업과 사용자의 적합도는 중간입니다. \\n기업의 경력 및 기간 треб함에 사용자가 만족할 수 있습니다. \\n그러나 사용자의 자세한 정보가 필요합니다. \\n企业과 사용자의 적합도는 60%로 평가합니다.\"}','2025-04-04 07:05:48','2025-04-04 07:05:48'),(23,'54','31','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 31, \"applied\": false, \"category\": \"서버/시스템 관리\", \"corpJobs\": [\"방문영업\"], \"corpName\": \"aw12\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"vcbc\", \"userIntro\": \"안녕하세요 저는 어렸을 적부터 강인함을 몸에 두루두루 두루치기요\", \"corpAdrees\": \"서울 종로구 팔판길 1-8\", \"matchScore\": {\"total\": 13, \"detail\": {\"job\": 5, \"pay\": 0, \"mbti\": 0, \"appeal\": 1, \"career\": 1, \"jobExp\": 1, \"period\": 0, \"location\": 0, \"workType\": 5, \"startDate\": 0}}, \"corpDifferent\": \"dfsfdsf\"}, \"summaryText\": \"이 사용자와 vcbc 기업의 매칭 평가 결과는 다음과 같습니다. 사용자의 자기소개와 기업 정보를 바탕으로 평가한 결과, 총점 13점 중 13점을 획득하였습니다. 그러나 이는 기업과 사용자 정보의 일부만을 고려하여 계산한 것으로, 실제 매칭 적합도는 더 많은 요소를 고려해야 합니다. 사용자의 강한 의지와 강인함은 기업의 차별점인 dsfdsf와 잘 부합할 수 있습니다. 하지만, 세부 점수 결과를 자세히 살펴보면, 위치, mbti, 급여 등 여러 관점에서 부족한 점이 있음을 알 수 있습니다. 따라서 더 많은 정보가 필요하여 사용자와 기업의 전체적인 매칭 적합도를 정확히 평가하기는 어렵습니다.\"}','2025-04-04 12:22:58','2025-04-04 12:22:58'),(24,'62','29','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/29-1743053448506-c9d30c07-9f9c-4d8f-9580-206dd3cc3edb-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250407%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250407T014054Z&X-Amz-Expires=3600&X-Amz-Signature=128ce74bb2bd5822866f3a45e7f81276ed135d5985484422bb4d4577032324c6&X-Amz-SignedHeaders=host\", \"isApplied\": true, \"companyData\": {\"corpId\": 29, \"applied\": true, \"category\": \"웹/모바일 디자인\", \"corpJobs\": [\"서버/시스템 관리\"], \"corpName\": \"4213\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/29-1743053448506-c9d30c07-9f9c-4d8f-9580-206dd3cc3edb-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250407%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250407T014105Z&X-Amz-Expires=3600&X-Amz-Signature=de57fb6266741359fe9ce1b2b4f0dec4d1d714aa54fd3d06bb152157d306b784&X-Amz-SignedHeaders=host\", \"corpIntro\": \"ㄹㅇㄴㄹㄴㅍㅊㅌㅍ\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"서울 강남구 테헤란로 440\", \"matchScore\": {\"total\": 4, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 0, \"career\": 1, \"jobExp\": 2, \"period\": 1, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅍㅊㅌㅍㅊㅌㅍ\"}, \"summaryText\": \"이 사용자는 총점 4점의 매칭 점수를 가졌습니다. 경력과 근무년수에 높은 점수를 받았지만 다른 요소에서는 낮은 점수를 받았습니다. 기업은 차별점이 있지만 사용자와의 매칭 점수가 낮은 요소가 많아 전체적인 적합도는 낮게 평가됩니다. 사용자의 자기소개와 기업 소개, 차별점을 고려하면 이 사용자는 이 기업에 대한 관심이 있지만, 內容的に 많은 부합점이 없는 것으로 보입니다. 따라서 이 사용자와 기업의 매칭 적합도는 중간以下로 평가됩니다.\"}','2025-04-07 01:41:07','2025-04-07 01:41:07'),(25,'62','34','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 34, \"applied\": false, \"category\": \"프로모션 기획\", \"corpJobs\": [\"고객상담/인바운드\"], \"corpName\": \"qaz\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"bcbvcb\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"서울 종로구 종로 1\", \"matchScore\": {\"total\": 9, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 0, \"career\": 1, \"jobExp\": 2, \"period\": 3, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ewfewfew\"}, \"summaryText\": \"사용자와 기업의 매칭 요약은 다음과 같습니다. 사용자는 자신의 경력을 개발할 수 있는 기회를 찾고 있으며, 기업은 차별화된 점을 가지고 있습니다. 사용자의 자기소개와 기업 소개, 차별점을 바탕으로 사용자와 기업의 적합도를 평가하면, 총점 9점 중 MBTI, 경력, 기간 등에서 높은 점수를 획득하였습니다. 그러나 사용자와 기업의 소개, 자기소개 등에서 더 많은 정보가 필요합니다. 이를 고려하면, 사용자와 기업의 적합도는 중간 수준으로 판단됩니다. 더 자세한 정보를 바탕으로 더 정확한 평가가 필요할 것으로 보입니다.\"}','2025-04-07 01:46:42','2025-04-07 01:46:42'),(26,'62','30','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 30, \"applied\": false, \"category\": \"서빙\", \"corpJobs\": [\"매장 관리\"], \"corpName\": \"123\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"dgfd\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"서울 종로구 팔판길 1-6\", \"matchScore\": {\"total\": 4, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 1, \"career\": 1, \"jobExp\": 1, \"period\": 1, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"gfdbfdb\"}, \"summaryText\": \"총점 4점에 基於하여 公司와 사용자 간의 매칭 요약은 다음과 같습니다. 사용자의 경력과 Appeal, JOB Exp, 기간에 대하여 높은 점수를 획득하였습니다. 하지만, 사용자의 소개와 公司 소개는 연결점을 찾기 어렵습니다. 公司의 차별점도 사용자의 목표와 일치하지 않습니다.因此, 公司와 사용자 간의 적합도는 중간 수준으로 평가됩니다.公司와 사용자 간의 더 심도있는 조사가 필요합니다.\"}','2025-04-07 09:48:15','2025-04-07 09:48:15'),(27,'65','29','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/29-1743053448506-c9d30c07-9f9c-4d8f-9580-206dd3cc3edb-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250408%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250408T070624Z&X-Amz-Expires=3600&X-Amz-Signature=cd41202548bf8e341baec94473e6732e61156f8caac37cf6f54b4d6b9f73c618&X-Amz-SignedHeaders=host\", \"isApplied\": true, \"companyData\": {\"corpId\": 29, \"applied\": true, \"category\": \"웹/모바일 디자인\", \"corpJobs\": [\"서버/시스템 관리\"], \"corpName\": \"4213\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/29-1743053448506-c9d30c07-9f9c-4d8f-9580-206dd3cc3edb-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250408%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250408T070626Z&X-Amz-Expires=3600&X-Amz-Signature=8e2b7f314e1384a6ffec35e4173bc534d83fa6a5eabe1c160a1789a8a9685264&X-Amz-SignedHeaders=host\", \"corpIntro\": \"ㄹㅇㄴㄹㄴㅍㅊㅌㅍ\", \"userIntro\": \"ㅠㅇㄹㅎ류ㅠㅇ\", \"corpAdrees\": \"서울 강남구 테헤란로 440\", \"matchScore\": {\"total\": 6, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 2, \"career\": 1, \"jobExp\": 2, \"period\": 1, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅍㅊㅌㅍㅊㅌㅍ\"}, \"summaryText\": \"총점 6점에서 appeal과 jobExp 점수가 가장 높은 것으로 보아, 사용자는 해당 직무에 대한 매력을 느끼고 있으며 관련 경험도 풍부한 것으로 나타납니다. 기업의 차별점 또한 업무와 관련이 있어 매칭 점수가 높은 편입니다. 하지만 location, mbti, job, workType 등에서 낮은 점수를 받은 것으로 보아 사용자의 생활 환경이나 직무 유형과는 다소 불일치하는 측면이 있습니다. 이를 고려하면 기업과 사용자 간의 매칭 적합도는 약 60% 정도로 đánh giá되며, 일부 조정 및 고려가 필요한 것으로 보입니다.\"}','2025-04-08 07:06:28','2025-04-08 07:06:28'),(28,'65','24','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 24, \"applied\": false, \"category\": \"매장 관리\", \"corpJobs\": [\"공사/건설현장\"], \"corpName\": \"567\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"ㅎㅎㅇㄹㅎㅇㄹ\", \"userIntro\": \"ㅠㅇㄹㅎ류ㅠㅇ\", \"corpAdrees\": \"4324\", \"matchScore\": {\"total\": 11, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 1, \"career\": 1, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅠㅍ츞츛ㅍ\"}, \"summaryText\": \"기업과 사용자 간의 매칭 요약은 다음과 같습니다. 사용자의 총 점수는 11점이며, 기간과 MBTI, 경력, 직무 흥미, 근무 경험에서 높은 점수를 받았습니다. 기업 소개와 차별점은 독특한 이미지를 나타내며, 사용자의 자기소개와 일치하는 부분이 있습니다. 그러나 사용자의 위치, 직무, 근무형태, 입사일, 급여, 기대 사항과 기업의 정보가 부족하여 정확한 매칭은 어렵습니다. 사용자와 기업은 60% 정도의 매칭률을 보이며, 사용자의 경력과 경험, 직무 흥미가 기업의 요구와 일치하는 부분이 있어 적합도가 있는 것으로 나타납니다.\"}','2025-04-08 07:10:22','2025-04-08 07:10:22'),(29,'62','24','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 24, \"applied\": false, \"category\": \"매장 관리\", \"corpJobs\": [\"공사/건설현장\"], \"corpName\": \"567\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"ㅎㅎㅇㄹㅎㅇㄹ\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"4324\", \"matchScore\": {\"total\": 10, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 3, \"appeal\": 0, \"career\": 1, \"jobExp\": 1, \"period\": 5, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"ㅠㅍ츞츛ㅍ\"}, \"summaryText\": \"회사는 총 10점 중 10점을 획득하였습니다. 기업은 특有的 차별점이 있으며, 사용자는 열정이 넘치는 것으로 보입니다. 두者の 매칭 요약은 다음과 같습니다. \\n\\n- MBTI, 경력, 취업 경험 등에서 일부 일치가 보입니다. \\n- 하지만 위치, 직무, 근무형태, 재료, 시작일, 급여 등의 정보에서 다소 차이가 나며, 이를 보완하여 더 나은 매칭을 이루어 낼 수 있습니다. \\n기업과 사용자의 적합도는 약 40% 정도로 보이며, 두者の 정보를 바탕으로 추가 지원자료가 필요해 보입니다.\"}','2025-04-08 07:51:55','2025-04-08 07:51:55'),(30,'62','25','{\"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"isApplied\": false, \"companyData\": {\"corpId\": 25, \"applied\": false, \"category\": \"놀이공원/테마파크\", \"corpJobs\": [\"주방장/조리사\", \"인테리어/리모델링\"], \"corpName\": \"890000\", \"corpImage\": \"https://your-bucket.s3.ap-northeast-2.amazonaws.com/default_corp_image.jpg\", \"corpIntro\": \"gfgdgdbvcbcbcvb\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"7657\", \"matchScore\": {\"total\": 7, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 2, \"career\": 1, \"jobExp\": 1, \"period\": 3, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"fewfewfewf\"}, \"summaryText\": \"企業 및 사용자 프로필을 분석한 결과, 총점은 7점입니다. 사용자의 경력과 기업의 기간이 매칭 포인트입니다. 그러나 위치, 업무 유형, 급여 등 다른 요소에서는 부합되지 않는 것으로 나타났습니다. 사용자의 자기소개와 기업의 차별점에서도 공통점을 찾기 어렵습니다. 따라서, 기업과 사용자 간의 매칭 적합도는 60% 정도로 평가됩니다. 더 많은 정보가 필요하여, 추가적인 면접이나 통화를 통해 자세히 평가가 필요할 것입니다.\"}','2025-04-08 08:24:01','2025-04-08 08:24:01'),(31,'62','28','{\"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/28-1742966365169-2edd7284-1e44-4662-9485-3aa4ae817659-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250408%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250408T090715Z&X-Amz-Expires=3600&X-Amz-Signature=a2f31e20402b55a74258f84d4d283a20896ae8930fbaa2c685190976d642b80a&X-Amz-SignedHeaders=host\", \"isApplied\": false, \"companyData\": {\"corpId\": 28, \"applied\": false, \"category\": \"오픈마켓 관리\", \"corpJobs\": [\"고객상담/인바운드\"], \"corpName\": \"13421\", \"corpImage\": \"https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/28-1742966365169-2edd7284-1e44-4662-9485-3aa4ae817659-compressed.jpeg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIA4GNBQD42DXJY3UH2%2F20250408%2Fap-northeast-2%2Fs3%2Faws4_request&X-Amz-Date=20250408T090734Z&X-Amz-Expires=3600&X-Amz-Signature=6b45bc8dcf7b72ce0b74e8c95046e0efbba3bd970d3ae0656a5a6dcea38bc0a3&X-Amz-SignedHeaders=host\", \"corpIntro\": \"gdfgdf\", \"userIntro\": \"ㅜㅜ퓨ㅜㅠ풒\", \"corpAdrees\": \"43242\", \"matchScore\": {\"total\": 4, \"detail\": {\"job\": 0, \"pay\": 0, \"mbti\": 0, \"appeal\": 1, \"career\": 1, \"jobExp\": 1, \"period\": 1, \"location\": 0, \"workType\": 0, \"startDate\": 0}}, \"corpDifferent\": \"gdfg\"}, \"summaryText\": \"해당 기업과 사용자 간의 매칭 요약은 다음과 같습니다. 총점 4점 중 사용자와 기업의 정보가 일치하는 항목은 경력, 기업紹介, 근무 기간 등 3개입니다. 이에 비해 사용자의 자기소개와 기업의 소개는 일치하는 점이 없어 보입니다. 따라서, 사용자와 기업의 적합도는 약 50% 정도로 평가됩니다. 기업의 소개와 사용자의 자기소개가 더 명확해진다면, 더 높은 적합도를 기대할 수 있습니다.\"}','2025-04-08 09:07:36','2025-04-08 09:07:36');
/*!40000 ALTER TABLE `match_user_card_cache` ENABLE KEYS */;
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
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notification_type`
--

LOCK TABLES `notification_type` WRITE;
/*!40000 ALTER TABLE `notification_type` DISABLE KEYS */;
INSERT INTO `notification_type` VALUES (1,'like','user','[{corp}] 님이 회원님에게 호감을 보냈습니다! 💕','2025-05-20 01:45:11',1),(2,'apply','corp','[{user}]님이 업체에 지원하였습니다! 🙌','2025-05-20 01:45:11',1),(3,'event','all','(광고) 6월 한달동안 취업과 인재추천을 도와드려요!\n 자세한 내용은 터치하여 확인해주세요! 💬','2025-05-20 01:45:11',1),(4,'chat_start','corp','[{user}]님과의 채팅방 개설 완료!\r\n터치하여 궁금한걸 물어보세요! 🎉','2025-05-20 01:45:11',1),(5,'chat_start','user','[{corp}]님과 대화할 기회!\r\n터치하여 궁금한걸 물어보세요! 🎉','2025-05-20 08:06:50',1),(6,'job_apply','user','[{user}]님이 [{postTitle}] 게시물에 지원했습니다! 🙌','2025-10-20 14:23:11',1),(7,'job_apply','corp','[{user}]님이 [{postTitle}] 게시물에 지원했습니다! 🙌','2025-10-20 14:23:11',1),(8,'job_accept','user','[{postTitle}] 작업을 [{senderName}]님과 함께 하게되었어요! 😎','2025-10-21 13:21:28',1),(9,'job_accept','corp','[{postTitle}] 작업을 [{senderName}]님과 함께 하게되었어요! 😎','2025-10-21 13:21:28',1),(12,'corp_favorite','user','{corp}님이 회원님을 찜했습니다!','2025-10-28 02:36:11',1);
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
) ENGINE=InnoDB AUTO_INCREMENT=139 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notifications`
--

LOCK TABLES `notifications` WRITE;
/*!40000 ALTER TABLE `notifications` DISABLE KEYS */;
INSERT INTO `notifications` VALUES (52,'corp','29','user','73','apply','[이주빈]님이 업체에 지원하였습니다! 🙌',1,'/corp_profile?id=29',NULL,NULL,NULL,NULL,0,'2025-05-28 14:30:07'),(53,'corp','29','user','65','apply','[진병천]님이 업체에 지원하였습니다! 🙌',1,'/corp_profile?id=29',NULL,NULL,NULL,NULL,0,'2025-05-28 14:30:57'),(54,'user','65','corp','29','chat_start','[권상주의 백두산맥 김치찜]님과 대화할 기회!\r\n터치하여 궁금한걸 물어보세요! 🎉',0,'/chat_detail?corp_id=29&user_id=65',NULL,NULL,NULL,NULL,0,'2025-05-28 14:30:57'),(55,'corp','29','user','65','chat_start','[진병천]님과의 채팅방 개설 완료!\r\n터치하여 궁금한걸 물어보세요! 🎉',1,'/chat_detail?corp_id=29&user_id=65',NULL,NULL,NULL,NULL,0,'2025-05-28 14:30:57'),(56,'corp','29','user','62','apply','[신유민]님이 업체에 지원하였습니다! 🙌',1,'/corp_profile?id=29',NULL,NULL,NULL,NULL,0,'2025-05-28 14:31:18'),(57,'user','62','corp','29','chat_start','[권상주의 백두산맥 김치찜]님과 대화할 기회!\r\n터치하여 궁금한걸 물어보세요! 🎉',1,'/chat_detail?corp_id=29&user_id=62',NULL,NULL,NULL,NULL,0,'2025-05-28 14:31:18'),(58,'corp','29','user','62','chat_start','[신유민]님과의 채팅방 개설 완료!\r\n터치하여 궁금한걸 물어보세요! 🎉',1,'/chat_detail?corp_id=29&user_id=62',NULL,NULL,NULL,NULL,0,'2025-05-28 14:31:18'),(59,'corp','38','user','59','apply','[as]님이 업체에 지원하였습니다! 🙌',0,'/corp_profile?id=38',NULL,NULL,NULL,NULL,0,'2025-06-11 16:49:48'),(60,'corp','24','user','66','apply','[gfdg]님이 업체에 지원하였습니다! 🙌',0,'/corp_profile?id=24',NULL,NULL,NULL,NULL,0,'2025-06-19 16:29:57'),(61,'corp','41','user','78','apply','[dasw]님이 업체에 지원하였습니다! 🙌',0,'/corp_profile?id=41',NULL,NULL,NULL,NULL,0,'2025-06-27 15:54:31'),(62,'corp','4','user','78','apply','[dasw]님이 업체에 지원하였습니다! 🙌',0,'/corp_profile?id=4',NULL,NULL,NULL,NULL,0,'2025-06-27 15:54:43'),(63,'corp','43','user','78','apply','[dasw]님이 업체에 지원하였습니다! 🙌',1,'/corp_profile?id=43',NULL,NULL,NULL,NULL,0,'2025-06-27 15:58:43'),(64,'user','78','corp','43','chat_start','[333f]님과 대화할 기회!\r\n터치하여 궁금한걸 물어보세요! 🎉',0,'/chat_detail?corp_id=43&user_id=78',NULL,NULL,NULL,NULL,0,'2025-06-27 16:01:08'),(65,'corp','43','user','78','chat_start','[dasw]님과의 채팅방 개설 완료!\r\n터치하여 궁금한걸 물어보세요! 🎉',1,'/chat_detail?corp_id=43&user_id=78',NULL,NULL,NULL,NULL,0,'2025-06-27 16:01:08'),(66,'corp','43','user','66','apply','[gfdg]님이 업체에 지원하였습니다! 🙌',1,'/corp_profile?id=43',NULL,NULL,NULL,NULL,0,'2025-07-31 14:35:47'),(67,'user','66','corp','43','chat_start','[333f]님과 대화할 기회!\r\n터치하여 궁금한걸 물어보세요! 🎉',1,'/chat_detail?corp_id=43&user_id=66',NULL,NULL,NULL,NULL,0,'2025-07-31 14:35:47'),(69,'corp','7','user','66','apply','[gfdg]님이 업체에 지원하였습니다! 🙌',0,'/corp_profile?id=7',NULL,NULL,NULL,NULL,0,'2025-08-08 11:55:36'),(70,'corp','35','user','97','apply','[이장호]님이 업체에 지원하였습니다! 🙌',0,'/corp_profile?id=35',NULL,NULL,NULL,NULL,0,'2025-09-08 21:20:57'),(71,'corp','43','user','66','chat_start','[gfdg]님과의 채팅방 개설 완료!\r\n터치하여 궁금한걸 물어보세요! 🎉',1,'/chat_detail?corp_id=43&user_id=66',NULL,NULL,NULL,NULL,0,'2025-09-11 14:49:13'),(72,'corp','43','user','66','chat_start','[gfdg]님과의 채팅방 개설 완료!\r\n터치하여 궁금한걸 물어보세요! 🎉',1,'/chat_detail?corp_id=43&user_id=66',NULL,NULL,NULL,NULL,0,'2025-09-11 14:49:13'),(73,'corp','43','user','59','apply','[as]님이 업체에 지원하였습니다! 🙌',1,'/corp_profile?id=43',NULL,NULL,NULL,NULL,0,'2025-09-11 14:57:50'),(74,'user','59','corp','43','chat_start','[333f]님과 대화할 기회!\r\n터치하여 궁금한걸 물어보세요! 🎉',1,'/chat_detail?corp_id=43&user_id=59',NULL,NULL,NULL,NULL,0,'2025-09-11 14:58:07'),(75,'corp','43','user','59','chat_start','[as]님과의 채팅방 개설 완료!\r\n터치하여 궁금한걸 물어보세요! 🎉',1,'/chat_detail?corp_id=43&user_id=59',NULL,NULL,NULL,NULL,0,'2025-09-11 14:58:07'),(76,'corp','43','user','77','apply','[이주주]님이 업체에 지원하였습니다! 🙌',1,'/corp_profile?id=43',NULL,NULL,NULL,NULL,0,'2025-09-11 15:44:32'),(77,'user','77','corp','43','chat_start','[333f]님과 대화할 기회!\r\n터치하여 궁금한걸 물어보세요! 🎉',1,'/chat_detail?corp_id=43&user_id=77',NULL,NULL,NULL,NULL,0,'2025-09-11 15:44:32'),(78,'corp','43','user','77','chat_start','[이주주]님과의 채팅방 개설 완료!\r\n터치하여 궁금한걸 물어보세요! 🎉',1,'/chat_detail?corp_id=43&user_id=77',NULL,NULL,NULL,NULL,0,'2025-09-11 15:44:32'),(79,'corp','41','user','62','apply','[신유민]님이 업체에 지원하였습니다! 🙌',0,'/corp_profile?id=41',NULL,NULL,NULL,NULL,0,'2025-10-09 07:46:49'),(80,'corp','39','user','62','apply','[신유민]님이 업체에 지원하였습니다! 🙌',0,'/corp_profile?id=39',NULL,NULL,NULL,NULL,0,'2025-10-09 12:32:56'),(81,'corp','37','user','62','apply','[신유민]님이 업체에 지원하였습니다! 🙌',0,'/corp_profile?id=37',NULL,NULL,NULL,NULL,0,'2025-10-09 12:33:11'),(82,'corp','31','user','62','apply','[신유민]님이 업체에 지원하였습니다! 🙌',0,'/corp_profile?id=31',NULL,NULL,NULL,NULL,0,'2025-10-10 01:18:33'),(83,'corp','1','user','1','apply','[fe]님이 업체에 지원하였습니다! 🙌',0,'/corp_profile?id=1',NULL,NULL,NULL,NULL,0,'2025-10-12 22:59:34'),(97,'corp','29','user','62','job_apply','[신*민]님이 [물류센터 상하차 알바] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=6',6,NULL,NULL,NULL,0,'2025-10-22 22:22:31'),(98,'corp','29','user','62','job_apply','[신*민]님이 [물류센터 상하차 알바] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=6',NULL,NULL,NULL,NULL,0,'2025-10-22 13:22:31'),(99,'user','62','corp','29','job_apply','[권상주의 백두산맥 김치찜]님이 [12ㅊ12ㅊ1] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=43',43,NULL,NULL,NULL,0,'2025-10-22 22:23:38'),(100,'user','62','user','29','job_apply','[권상주의 백두산맥 김치찜]님이 [12ㅊ12ㅊ1] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=43',NULL,NULL,NULL,NULL,0,'2025-10-22 13:23:38'),(101,'user','62','corp','29','job_apply','[권상주의 백두산맥 김치찜]님이 [마지막입니다.] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=44',44,NULL,NULL,NULL,0,'2025-10-22 22:29:25'),(102,'user','62','user','29','job_apply','[권상주의 백두산맥 김치찜]님이 [마지막입니다.] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=44',NULL,NULL,NULL,NULL,0,'2025-10-22 13:29:25'),(103,'corp','29','user','62','job_apply','[신*민]님이 [심부름갑니다.] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=45',45,NULL,NULL,NULL,0,'2025-10-22 22:31:17'),(104,'corp','29','user','62','job_apply','[신*민]님이 [심부름갑니다.] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=45',NULL,NULL,NULL,NULL,0,'2025-10-22 13:31:17'),(105,'corp','29','user','62','job_apply','[신*민]님이 [캄보디아 출국] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=46',46,NULL,NULL,NULL,0,'2025-10-22 13:35:44'),(106,'corp','29','user','62','job_apply','[신*민]님이 [캄보디아 출국] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=46',NULL,NULL,NULL,NULL,0,'2025-10-22 13:35:43'),(107,'corp','29','user','62','job_apply','[신*민]님이 [마지막으로 체크] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=47',47,NULL,NULL,NULL,0,'2025-10-22 13:39:28'),(108,'user','62','corp','29','job_accept','[마지막으로 체크] 작업을 [권상주의 백두산맥 김치찜]님과 함께 하게되었어요! 😎',1,'/chat_detail?corp_id=29&user_id=62',NULL,20,62,29,0,'2025-10-22 14:00:33'),(109,'corp','29','user','62','job_accept','[마지막으로 체크] 작업을 [권상주의 백두산맥 김치찜]님과 함께 하게되었어요! 😎',1,'/chat_detail?corp_id=29&user_id=62',NULL,20,62,29,0,'2025-10-22 14:00:33'),(110,'corp','29','user','62','job_apply','[신*민]님이 [ㄴㅇㅁㄴㅇㅁㄴ] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=48',48,NULL,NULL,NULL,0,'2025-10-26 00:17:59'),(111,'corp','29','user','62','job_apply','[신*민]님이 [ㄴㅁㅇㅁㄴㅇㅁㄴㅇ] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=49',49,NULL,NULL,NULL,0,'2025-10-26 01:49:22'),(112,'corp','29','user','62','job_apply','[신*민]님이 [ghjjnvvffggh] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=50',50,NULL,NULL,NULL,0,'2025-10-28 13:39:04'),(113,'user','59','corp','43','corp_favorite','333f님이 회원님을 찜했습니다!',1,'/user_profile?id=59',NULL,NULL,NULL,NULL,0,'2025-10-30 10:23:17'),(114,'user','133','corp','29','chat_start','[테스트 기업]님과 대화할 기회!\r\n터치하여 궁금한걸 물어보세요! 🎉',0,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:37:23'),(115,'user','133','corp','29','corp_favorite','테스트 기업님이 회원님을 찜했습니다!',0,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:37:24'),(116,'user','133','corp','29','job_accept','[웹 개발자 구합니다] 작업을 [테스트 기업]님과 함께 하게되었어요! 😎',0,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:37:26'),(117,'user','133','corp','29','job_apply','[테스트 유저]님이 [백엔드 개발자 모집] 게시물에 지원했습니다! 🙌',0,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:37:27'),(118,'user','133','corp','29','like','[테스트 기업] 님이 회원님에게 호감을 보냈습니다! 💕',0,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:37:29'),(119,'user','133','system','admin','event','(광고) 6월 한달동안 취업과 인재추천을 도와드려요!\n 자세한 내용은 터치하여 확인해주세요! 💬',0,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:37:30'),(120,'corp','29','user','133','apply','[테스트 유저]님이 업체에 지원하였습니다! 🙌',1,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:37:32'),(121,'corp','29','user','133','chat_start','[테스트 유저]님과의 채팅방 개설 완료!\r\n터치하여 궁금한걸 물어보세요! 🎉',1,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:37:33'),(122,'corp','29','user','133','job_accept','[앱 개발 프로젝트] 작업을 [테스트 유저]님과 함께 하게되었어요! 😎',1,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:37:35'),(123,'corp','29','user','133','job_apply','[테스트 유저]님이 [UI/UX 디자이너 채용] 게시물에 지원했습니다! 🙌',1,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:37:36'),(124,'corp','43','user','136','apply','[이장호]님이 업체에 지원하였습니다! 🙌',1,'/corp_profile?id=43',NULL,NULL,NULL,NULL,0,'2025-10-31 09:41:58'),(125,'user','59','system','admin','event','(광고) 6월 한달동안 취업과 인재추천을 도와드려요!\n 자세한 내용은 터치하여 확인해주세요! 💬',1,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:44:55'),(126,'user','77','system','admin','event','(광고) 6월 한달동안 취업과 인재추천을 도와드려요!\n 자세한 내용은 터치하여 확인해주세요! 💬',0,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:44:55'),(127,'corp','29','system','admin','event','(광고) 6월 한달동안 취업과 인재추천을 도와드려요!\n 자세한 내용은 터치하여 확인해주세요! 💬',1,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:44:58'),(128,'corp','43','system','admin','event','(광고) 6월 한달동안 취업과 인재추천을 도와드려요!\n 자세한 내용은 터치하여 확인해주세요! 💬',1,NULL,NULL,NULL,NULL,NULL,0,'2025-10-31 00:44:58'),(129,'corp','29','user','62','job_apply','[신*민]님이 [asdqqqqq] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=51',51,NULL,NULL,NULL,0,'2025-10-31 11:02:19'),(130,'corp','29','user','62','job_apply','[신**]님이 [asdasdas] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=52',52,NULL,NULL,NULL,0,'2025-10-31 11:52:47'),(131,'user','62','corp','29','job_apply','[권상주의 백두산맥 김치찜]님이 [ㅁㄴㅇㅁㄴㅇㅁ] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=55',55,NULL,NULL,NULL,0,'2025-11-02 16:55:32'),(132,'corp','1','user','62','apply','[신유민]님이 업체에 지원하였습니다! 🙌',0,'/corp_profile?id=1',NULL,NULL,NULL,NULL,0,'2025-11-02 17:13:19'),(133,'user','62','corp','29','corp_favorite','권상주의 백두산맥 김치찜님이 회원님을 찜했습니다!',1,'/user_profile?id=62',NULL,NULL,NULL,NULL,0,'2025-11-02 17:36:10'),(134,'user','62','corp','29','job_apply','[권상주의 백두산맥 김치찜]님이 [하실래요??] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=54',54,NULL,NULL,NULL,0,'2025-11-02 22:08:59'),(135,'user','62','corp','29','job_apply','[권상주의 백두산맥 김치찜]님이 [아 나는 뭘로 해야할까] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=56',56,NULL,NULL,NULL,0,'2025-11-09 16:04:48'),(136,'user','62','user','61','job_apply','[박**]님이 [가나다라마바사] 게시물에 지원했습니다! 🙌',1,'/job_post_detail?postId=57',57,NULL,NULL,NULL,0,'2025-11-09 18:49:57'),(137,'user','61','user','62','job_accept','[가나다라마바사] 작업을 [신**]님과 함께 하게되었어요! 😎',0,'/chat_detail?corp_id=61&user_id=62',NULL,24,62,61,0,'2025-11-09 18:50:15'),(138,'user','62','user','61','job_accept','[가나다라마바사] 작업을 [신**]님과 함께 하게되었어요! 😎',1,'/chat_detail?corp_id=61&user_id=62',NULL,24,62,61,0,'2025-11-09 18:50:15');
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
) ENGINE=InnoDB AUTO_INCREMENT=24 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `post_ads`
--

LOCK TABLES `post_ads` WRITE;
/*!40000 ALTER TABLE `post_ads` DISABLE KEYS */;
INSERT INTO `post_ads` VALUES (1,'http://15.165.253.125:3000/static/ads/over_ads.png','채용 시즌 특별 프로모션','첫째 줄\n둘째 줄\n셋째 줄\n다섯','#FFFFFF',22,'#F0F0F0',14,1,'#000000',0.20,'2025-08-27 00:00:00','2025-12-10 23:59:59','2025-08-27 05:47:35','2025-09-16 09:00:04','overlay','all',99,NULL,NULL),(3,'/static/ads/study.png','스터디 이벤트','참여자 전원에게 특별 혜택 제공!','#FFFFFF',22,'#F0F0F0',14,1,'#000000',0.20,'2025-08-28 09:27:12','2025-12-27 09:28:12','2025-08-28 09:28:12','2025-09-16 09:00:04','big','all',99,'url','https://15.165.253.125:3000/'),(7,'/static/ads/panel_show.png','쇼호스트 채용 중!','라이브 커머스의 주인공이 되어보세요.','#FFFFFF',16,'#DDDDDD',12,1,'#000000',0.20,'2025-09-03 06:53:23','2025-12-03 06:53:23','2025-09-03 06:53:23','2025-11-04 14:25:28','panel','all',1,'url','https://trustjob.co.kr/jobs/showhost'),(8,'/static/ads/panel_hair.png','헤어 디자이너 모집','전국 인기 미용실 채용공고를 확인하세요.','#FFFFFF',16,'#DDDDDD',12,1,'#000000',0.20,'2025-09-03 06:53:23','2025-12-03 06:53:23','2025-09-03 06:53:23','2025-11-04 14:25:28','panel','all',2,'url','https://trustjob.co.kr/jobs/beauty'),(9,'/static/ads/panel_work.png','사무직 채용정보','경력직부터 신입까지 다양한 사무직 채용 중!','#FFFFFF',16,'#DDDDDD',12,1,'#000000',0.20,'2025-09-03 06:53:23','2025-12-03 06:53:23','2025-09-03 06:53:23','2025-11-04 14:25:28','panel','all',3,'url','https://trustjob.co.kr/jobs/office'),(14,'https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/big_ads/big_ads2/1762225151451_t4pmt.jpg','테스트1','테스트입니다.','#FFFFFF',18,'#FFFFFF',14,1,'#000000',0.20,'2025-11-04 02:59:00','2025-11-04 03:05:00','2025-11-04 02:59:11','2025-11-04 02:59:11','big','big_ads2',99,NULL,NULL),(22,'https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/big_ads/big_ads/1762236179890_yba2xs.jpg','광고 테스트12',NULL,'#FFFFFF',18,'#FFFFFF',14,1,'#000000',0.20,'2025-11-04 06:02:00','2025-11-04 06:07:00','2025-11-04 06:03:00','2025-11-04 06:03:00','big','big_ads',99,'url',NULL),(23,'https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/ads/panel/panel-ads-1762306798000.jpeg','테스트','xptmxmdlqslek.','#ffffff',18,'#cccccc',14,1,'#000000',0.50,'2025-11-05 01:39:00','2025-12-03 06:53:00','2025-11-05 01:39:58','2025-11-05 01:39:58','panel','all',4,NULL,NULL);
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
  `status` varchar(50) DEFAULT 'pending',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_questions_user_id` (`user_id`),
  KEY `idx_questions_corp_id` (`corp_id`)
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `questions`
--

LOCK TABLES `questions` WRITE;
/*!40000 ALTER TABLE `questions` DISABLE KEYS */;
INSERT INTO `questions` VALUES (1,'66',NULL,'cxvcxvcxvxcvx',NULL,'pending','2025-07-23 02:55:49'),(3,'66',NULL,'cbvcbvcbvc',NULL,'pending','2025-08-27 07:54:28'),(4,'66',NULL,'bvcbcvbvc',NULL,'pending','2025-08-27 08:45:24'),(5,'66',NULL,'bvcbvc',NULL,'pending','2025-08-27 08:46:26'),(6,'66',NULL,'vcxvcxvcx',NULL,'pending','2025-08-27 08:49:39'),(7,NULL,'43','ㅠㅍ츛퓿ㅍ',NULL,'pending','2025-08-27 08:58:00'),(8,NULL,'43','tes',NULL,'pending','2025-08-27 09:18:52'),(9,'136',NULL,'ㄹㅇㄴㅁㄹㅇㅁㄹㅇㅁㄴㅍㅇㅊㅇ륭ㄹ늉ㄹ늉ㄹ',NULL,'pending','2025-10-31 07:08:54'),(10,'136',NULL,'ㅍㅇㄴㅍㅇㄴㅍ','ㅍㅊㅌㅍㅌㅊㅍ','pending','2025-10-31 07:19:05'),(11,'134',NULL,'dsvdsvdsvdsv','strei@gmail.com','pending','2025-10-31 07:21:34');
/*!40000 ALTER TABLE `questions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `report_counts`
--

DROP TABLE IF EXISTS `report_counts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `report_counts` (
  `target_type` enum('user','corp') COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '대상 타입',
  `target_id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '대상 ID',
  `user_id` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '관련 유저 ID',
  `corp_id` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '관련 기업 ID',
  `report_count` int DEFAULT '0' COMMENT '누적 신고 횟수',
  `is_hidden` tinyint(1) DEFAULT '0' COMMENT '숨김 처리 여부',
  `hidden_at` timestamp NULL DEFAULT NULL COMMENT '숨김 처리 시각',
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`target_type`,`target_id`),
  KEY `idx_hidden` (`is_hidden`),
  KEY `idx_report_count` (`report_count`),
  KEY `idx_report_counts_user_id` (`user_id`),
  KEY `idx_report_counts_corp_id` (`corp_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='신고 횟수 통계';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `report_counts`
--

LOCK TABLES `report_counts` WRITE;
/*!40000 ALTER TABLE `report_counts` DISABLE KEYS */;
INSERT INTO `report_counts` VALUES ('user','hidden_test_user','hidden_test_user',NULL,5,1,'2025-10-11 01:23:54','2025-11-04 08:38:22'),('user','test_user_003','test_user_003',NULL,1,0,NULL,'2025-11-04 08:38:22'),('user','test_user_2','test_user_2',NULL,1,0,NULL,'2025-11-04 08:38:22'),('user','test_user_new_002','test_user_new_002',NULL,0,0,NULL,'2025-11-04 08:40:08'),('user','user_test_123','user_test_123',NULL,1,0,NULL,'2025-11-04 08:38:22'),('corp','hidden_test_corp',NULL,'hidden_test_corp',5,1,'2025-10-11 01:37:26','2025-11-04 08:38:22'),('corp','limit_test_corp_1',NULL,'limit_test_corp_1',1,0,NULL,'2025-11-04 08:38:22'),('corp','test_corp_001',NULL,'test_corp_001',6,1,'2025-10-10 23:30:10','2025-11-04 08:38:22'),('corp','test_corp_777',NULL,'test_corp_777',1,0,NULL,'2025-11-04 08:38:22'),('corp','test_corp_888',NULL,'test_corp_888',1,0,NULL,'2025-11-04 08:38:22'),('corp','test_corp_99',NULL,'test_corp_99',1,0,NULL,'2025-11-04 08:38:22'),('corp','test_corp_999',NULL,'test_corp_999',1,0,NULL,'2025-11-04 08:38:22'),('corp','test_corp_aaa',NULL,'test_corp_aaa',1,0,NULL,'2025-11-04 08:38:22'),('corp','test_corp_bbb',NULL,'test_corp_bbb',1,0,NULL,'2025-11-04 08:38:22'),('corp','test_corp_new_001',NULL,'test_corp_new_001',0,0,NULL,'2025-11-04 08:39:42');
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
  `reported_type` enum('user','corp') COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '신고 대상 타입',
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
) ENGINE=InnoDB AUTO_INCREMENT=31 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='신고 내역';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `reports`
--

LOCK TABLES `reports` WRITE;
/*!40000 ALTER TABLE `reports` DISABLE KEYS */;
INSERT INTO `reports` VALUES (1,'user','test_user_001','corp','test_corp_001','test_user_001','test_corp_001','허위 정보','2025-10-10 23:29:17'),(3,'user','test_user_002','corp','test_corp_001','test_user_002','test_corp_001','부적절한 내용','2025-10-10 23:29:59'),(4,'corp','test_corp_002','user','test_user_003','test_user_003','test_corp_002','기타','2025-10-10 23:30:02'),(5,'user','test_user_003','corp','test_corp_001','test_user_003','test_corp_001','허위 정보','2025-10-10 23:30:10'),(6,'user','test_user_004','corp','test_corp_001','test_user_004','test_corp_001','허위 정보','2025-10-10 23:30:10'),(7,'user','test_user_005','corp','test_corp_001','test_user_005','test_corp_001','허위 정보','2025-10-10 23:30:10'),(8,'user','test_user_006','corp','test_corp_001','test_user_006','test_corp_001','허위 정보','2025-10-10 23:30:10'),(9,'user','daily_limit_test_user','corp','test_corp_999','daily_limit_test_user','test_corp_999','테스트','2025-10-11 00:58:20'),(10,'user','daily_limit_test_user','corp','test_corp_888','daily_limit_test_user','test_corp_888','다른 대상 신고','2025-10-11 00:58:27'),(11,'user','daily_limit_test_user','corp','test_corp_777','daily_limit_test_user','test_corp_777','세번째 신고','2025-10-11 00:59:16'),(12,'user','test_final_user_999','corp','test_corp_aaa','test_final_user_999','test_corp_aaa','첫번째 신고','2025-10-11 00:59:30'),(13,'user','test_final_user_999','corp','test_corp_bbb','test_final_user_999','test_corp_bbb','두번째 신고 - 차단되어야 함','2025-10-11 00:59:42'),(14,'user','limit_test_user','corp','limit_test_corp_1','limit_test_user','limit_test_corp_1','첫 번째 신고','2025-10-11 01:00:32'),(15,'corp','corp_limit_test','user','user_test_123','user_test_123','corp_limit_test','기업의 첫 신고','2025-10-11 01:16:36'),(16,'user','hidden_test_reporter_1','user','hidden_test_user',NULL,NULL,'test report 1','2025-10-11 01:23:53'),(17,'user','hidden_test_reporter_2','user','hidden_test_user',NULL,NULL,'test report 2','2025-10-11 01:23:54'),(18,'user','hidden_test_reporter_3','user','hidden_test_user',NULL,NULL,'test report 3','2025-10-11 01:23:54'),(19,'user','hidden_test_reporter_4','user','hidden_test_user',NULL,NULL,'test report 4','2025-10-11 01:23:54'),(20,'user','hidden_test_reporter_5','user','hidden_test_user',NULL,NULL,'test report 5 - triggers hide','2025-10-11 01:23:54'),(21,'user','corp_hidden_test_reporter_1','corp','hidden_test_corp','corp_hidden_test_reporter_1','hidden_test_corp','test','2025-10-11 01:37:25'),(22,'user','corp_hidden_test_reporter_2','corp','hidden_test_corp','corp_hidden_test_reporter_2','hidden_test_corp','test','2025-10-11 01:37:25'),(23,'user','corp_hidden_test_reporter_3','corp','hidden_test_corp','corp_hidden_test_reporter_3','hidden_test_corp','test','2025-10-11 01:37:25'),(24,'user','corp_hidden_test_reporter_4','corp','hidden_test_corp','corp_hidden_test_reporter_4','hidden_test_corp','test','2025-10-11 01:37:26'),(25,'user','corp_hidden_test_reporter_5','corp','hidden_test_corp','corp_hidden_test_reporter_5','hidden_test_corp','test','2025-10-11 01:37:26'),(26,'user','test_user_1','user','test_user_2',NULL,NULL,'테스트 신고','2025-10-12 13:58:37'),(27,'user','test_user_99','corp','test_corp_99','test_user_99','test_corp_99','테스트 재신고','2025-10-13 11:40:39');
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
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=43 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `uploaded_images`
--

LOCK TABLES `uploaded_images` WRITE;
/*!40000 ALTER TABLE `uploaded_images` DISABLE KEYS */;
INSERT INTO `uploaded_images` VALUES (1,22,'image_picker_24425B91-DBD6-44E6-8DBD-FA0AFC253F57-61438-0000A0C19724C81E.png','22-1738658881941-e1c1d943-a44f-4f7e-9125-9de5fc490069-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/22-1738658881941-e1c1d943-a44f-4f7e-9125-9de5fc490069-original.png','22-1738658881941-e1c1d943-a44f-4f7e-9125-9de5fc490069-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/22-1738658881941-e1c1d943-a44f-4f7e-9125-9de5fc490069-compressed.jpeg','22-1738658881941-e1c1d943-a44f-4f7e-9125-9de5fc490069','22-1738658881941-e1c1d943-a44f-4f7e-9125-9de5fc490069-compressed.jpeg','2025-02-04 08:48:02'),(2,24,'image_picker_98AB2628-48FD-4DC3-9533-C0DEE634428A-61438-0000A0C953E8A863.png','24-1738660264953-121f94d3-406d-409a-a910-0240755c7b46-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/24-1738660264953-121f94d3-406d-409a-a910-0240755c7b46-original.png','24-1738660264953-121f94d3-406d-409a-a910-0240755c7b46-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/24-1738660264953-121f94d3-406d-409a-a910-0240755c7b46-compressed.jpeg','24-1738660264953-121f94d3-406d-409a-a910-0240755c7b46','24-1738660264953-121f94d3-406d-409a-a910-0240755c7b46-compressed.jpeg','2025-02-04 09:11:05'),(3,25,'image_picker_45C680CF-CB43-47C1-8854-4DF04EEB3EA6-61438-0000A0CE9371CC76.png','25-1738661205484-7fb06046-dedb-40c4-af7f-aa652ee978b3-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/25-1738661205484-7fb06046-dedb-40c4-af7f-aa652ee978b3-original.png','25-1738661205484-7fb06046-dedb-40c4-af7f-aa652ee978b3-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/25-1738661205484-7fb06046-dedb-40c4-af7f-aa652ee978b3-compressed.jpeg','25-1738661205484-7fb06046-dedb-40c4-af7f-aa652ee978b3','25-1738661205484-7fb06046-dedb-40c4-af7f-aa652ee978b3-compressed.jpeg','2025-02-04 09:26:45'),(4,51,'image_picker_162C37E4-F57E-402B-9FAD-605304DCC565-72604-0000A28D5F060DD7.png','51-1738741174387-eb685bdb-c8e1-4d53-9d4e-7cb14babd2d9-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/51-1738741174387-eb685bdb-c8e1-4d53-9d4e-7cb14babd2d9-original.png','51-1738741174387-eb685bdb-c8e1-4d53-9d4e-7cb14babd2d9-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/51-1738741174387-eb685bdb-c8e1-4d53-9d4e-7cb14babd2d9-compressed.jpeg','51-1738741174387-eb685bdb-c8e1-4d53-9d4e-7cb14babd2d9','51-1738741174387-eb685bdb-c8e1-4d53-9d4e-7cb14babd2d9-compressed.jpeg','2025-02-05 07:39:34'),(5,52,'image_picker_51382530-EFB6-4DE1-9662-E59A9C7555F3-31961-0000A436AAE04FB9.png','52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57-original.png','52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57-compressed.jpeg','52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57','52-1738817282229-faca3950-5fb5-46b4-a687-6746f14efb57-compressed.jpeg','2025-02-06 04:48:02'),(6,52,'image_picker_51382530-EFB6-4DE1-9662-E59A9C7555F3-31961-0000A436AAE04FB9.png','52-1738817282651-5e0cdb79-aa0a-46b9-a358-77f9d8f99948-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/52-1738817282651-5e0cdb79-aa0a-46b9-a358-77f9d8f99948-original.png','52-1738817282651-5e0cdb79-aa0a-46b9-a358-77f9d8f99948-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/52-1738817282651-5e0cdb79-aa0a-46b9-a358-77f9d8f99948-compressed.jpeg','52-1738817282651-5e0cdb79-aa0a-46b9-a358-77f9d8f99948','52-1738817282651-5e0cdb79-aa0a-46b9-a358-77f9d8f99948-compressed.jpeg','2025-02-06 04:48:03'),(7,53,'image_picker_0A23DE2B-5319-4263-BFED-8E069EEF3C51-31961-0000A44D50CF9AE7.png','53-1738821339319-c4d8550a-6ebf-44b3-93d5-424b55ef027e-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/53-1738821339319-c4d8550a-6ebf-44b3-93d5-424b55ef027e-original.png','53-1738821339319-c4d8550a-6ebf-44b3-93d5-424b55ef027e-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/53-1738821339319-c4d8550a-6ebf-44b3-93d5-424b55ef027e-compressed.jpeg','53-1738821339319-c4d8550a-6ebf-44b3-93d5-424b55ef027e','53-1738821339319-c4d8550a-6ebf-44b3-93d5-424b55ef027e-compressed.jpeg','2025-02-06 05:55:39'),(8,30,'image_picker_92F7BBF4-72B1-4F4B-B017-332B6DF80962-31961-0000A4666DB7D8FF.png','30-1738825835937-0dc5fb12-73dc-4153-9a74-a36de4d8b8f1-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/30-1738825835937-0dc5fb12-73dc-4153-9a74-a36de4d8b8f1-original.png','30-1738825835937-0dc5fb12-73dc-4153-9a74-a36de4d8b8f1-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/30-1738825835937-0dc5fb12-73dc-4153-9a74-a36de4d8b8f1-compressed.jpeg','30-1738825835937-0dc5fb12-73dc-4153-9a74-a36de4d8b8f1','30-1738825835937-0dc5fb12-73dc-4153-9a74-a36de4d8b8f1-compressed.jpeg','2025-02-06 07:10:36'),(9,54,'image_picker_6D1FF08B-1534-4A6C-8AE6-0530DE1047EB-85285-0000AFDA921C78BB.png','55-1739350566378-1dec5c65-b093-496f-867a-8e6b12c9dfbf-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/55-1739350566378-1dec5c65-b093-496f-867a-8e6b12c9dfbf-original.png','55-1739350566378-1dec5c65-b093-496f-867a-8e6b12c9dfbf-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/55-1739350566378-1dec5c65-b093-496f-867a-8e6b12c9dfbf-compressed.jpeg','55-1739350566378-1dec5c65-b093-496f-867a-8e6b12c9dfbf','55-1739350566378-1dec5c65-b093-496f-867a-8e6b12c9dfbf-compressed.jpeg','2025-02-12 08:56:06'),(10,56,'image_picker_8F682EDF-13D0-4949-9287-F050BA8014FE-25127-001EC094B4112A43.jpg','56-1739950178596-0f0e3cf5-cc87-444b-adf5-6b8970d7528c-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/56-1739950178596-0f0e3cf5-cc87-444b-adf5-6b8970d7528c-original.jpg','56-1739950178596-0f0e3cf5-cc87-444b-adf5-6b8970d7528c-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/56-1739950178596-0f0e3cf5-cc87-444b-adf5-6b8970d7528c-compressed.jpeg','56-1739950178596-0f0e3cf5-cc87-444b-adf5-6b8970d7528c','56-1739950178596-0f0e3cf5-cc87-444b-adf5-6b8970d7528c-compressed.jpeg','2025-02-19 07:29:38'),(11,61,'image_picker_4673B513-78BB-4811-B7E8-62297B179724-73989-0023ABE8295478C5.jpg','61-1741334805017-342f0d8a-db04-4197-bf98-22141996b049-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/61-1741334805017-342f0d8a-db04-4197-bf98-22141996b049-original.jpg','61-1741334805017-342f0d8a-db04-4197-bf98-22141996b049-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/61-1741334805017-342f0d8a-db04-4197-bf98-22141996b049-compressed.jpeg','61-1741334805017-342f0d8a-db04-4197-bf98-22141996b049','61-1741334805017-342f0d8a-db04-4197-bf98-22141996b049-compressed.jpeg','2025-03-07 08:06:45'),(13,65,'image_picker_19668987-CDA8-4FDF-8EB2-D2E0C6E7D6C0-77604-0029D46AFE4E50BD.png','65-1743068239286-6ba5ffb1-42d5-441e-b851-dd4563a98a32-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/65-1743068239286-6ba5ffb1-42d5-441e-b851-dd4563a98a32-original.png','65-1743068239286-6ba5ffb1-42d5-441e-b851-dd4563a98a32-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/65-1743068239286-6ba5ffb1-42d5-441e-b851-dd4563a98a32-compressed.jpeg','65-1743068239286-6ba5ffb1-42d5-441e-b851-dd4563a98a32','65-1743068239286-6ba5ffb1-42d5-441e-b851-dd4563a98a32-compressed.jpeg','2025-03-27 09:37:19'),(14,66,'image_picker_B1CB0A42-3469-4152-ACE9-1C8769B19415-7105-000058406DD6D73F.jpg','66-1744188058117-9703b21f-696f-4bef-b8db-aa28358dd013-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/66-1744188058117-9703b21f-696f-4bef-b8db-aa28358dd013-original.jpg','66-1744188058117-9703b21f-696f-4bef-b8db-aa28358dd013-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/66-1744188058117-9703b21f-696f-4bef-b8db-aa28358dd013-compressed.jpeg','66-1744188058117-9703b21f-696f-4bef-b8db-aa28358dd013','66-1744188058117-9703b21f-696f-4bef-b8db-aa28358dd013-compressed.jpeg','2025-04-09 08:40:58'),(15,66,'image_picker_9CB7286E-8CB9-430D-9225-789AAD87EE2E-7105-0000583F9B0DE792.jpg','66-1744188058587-50ca9737-7804-444b-9b30-e66fc6a109c6-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/66-1744188058587-50ca9737-7804-444b-9b30-e66fc6a109c6-original.jpg','66-1744188058587-50ca9737-7804-444b-9b30-e66fc6a109c6-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/66-1744188058587-50ca9737-7804-444b-9b30-e66fc6a109c6-compressed.jpeg','66-1744188058587-50ca9737-7804-444b-9b30-e66fc6a109c6','66-1744188058587-50ca9737-7804-444b-9b30-e66fc6a109c6-compressed.jpeg','2025-04-09 08:40:58'),(16,66,'image_picker_E72646D0-1770-46A8-8FED-740F725CE1FE-7105-000058407F297F8B.png','66-1744188059019-fa9542f5-8052-45ca-be3d-d4d03d2bd351-original.png','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/66-1744188059019-fa9542f5-8052-45ca-be3d-d4d03d2bd351-original.png','66-1744188059019-fa9542f5-8052-45ca-be3d-d4d03d2bd351-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/66-1744188059019-fa9542f5-8052-45ca-be3d-d4d03d2bd351-compressed.jpeg','66-1744188059019-fa9542f5-8052-45ca-be3d-d4d03d2bd351','66-1744188059019-fa9542f5-8052-45ca-be3d-d4d03d2bd351-compressed.jpeg','2025-04-09 08:40:59'),(17,69,'image_picker_3208A64B-C5E8-47A9-A29D-A4154F42B45E-30340-0000AFEADE955AF6.jpg','69-1744786917234-37a68b59-b999-438e-9747-c8d4e960d71a-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/69-1744786917234-37a68b59-b999-438e-9747-c8d4e960d71a-original.jpg','69-1744786917234-37a68b59-b999-438e-9747-c8d4e960d71a-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/69-1744786917234-37a68b59-b999-438e-9747-c8d4e960d71a-compressed.jpeg','69-1744786917234-37a68b59-b999-438e-9747-c8d4e960d71a','69-1744786917234-37a68b59-b999-438e-9747-c8d4e960d71a-compressed.jpeg','2025-04-16 07:01:57'),(18,69,'image_picker_8A03D10D-D80E-4AA9-B9A4-1670ACE71B3D-30340-0000AFEB5FBA9F0B.jpg','69-1744786917977-a5d683b8-9975-4d05-b05a-45316e05bed5-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/69-1744786917977-a5d683b8-9975-4d05-b05a-45316e05bed5-original.jpg','69-1744786917977-a5d683b8-9975-4d05-b05a-45316e05bed5-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/69-1744786917977-a5d683b8-9975-4d05-b05a-45316e05bed5-compressed.jpeg','69-1744786917977-a5d683b8-9975-4d05-b05a-45316e05bed5','69-1744786917977-a5d683b8-9975-4d05-b05a-45316e05bed5-compressed.jpeg','2025-04-16 07:01:58'),(19,69,'image_picker_F19F9DF0-FC66-43C1-9312-EF53BCB0C43B-30340-0000AFEAFC07F66D.jpg','69-1744786919195-e8bc2719-84ae-413d-91de-fb6a57cefd23-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/69-1744786919195-e8bc2719-84ae-413d-91de-fb6a57cefd23-original.jpg','69-1744786919195-e8bc2719-84ae-413d-91de-fb6a57cefd23-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/69-1744786919195-e8bc2719-84ae-413d-91de-fb6a57cefd23-compressed.jpeg','69-1744786919195-e8bc2719-84ae-413d-91de-fb6a57cefd23','69-1744786919195-e8bc2719-84ae-413d-91de-fb6a57cefd23-compressed.jpeg','2025-04-16 07:01:59'),(20,75,'image_picker_F306EED8-57CA-42F7-9176-F98626497A3B-52841-0001344F325F0D12.jpg','75-1747723170439-bbbf6a9e-3d79-41f4-9163-0da6db6e35f9-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/75-1747723170439-bbbf6a9e-3d79-41f4-9163-0da6db6e35f9-original.jpg','75-1747723170439-bbbf6a9e-3d79-41f4-9163-0da6db6e35f9-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/75-1747723170439-bbbf6a9e-3d79-41f4-9163-0da6db6e35f9-compressed.jpeg','75-1747723170439-bbbf6a9e-3d79-41f4-9163-0da6db6e35f9','75-1747723170439-bbbf6a9e-3d79-41f4-9163-0da6db6e35f9-compressed.jpeg','2025-05-20 06:39:30'),(24,77,'image_picker_6C380989-9C0B-4BDA-9981-96672740FE91-21923-00017F96C2EA72FF.jpg','77-1747805861480-64f7a1b8-dbc0-492d-9c4f-2001f59b9191-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/77-1747805861480-64f7a1b8-dbc0-492d-9c4f-2001f59b9191-original.jpg','77-1747805861480-64f7a1b8-dbc0-492d-9c4f-2001f59b9191-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/77-1747805861480-64f7a1b8-dbc0-492d-9c4f-2001f59b9191-compressed.jpeg','77-1747805861480-64f7a1b8-dbc0-492d-9c4f-2001f59b9191','77-1747805861480-64f7a1b8-dbc0-492d-9c4f-2001f59b9191-compressed.jpeg','2025-05-21 05:37:41'),(34,78,'image_picker_B5594F3E-EBD2-486C-8BB6-272D105DAF7E-74259-000445C27454CF02.jpg','78-1748586719930-456ef9ea-8be4-4f09-8dc5-d5138d393998-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/78-1748586719930-456ef9ea-8be4-4f09-8dc5-d5138d393998-original.jpg','78-1748586719930-456ef9ea-8be4-4f09-8dc5-d5138d393998-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/78-1748586719930-456ef9ea-8be4-4f09-8dc5-d5138d393998-compressed.jpeg','78-1748586719930-456ef9ea-8be4-4f09-8dc5-d5138d393998','78-1748586719930-456ef9ea-8be4-4f09-8dc5-d5138d393998-compressed.jpeg','2025-05-30 06:32:00'),(35,78,'image_picker_3468C416-FA61-43DD-A524-2FD849E6BE45-74259-000445C63579DA46.jpg','78-1748586720372-5ccf92d5-9078-433e-ae5d-c6a0e1257312-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/78-1748586720372-5ccf92d5-9078-433e-ae5d-c6a0e1257312-original.jpg','78-1748586720372-5ccf92d5-9078-433e-ae5d-c6a0e1257312-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/78-1748586720372-5ccf92d5-9078-433e-ae5d-c6a0e1257312-compressed.jpeg','78-1748586720372-5ccf92d5-9078-433e-ae5d-c6a0e1257312','78-1748586720372-5ccf92d5-9078-433e-ae5d-c6a0e1257312-compressed.jpeg','2025-05-30 06:32:00'),(36,78,'image_picker_7D4F2D39-2DBE-41C4-A11B-F5E59C11E5F2-74259-000445C6ABEE8B0B.jpg','78-1748586720804-231468dd-5c0c-4aa1-9fa9-b0294cd37a37-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/78-1748586720804-231468dd-5c0c-4aa1-9fa9-b0294cd37a37-original.jpg','78-1748586720804-231468dd-5c0c-4aa1-9fa9-b0294cd37a37-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/78-1748586720804-231468dd-5c0c-4aa1-9fa9-b0294cd37a37-compressed.jpeg','78-1748586720804-231468dd-5c0c-4aa1-9fa9-b0294cd37a37','78-1748586720804-231468dd-5c0c-4aa1-9fa9-b0294cd37a37-compressed.jpeg','2025-05-30 06:32:01'),(37,78,'image_picker_12189238-564B-4A6D-8EF2-90430B998EE2-74259-000445C71638BAD2.jpg','78-1748586721194-27e34ca7-2ca7-4ae1-b42c-d1346e11777b-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/78-1748586721194-27e34ca7-2ca7-4ae1-b42c-d1346e11777b-original.jpg','78-1748586721194-27e34ca7-2ca7-4ae1-b42c-d1346e11777b-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/78-1748586721194-27e34ca7-2ca7-4ae1-b42c-d1346e11777b-compressed.jpeg','78-1748586721194-27e34ca7-2ca7-4ae1-b42c-d1346e11777b','78-1748586721194-27e34ca7-2ca7-4ae1-b42c-d1346e11777b-compressed.jpeg','2025-05-30 06:32:01'),(38,78,'image_picker_D4E2E206-721D-489B-961C-DA5361BF4605-74259-000445C78AACCB7E.jpg','78-1748586721682-a200b3be-73ef-4187-8f1b-7d505909aee8-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/78-1748586721682-a200b3be-73ef-4187-8f1b-7d505909aee8-original.jpg','78-1748586721682-a200b3be-73ef-4187-8f1b-7d505909aee8-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/78-1748586721682-a200b3be-73ef-4187-8f1b-7d505909aee8-compressed.jpeg','78-1748586721682-a200b3be-73ef-4187-8f1b-7d505909aee8','78-1748586721682-a200b3be-73ef-4187-8f1b-7d505909aee8-compressed.jpeg','2025-05-30 06:32:02'),(39,74,'image_picker_6C380989-9C0B-4BDA-9981-96672740FE91-21923-00017F96C2EA72FF.jpg','77-1747805861480-64f7a1b8-dbc0-492d-9c4f-2001f59b9191-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/77-1747805861480-64f7a1b8-dbc0-492d-9c4f-2001f59b9191-original.jpg','77-1747805861480-64f7a1b8-dbc0-492d-9c4f-2001f59b9191-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/77-1747805861480-64f7a1b8-dbc0-492d-9c4f-2001f59b9191-compressed.jpeg','77-1747805861480-64f7a1b8-dbc0-492d-9c4f-2001f59b9191','77-1747805861480-64f7a1b8-dbc0-492d-9c4f-2001f59b9191-compressed.jpeg','2025-05-21 05:37:41');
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
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=49 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `uploaded_images_corp`
--

LOCK TABLES `uploaded_images_corp` WRITE;
/*!40000 ALTER TABLE `uploaded_images_corp` DISABLE KEYS */;
INSERT INTO `uploaded_images_corp` VALUES (8,6,'image_picker_D2330720-9231-4456-9E70-E429C1E3F878-54161-000086602D07CBF3.png','6-1737450590074-0a67c443-9465-4820-b339-2380ca0abb9b-original.png','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/6-1737450590074-0a67c443-9465-4820-b339-2380ca0abb9b-original.png','6-1737450590074-0a67c443-9465-4820-b339-2380ca0abb9b-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/6-1737450590074-0a67c443-9465-4820-b339-2380ca0abb9b-compressed.jpeg','6-1737450590074-0a67c443-9465-4820-b339-2380ca0abb9b','6-1737450590074-0a67c443-9465-4820-b339-2380ca0abb9b-compressed.jpeg','2025-01-21 09:09:50'),(9,22,'image_picker_78A4954E-4EBF-49F8-89CA-6D644C5DFD9F-15028-0000A2B92F9365B4.png','22-1738748994742-ffb46300-0428-4aa2-a75d-394d92db77c7-original.png','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/22-1738748994742-ffb46300-0428-4aa2-a75d-394d92db77c7-original.png','22-1738748994742-ffb46300-0428-4aa2-a75d-394d92db77c7-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/22-1738748994742-ffb46300-0428-4aa2-a75d-394d92db77c7-compressed.jpeg','22-1738748994742-ffb46300-0428-4aa2-a75d-394d92db77c7','22-1738748994742-ffb46300-0428-4aa2-a75d-394d92db77c7-compressed.jpeg','2025-02-05 09:49:55'),(10,23,'image_picker_50DE6BF0-4DD8-46AA-9B95-352D99849CD3-31961-0000A434597D9672.png','23-1738816848543-10eefe92-11e3-49dc-aefb-d568fb1c25c2-original.png','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/23-1738816848543-10eefe92-11e3-49dc-aefb-d568fb1c25c2-original.png','23-1738816848543-10eefe92-11e3-49dc-aefb-d568fb1c25c2-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/23-1738816848543-10eefe92-11e3-49dc-aefb-d568fb1c25c2-compressed.jpeg','23-1738816848543-10eefe92-11e3-49dc-aefb-d568fb1c25c2','23-1738816848543-10eefe92-11e3-49dc-aefb-d568fb1c25c2-compressed.jpeg','2025-02-06 04:40:48'),(11,1,'image_picker_DC8B42C4-4ED0-472B-993E-A3CA5FE7E547-31961-0000A46606CA4010.png','1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-original.png','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-original.png','1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-compressed.jpeg','1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6','1-1738825741435-8e2c1721-a89c-40a0-b483-cacc142a16d6-compressed.jpeg','2025-02-06 07:09:01'),(12,2,'image_picker_4B7ED46D-AF2C-4493-B0F5-E8D4CD67272D-66354-0000A5EB8CAA3386.png','2-1738895446924-f861d4f5-9149-44e9-b9ac-97def3a7536f-original.png','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/2-1738895446924-f861d4f5-9149-44e9-b9ac-97def3a7536f-original.png','2-1738895446924-f861d4f5-9149-44e9-b9ac-97def3a7536f-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/2-1738895446924-f861d4f5-9149-44e9-b9ac-97def3a7536f-compressed.jpeg','2-1738895446924-f861d4f5-9149-44e9-b9ac-97def3a7536f','2-1738895446924-f861d4f5-9149-44e9-b9ac-97def3a7536f-compressed.jpeg','2025-02-07 02:30:47'),(13,4,'image_picker_CC012BEF-9CF5-40EC-9A2A-6045C8E043DE-85285-0000A6662161BB97.png','4-1738917382419-b19a9c1e-4e3d-4f46-86ee-cec6c20a354a-original.png','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/4-1738917382419-b19a9c1e-4e3d-4f46-86ee-cec6c20a354a-original.png','4-1738917382419-b19a9c1e-4e3d-4f46-86ee-cec6c20a354a-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/4-1738917382419-b19a9c1e-4e3d-4f46-86ee-cec6c20a354a-compressed.jpeg','4-1738917382419-b19a9c1e-4e3d-4f46-86ee-cec6c20a354a','4-1738917382419-b19a9c1e-4e3d-4f46-86ee-cec6c20a354a-compressed.jpeg','2025-02-07 08:36:22'),(14,7,'image_picker_59934413-EA05-4E6A-A650-36910DD489CC-2207-002137A6FC396D94.jpg','7-1740644014526-9afcd2af-1908-4135-a310-74cf80947add-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/7-1740644014526-9afcd2af-1908-4135-a310-74cf80947add-original.jpg','7-1740644014526-9afcd2af-1908-4135-a310-74cf80947add-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/7-1740644014526-9afcd2af-1908-4135-a310-74cf80947add-compressed.jpeg','7-1740644014526-9afcd2af-1908-4135-a310-74cf80947add','7-1740644014526-9afcd2af-1908-4135-a310-74cf80947add-compressed.jpeg','2025-02-27 08:13:34'),(16,28,'image_picker_38B15C1D-5458-459A-AB1F-CDE4C567319F-88011-002977D19D8F7DA9.jpg','28-1742966365169-2edd7284-1e44-4662-9485-3aa4ae817659-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/28-1742966365169-2edd7284-1e44-4662-9485-3aa4ae817659-original.jpg','28-1742966365169-2edd7284-1e44-4662-9485-3aa4ae817659-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/28-1742966365169-2edd7284-1e44-4662-9485-3aa4ae817659-compressed.jpeg','28-1742966365169-2edd7284-1e44-4662-9485-3aa4ae817659','28-1742966365169-2edd7284-1e44-4662-9485-3aa4ae817659-compressed.jpeg','2025-03-26 05:19:25'),(17,29,'image_picker_1165231E-AAE6-4CCF-9306-A1EBFDF82F0D-57923-0029C6F852949983.png','29-1743053448506-c9d30c07-9f9c-4d8f-9580-206dd3cc3edb-original.png','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/29-1743053448506-c9d30c07-9f9c-4d8f-9580-206dd3cc3edb-original.png','29-1743053448506-c9d30c07-9f9c-4d8f-9580-206dd3cc3edb-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/29-1743053448506-c9d30c07-9f9c-4d8f-9580-206dd3cc3edb-compressed.jpeg','29-1743053448506-c9d30c07-9f9c-4d8f-9580-206dd3cc3edb','29-1743053448506-c9d30c07-9f9c-4d8f-9580-206dd3cc3edb-compressed.jpeg','2025-03-27 05:30:48'),(18,35,'image_picker_DC38AD96-8488-4800-ABD9-2241DFBEC29A-65496-00027485458298E0.jpg','35-1744300088777-7d3e0180-bd56-4d54-be89-ad16c492774c-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/35-1744300088777-7d3e0180-bd56-4d54-be89-ad16c492774c-original.jpg','35-1744300088777-7d3e0180-bd56-4d54-be89-ad16c492774c-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/35-1744300088777-7d3e0180-bd56-4d54-be89-ad16c492774c-compressed.jpeg','35-1744300088777-7d3e0180-bd56-4d54-be89-ad16c492774c','35-1744300088777-7d3e0180-bd56-4d54-be89-ad16c492774c-compressed.jpeg','2025-04-10 15:48:09'),(19,35,'image_picker_005DAE8B-807F-448B-9260-C36C6727DD14-65496-00027485571EFEC7.jpg','35-1744300089444-d68811ec-36e5-41a7-8aa2-1f2ca7f72b3c-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/35-1744300089444-d68811ec-36e5-41a7-8aa2-1f2ca7f72b3c-original.jpg','35-1744300089444-d68811ec-36e5-41a7-8aa2-1f2ca7f72b3c-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/35-1744300089444-d68811ec-36e5-41a7-8aa2-1f2ca7f72b3c-compressed.jpeg','35-1744300089444-d68811ec-36e5-41a7-8aa2-1f2ca7f72b3c','35-1744300089444-d68811ec-36e5-41a7-8aa2-1f2ca7f72b3c-compressed.jpeg','2025-04-10 15:48:09'),(20,35,'image_picker_F384719D-B571-4C72-883F-8FAF6FC85C1D-65496-000274854F29C8BD.jpg','35-1744300089909-ddfef1c9-92a3-4b67-ad81-4d38b30f7aae-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/35-1744300089909-ddfef1c9-92a3-4b67-ad81-4d38b30f7aae-original.jpg','35-1744300089909-ddfef1c9-92a3-4b67-ad81-4d38b30f7aae-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/35-1744300089909-ddfef1c9-92a3-4b67-ad81-4d38b30f7aae-compressed.jpeg','35-1744300089909-ddfef1c9-92a3-4b67-ad81-4d38b30f7aae','35-1744300089909-ddfef1c9-92a3-4b67-ad81-4d38b30f7aae-compressed.jpeg','2025-04-10 15:48:10'),(28,37,'image_picker_1A804B9E-8CDF-4651-8E74-504452178D5B-30340-0000B10C7D3E761F.jpg','37-1744788153218-da655918-97d6-42f4-8f30-96f36fffdf23-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/37-1744788153218-da655918-97d6-42f4-8f30-96f36fffdf23-original.jpg','37-1744788153218-da655918-97d6-42f4-8f30-96f36fffdf23-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/37-1744788153218-da655918-97d6-42f4-8f30-96f36fffdf23-compressed.jpeg','37-1744788153218-da655918-97d6-42f4-8f30-96f36fffdf23','37-1744788153218-da655918-97d6-42f4-8f30-96f36fffdf23-compressed.jpeg','2025-04-16 07:22:33'),(29,37,'image_picker_52EC1CC0-4860-468E-BC0F-7454F892CD7C-30340-0000B10C8D7F89F6.jpg','37-1744788153965-64bc55e4-cafd-436a-acd1-11d2ec0a5b3e-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/37-1744788153965-64bc55e4-cafd-436a-acd1-11d2ec0a5b3e-original.jpg','37-1744788153965-64bc55e4-cafd-436a-acd1-11d2ec0a5b3e-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/37-1744788153965-64bc55e4-cafd-436a-acd1-11d2ec0a5b3e-compressed.jpeg','37-1744788153965-64bc55e4-cafd-436a-acd1-11d2ec0a5b3e','37-1744788153965-64bc55e4-cafd-436a-acd1-11d2ec0a5b3e-compressed.jpeg','2025-04-16 07:22:34'),(30,37,'image_picker_EB277FA4-0663-44A1-8E41-0299D3FD8187-30340-0000B10C9DF5841E.jpg','37-1744788154724-56fe01dd-9a21-41d9-a527-199817b963d6-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/37-1744788154724-56fe01dd-9a21-41d9-a527-199817b963d6-original.jpg','37-1744788154724-56fe01dd-9a21-41d9-a527-199817b963d6-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/37-1744788154724-56fe01dd-9a21-41d9-a527-199817b963d6-compressed.jpeg','37-1744788154724-56fe01dd-9a21-41d9-a527-199817b963d6','37-1744788154724-56fe01dd-9a21-41d9-a527-199817b963d6-compressed.jpeg','2025-04-16 07:22:35'),(31,38,'image_picker_C0BFAA23-9848-40D2-AF4C-D3024652F83D-64620-00032365195EB034.jpg','38-1745476820852-d3cfca04-fa6a-4c25-acab-72b89510db79-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/38-1745476820852-d3cfca04-fa6a-4c25-acab-72b89510db79-original.jpg','38-1745476820852-d3cfca04-fa6a-4c25-acab-72b89510db79-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/38-1745476820852-d3cfca04-fa6a-4c25-acab-72b89510db79-compressed.jpeg','38-1745476820852-d3cfca04-fa6a-4c25-acab-72b89510db79','38-1745476820852-d3cfca04-fa6a-4c25-acab-72b89510db79-compressed.jpeg','2025-04-24 06:40:21'),(33,39,'image_picker_2E59A64C-3417-4EB0-91BE-DB26ED8B778A-64620-00032CE0DD488676.jpg','39-1745487248829-9c4c3f3c-5780-4839-aace-a16111878867-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/39-1745487248829-9c4c3f3c-5780-4839-aace-a16111878867-original.jpg','39-1745487248829-9c4c3f3c-5780-4839-aace-a16111878867-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/39-1745487248829-9c4c3f3c-5780-4839-aace-a16111878867-compressed.jpeg','39-1745487248829-9c4c3f3c-5780-4839-aace-a16111878867','39-1745487248829-9c4c3f3c-5780-4839-aace-a16111878867-compressed.jpeg','2025-04-24 09:34:09'),(34,39,'image_picker_E5E15045-8810-44C3-9C00-0794748EDE12-64620-00032CE10E0810AB.jpg','39-1745487249549-980dd116-b74b-42a7-b7bf-4dc135c08e25-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/39-1745487249549-980dd116-b74b-42a7-b7bf-4dc135c08e25-original.jpg','39-1745487249549-980dd116-b74b-42a7-b7bf-4dc135c08e25-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/39-1745487249549-980dd116-b74b-42a7-b7bf-4dc135c08e25-compressed.jpeg','39-1745487249549-980dd116-b74b-42a7-b7bf-4dc135c08e25','39-1745487249549-980dd116-b74b-42a7-b7bf-4dc135c08e25-compressed.jpeg','2025-04-24 09:34:09'),(35,41,'1000000037.jpg','41-1745562762620-381a6ccd-ae0a-43ff-8b72-19e7abbbe1f1-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/41-1745562762620-381a6ccd-ae0a-43ff-8b72-19e7abbbe1f1-original.jpg','41-1745562762620-381a6ccd-ae0a-43ff-8b72-19e7abbbe1f1-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/41-1745562762620-381a6ccd-ae0a-43ff-8b72-19e7abbbe1f1-compressed.jpeg','41-1745562762620-381a6ccd-ae0a-43ff-8b72-19e7abbbe1f1','41-1745562762620-381a6ccd-ae0a-43ff-8b72-19e7abbbe1f1-compressed.jpeg','2025-04-25 06:32:43'),(36,41,'1000000036.jpg','41-1745562763335-a12f0d60-546a-4ba1-b576-5bd53e2d0bf1-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/41-1745562763335-a12f0d60-546a-4ba1-b576-5bd53e2d0bf1-original.jpg','41-1745562763335-a12f0d60-546a-4ba1-b576-5bd53e2d0bf1-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/41-1745562763335-a12f0d60-546a-4ba1-b576-5bd53e2d0bf1-compressed.jpeg','41-1745562763335-a12f0d60-546a-4ba1-b576-5bd53e2d0bf1','41-1745562763335-a12f0d60-546a-4ba1-b576-5bd53e2d0bf1-compressed.jpeg','2025-04-25 06:32:43'),(37,41,'1000000037.jpg','41-1745562763591-0bdaf7e7-00c3-48cc-8208-69f20cad02ca-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/41-1745562763591-0bdaf7e7-00c3-48cc-8208-69f20cad02ca-original.jpg','41-1745562763591-0bdaf7e7-00c3-48cc-8208-69f20cad02ca-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/41-1745562763591-0bdaf7e7-00c3-48cc-8208-69f20cad02ca-compressed.jpeg','41-1745562763591-0bdaf7e7-00c3-48cc-8208-69f20cad02ca','41-1745562763591-0bdaf7e7-00c3-48cc-8208-69f20cad02ca-compressed.jpeg','2025-04-25 06:32:44'),(38,41,'1000000036.jpg','41-1745562764213-df4c20ab-645b-4ea2-ac77-4044e85d231b-original.jpg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/41-1745562764213-df4c20ab-645b-4ea2-ac77-4044e85d231b-original.jpg','41-1745562764213-df4c20ab-645b-4ea2-ac77-4044e85d231b-compressed.jpeg','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/41-1745562764213-df4c20ab-645b-4ea2-ac77-4044e85d231b-compressed.jpeg','41-1745562764213-df4c20ab-645b-4ea2-ac77-4044e85d231b','41-1745562764213-df4c20ab-645b-4ea2-ac77-4044e85d231b-compressed.jpeg','2025-04-25 06:32:44'),(39,43,'image_picker_B2815611-06EB-416C-85B4-8D8AC66572C7-74259-000535FAF102BA8B.jpg','43-1748850822097-bf0ad9f3-7b85-4086-a3d6-a9c447a11a7b-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1748850822097-bf0ad9f3-7b85-4086-a3d6-a9c447a11a7b-original.jpg','43-1748850822097-bf0ad9f3-7b85-4086-a3d6-a9c447a11a7b-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1748850822097-bf0ad9f3-7b85-4086-a3d6-a9c447a11a7b-compressed.jpeg','43-1748850822097-bf0ad9f3-7b85-4086-a3d6-a9c447a11a7b','43-1748850822097-bf0ad9f3-7b85-4086-a3d6-a9c447a11a7b-compressed.jpeg','2025-06-02 07:53:42'),(40,43,'image_picker_EA089F27-E41E-4D1E-9412-24EF37BA0C5E-74259-000535F865F26EF6.jpg','43-1748850822725-46cdbe78-aa64-49dc-9120-3f2b7b15cefd-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1748850822725-46cdbe78-aa64-49dc-9120-3f2b7b15cefd-original.jpg','43-1748850822725-46cdbe78-aa64-49dc-9120-3f2b7b15cefd-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1748850822725-46cdbe78-aa64-49dc-9120-3f2b7b15cefd-compressed.jpeg','43-1748850822725-46cdbe78-aa64-49dc-9120-3f2b7b15cefd','43-1748850822725-46cdbe78-aa64-49dc-9120-3f2b7b15cefd-compressed.jpeg','2025-06-02 07:53:42'),(41,43,'image_picker_4E0AD8AD-12B5-4003-A2E8-6741166CD093-74259-000535F923B3AE5A.jpg','43-1748850823245-03a9ce35-8c97-4e6f-863b-3a9676bbd43d-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1748850823245-03a9ce35-8c97-4e6f-863b-3a9676bbd43d-original.jpg','43-1748850823245-03a9ce35-8c97-4e6f-863b-3a9676bbd43d-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1748850823245-03a9ce35-8c97-4e6f-863b-3a9676bbd43d-compressed.jpeg','43-1748850823245-03a9ce35-8c97-4e6f-863b-3a9676bbd43d','43-1748850823245-03a9ce35-8c97-4e6f-863b-3a9676bbd43d-compressed.jpeg','2025-06-02 07:53:43'),(42,43,'image_picker_41CE06BF-D65A-4990-8A24-B1AE91B5D6D9-74259-000535FB8B64A974.jpg','43-1748850824164-0d22afac-d523-4f24-9860-d03c8cf7eb99-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1748850824164-0d22afac-d523-4f24-9860-d03c8cf7eb99-original.jpg','43-1748850824164-0d22afac-d523-4f24-9860-d03c8cf7eb99-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1748850824164-0d22afac-d523-4f24-9860-d03c8cf7eb99-compressed.jpeg','43-1748850824164-0d22afac-d523-4f24-9860-d03c8cf7eb99','43-1748850824164-0d22afac-d523-4f24-9860-d03c8cf7eb99-compressed.jpeg','2025-06-02 07:53:44'),(43,43,'image_picker_D48B21AA-0A97-4C9A-86B3-3BBF3944E7B6-74259-000535FA5BB05D7D.jpg','43-1748850824816-5acb57d8-29a1-4334-a2f9-b5ec625d934d-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1748850824816-5acb57d8-29a1-4334-a2f9-b5ec625d934d-original.jpg','43-1748850824816-5acb57d8-29a1-4334-a2f9-b5ec625d934d-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1748850824816-5acb57d8-29a1-4334-a2f9-b5ec625d934d-compressed.jpeg','43-1748850824816-5acb57d8-29a1-4334-a2f9-b5ec625d934d','43-1748850824816-5acb57d8-29a1-4334-a2f9-b5ec625d934d-compressed.jpeg','2025-06-02 07:53:45'),(44,43,'image_picker_74A4F9B6-B1D9-43C1-BB22-60DB16483111-62417-0007F09C1BA8D2B9.jpg','43-1749618976719-43781574-33fe-4b2b-a508-92dd9710c23d-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1749618976719-43781574-33fe-4b2b-a508-92dd9710c23d-original.jpg','43-1749618976719-43781574-33fe-4b2b-a508-92dd9710c23d-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1749618976719-43781574-33fe-4b2b-a508-92dd9710c23d-compressed.jpeg','43-1749618976719-43781574-33fe-4b2b-a508-92dd9710c23d','43-1749618976719-43781574-33fe-4b2b-a508-92dd9710c23d-compressed.jpeg','2025-06-11 05:16:17'),(45,43,'image_picker_6787B40C-9E5B-40FE-8DDC-4EC9F4286D9B-62417-0007F09A4E361F6A.jpg','43-1749618977315-241856d6-ea6c-4768-aac4-aaa7eed2e8e8-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1749618977315-241856d6-ea6c-4768-aac4-aaa7eed2e8e8-original.jpg','43-1749618977315-241856d6-ea6c-4768-aac4-aaa7eed2e8e8-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1749618977315-241856d6-ea6c-4768-aac4-aaa7eed2e8e8-compressed.jpeg','43-1749618977315-241856d6-ea6c-4768-aac4-aaa7eed2e8e8','43-1749618977315-241856d6-ea6c-4768-aac4-aaa7eed2e8e8-compressed.jpeg','2025-06-11 05:16:17'),(46,43,'image_picker_423AC59A-646F-48F4-84C7-F51906797070-62417-0007F09D461CB9F9.jpg','43-1749618978049-b06a0163-e9ae-4fce-85e3-711f26448318-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1749618978049-b06a0163-e9ae-4fce-85e3-711f26448318-original.jpg','43-1749618978049-b06a0163-e9ae-4fce-85e3-711f26448318-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1749618978049-b06a0163-e9ae-4fce-85e3-711f26448318-compressed.jpeg','43-1749618978049-b06a0163-e9ae-4fce-85e3-711f26448318','43-1749618978049-b06a0163-e9ae-4fce-85e3-711f26448318-compressed.jpeg','2025-06-11 05:16:18'),(47,43,'image_picker_93E562C2-E6C7-4747-937F-37343FD05142-62417-0007F09B622180CD.jpg','43-1749618979148-9d8e01d8-d978-4843-9b9e-263c3b18c41a-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1749618979148-9d8e01d8-d978-4843-9b9e-263c3b18c41a-original.jpg','43-1749618979148-9d8e01d8-d978-4843-9b9e-263c3b18c41a-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1749618979148-9d8e01d8-d978-4843-9b9e-263c3b18c41a-compressed.jpeg','43-1749618979148-9d8e01d8-d978-4843-9b9e-263c3b18c41a','43-1749618979148-9d8e01d8-d978-4843-9b9e-263c3b18c41a-compressed.jpeg','2025-06-11 05:16:19'),(48,43,'image_picker_591490B4-4BC7-4950-B914-5A6D157C8FD2-62417-0007F09BB56726AC.jpg','43-1749618979988-bac3324f-6519-4faa-b21c-6f65856c8cec-original.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1749618979988-bac3324f-6519-4faa-b21c-6f65856c8cec-original.jpg','43-1749618979988-bac3324f-6519-4faa-b21c-6f65856c8cec-compressed.jpeg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/43-1749618979988-bac3324f-6519-4faa-b21c-6f65856c8cec-compressed.jpeg','43-1749618979988-bac3324f-6519-4faa-b21c-6f65856c8cec','43-1749618979988-bac3324f-6519-4faa-b21c-6f65856c8cec-compressed.jpeg','2025-06-11 05:16:20');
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
  PRIMARY KEY (`id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_corp_id` (`corp_id`),
  KEY `idx_question_id` (`question_id`)
) ENGINE=InnoDB AUTO_INCREMENT=55 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `uploaded_images_question`
--

LOCK TABLES `uploaded_images_question` WRITE;
/*!40000 ALTER TABLE `uploaded_images_question` DISABLE KEYS */;
INSERT INTO `uploaded_images_question` VALUES (49,NULL,66,3,NULL,'image_picker_3E34F835-B8F5-4D77-83F1-B41ED0B3D8A9-11310-0001DC7144EF85D3.jpg','questions/3/1756281268126-347411161.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/questions/3/1756281268126-347411161.jpg','questions/3/1756281268126-347411161-cmp.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/questions/3/1756281268126-347411161-cmp.jpg','1756281268126-347411161.jpg','questions/3/1756281268126-347411161-cmp.jpg','2025-08-27 07:54:28'),(50,NULL,66,6,NULL,'image_picker_5E63C50C-63E3-4234-8D6A-BDEA7706BDE1-11310-0001DF745E50F29D.jpg','questions/6/1756284579560-17793227.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/questions/6/1756284579560-17793227.jpg','questions/6/1756284579560-17793227-cmp.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/questions/6/1756284579560-17793227-cmp.jpg','1756284579560-17793227.jpg','questions/6/1756284579560-17793227-cmp.jpg','2025-08-27 08:49:40'),(51,43,NULL,7,NULL,'image_picker_999A93A2-8303-41F9-98A8-C35162A62D07-11310-0001DFE9228BC0A1.jpg','questions/7/1756285080995-36221032.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/questions/7/1756285080995-36221032.jpg','questions/7/1756285080995-36221032-cmp.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/questions/7/1756285080995-36221032-cmp.jpg','1756285080995-36221032.jpg','questions/7/1756285080995-36221032-cmp.jpg','2025-08-27 08:58:01'),(52,43,NULL,8,NULL,'image_picker_E3B8A1E3-2C37-449E-A2CE-4920227DDFEE-11310-0001E10A49F4693C.jpg','questions/8/1756286332672-700044504.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/questions/8/1756286332672-700044504.jpg','questions/8/1756286332672-700044504-cmp.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/questions/8/1756286332672-700044504-cmp.jpg','1756286332672-700044504.jpg','questions/8/1756286332672-700044504-cmp.jpg','2025-08-27 09:18:53'),(53,43,NULL,8,NULL,'image_picker_277A6BEB-2D6F-46B8-9373-F2A19E369703-11310-0001E10B596542E8.jpg','questions/8/1756286333336-979132353.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/questions/8/1756286333336-979132353.jpg','questions/8/1756286333336-979132353-cmp.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/questions/8/1756286333336-979132353-cmp.jpg','1756286333336-979132353.jpg','questions/8/1756286333336-979132353-cmp.jpg','2025-08-27 09:18:53'),(54,43,NULL,8,NULL,'image_picker_48EC6EF8-707B-4640-BE19-B23705E312C8-11310-0001E10C884994AF.jpg','questions/8/1756286333850-756993420.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/questions/8/1756286333850-756993420.jpg','questions/8/1756286333850-756993420-cmp.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/questions/8/1756286333850-756993420-cmp.jpg','1756286333850-756993420.jpg','questions/8/1756286333850-756993420-cmp.jpg','2025-08-27 09:18:54');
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
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=29 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `uploaded_shortforms`
--

LOCK TABLES `uploaded_shortforms` WRITE;
/*!40000 ALTER TABLE `uploaded_shortforms` DISABLE KEYS */;
INSERT INTO `uploaded_shortforms` VALUES (1,77,'image_picker_8E1EA597-AE35-4DF6-A0D0-A2E3A3C1DC52-21923-000180005AFE1FA2trim.EA490017-93EF-4E72-BF74-FB9BFD29EE24.MOV','77-1747806303065-1eb2feac-28eb-422e-abd7-2c145c74edae-original.MOV','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/77-1747806303065-1eb2feac-28eb-422e-abd7-2c145c74edae-original.MOV','77-1747806303065-1eb2feac-28eb-422e-abd7-2c145c74edae-compressed.mp4','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/77-1747806303065-1eb2feac-28eb-422e-abd7-2c145c74edae-compressed.mp4','77-1747806303065-1eb2feac-28eb-422e-abd7-2c145c74edae-thumb.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/77-1747806303065-1eb2feac-28eb-422e-abd7-2c145c74edae-thumb.jpg',3,'77-1747806303065-1eb2feac-28eb-422e-abd7-2c145c74edae','2025-05-21 05:45:08'),(11,78,'image_picker_7EBE15F5-4C06-45E8-AC33-FA3C85F8BE0B-74259-000445C88134A548trim.34119F39-A715-4AC6-9F9B-77D66E82A12A.MOV','78-1748586718224-33a8eecd-7640-44f3-9afc-06be5c4dff84-original.MOV','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/78-1748586718224-33a8eecd-7640-44f3-9afc-06be5c4dff84-original.MOV','78-1748586718224-33a8eecd-7640-44f3-9afc-06be5c4dff84-compressed.mp4','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/78-1748586718224-33a8eecd-7640-44f3-9afc-06be5c4dff84-compressed.mp4','78-1748586718224-33a8eecd-7640-44f3-9afc-06be5c4dff84-thumb.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/78-1748586718224-33a8eecd-7640-44f3-9afc-06be5c4dff84-thumb.jpg',3,'78-1748586718224-33a8eecd-7640-44f3-9afc-06be5c4dff84','2025-05-30 06:32:03'),(28,140,'shortform_1762418917507.mp4','140-1762418923561-a4621764-404a-46c1-8611-9f1997e4fa1a-original.mp4','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/140-1762418923561-a4621764-404a-46c1-8611-9f1997e4fa1a-original.mp4','140-1762418923561-a4621764-404a-46c1-8611-9f1997e4fa1a-compressed.mp4','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/140-1762418923561-a4621764-404a-46c1-8611-9f1997e4fa1a-compressed.mp4','140-1762418923561-a4621764-404a-46c1-8611-9f1997e4fa1a-thumb.jpg','https://trustjob-user-image.s3.ap-northeast-2.amazonaws.com/140-1762418923561-a4621764-404a-46c1-8611-9f1997e4fa1a-thumb.jpg',5,'140-1762418923561-a4621764-404a-46c1-8611-9f1997e4fa1a','2025-11-06 08:48:46');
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
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_ad` (`user_id`,`ad_type`),
  UNIQUE KEY `uniq_active_ad` (`ad_type`),
  CONSTRAINT `fk_active_ads_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=23 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_active_ads`
--

LOCK TABLES `user_active_ads` WRITE;
/*!40000 ALTER TABLE `user_active_ads` DISABLE KEYS */;
INSERT INTO `user_active_ads` VALUES (19,66,'A','2025-10-11 04:41:30.900','2025-11-10 04:41:30');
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
  `task` varchar(255) NOT NULL,
  `duration` varchar(50) NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `career_score` int DEFAULT '0',
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `fk_career_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `user_career_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=136 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_career`
--

LOCK TABLES `user_career` WRITE;
/*!40000 ALTER TABLE `user_career` DISABLE KEYS */;
INSERT INTO `user_career` VALUES (4,22,'321','32131','2000. 01. 31 ~ 2000. 02. 17','2025-02-04 08:48:01',0),(5,24,'321','3213','2000. 01. 24 ~ 2000. 02. 09','2025-02-04 09:11:04',0),(6,25,'321','3213','2000. 01. 31 ~ 2000. 02. 23','2025-02-04 09:26:45',0),(7,51,'fdsf','fdsf','2000. 01. 24 ~ 2000. 02. 09','2025-02-05 07:39:34',0),(10,52,'3213','fre','2000. 01. 24 ~ 2000. 02. 04','2025-02-06 04:48:02',0),(17,30,'11','11','2000. 01. 24 ~ 2000. 01. 28','2025-02-06 07:10:35',0),(20,54,'감컴퍼니','33','2000. 02. 15 ~ 2020. 05. 24','2025-02-06 07:10:35',0),(21,55,'카카','카카카','2000. 01. 03 ~ 2000. 01. 31','2025-02-12 08:56:06',0),(23,56,'hh','gfhg','2000. 01. 24 ~ 2000. 01. 28','2025-02-19 07:29:38',0),(30,67,'카카','ㄹㅇㄴㄹㄴㅍㅊㅌ','2000. 01. 18 ~ 2000. 02. 23','2025-04-16 01:38:52',0),(48,65,'5324432','ㅠㅍ츞ㅊ','2000. 01. 24 ~ 재직 중','2025-05-09 06:49:57',0),(96,61,'ㅠㅍ츄','ㄹㅇㄴㄹ','2000. 01. 25 ~ 재직 중','2025-05-13 09:02:51',0),(97,61,'231','fdsfsdf','2000. 01. 31 ~ 2000. 02. 09','2025-05-13 09:02:51',0),(98,61,'2321','vcxvxvx','2000. 01. 31 ~ 2000. 02. 15','2025-05-13 09:02:51',0),(99,62,'ㅍㅊㅌㅍ','ㅊㅍㅊㅌㅍ','2000. 01. 24 ~ 2000. 02. 11','2025-05-13 10:00:12',0),(100,62,'42131','fdssfdsf','2000. 01. 31 ~ 2000. 02. 17','2025-05-13 10:00:12',0),(102,73,'ㅗㅎ로호','ㅜㄹㅎㅎ루','2000. 01. 24 ~ 2000. 02. 09','2025-05-20 03:06:42',0),(103,73,'ㅡ,ㅡㅜ,','ㅜㅠ푸퓨ㅜ','2000. 01. 24 ~ 재직 중','2025-05-20 03:06:42',0),(110,74,'32131','bvcbvcb','2000. 01. 31 ~ 재직 중','2025-05-20 06:36:19',0),(111,75,'vcxv','cxvccx','2000. 01. 31 ~ 2000. 02. 08','2025-05-20 06:39:30',0),(112,75,'qwedf','vcxvcx','2000. 01. 24 ~ 2000. 02. 22','2025-05-20 06:39:30',0),(113,75,'iuouy','mnbmnb','2000. 01. 24 ~ 2000. 02. 22','2025-05-20 06:39:30',0),(118,78,'gfgdfg','vcbcvb','2000. 01. 24 ~ 2000. 02. 08','2025-06-02 03:16:09',0),(119,96,'vcxvcx','vcxvcxvcx','2000. 01. 24 ~ 재직 중','2025-07-16 08:27:18',0),(120,97,'32131','ㄹㅇㄴㄹㄴㄹ','2000. 01. 25 ~ 2000. 01. 26','2025-07-16 08:32:40',0),(121,97,'2123','ㅎㅇㅎㅇㅎㅇㄹ','2000. 01. 31 ~ 재직 중','2025-07-16 08:32:40',0),(122,100,'퓨픂ㅊ','ㅠㅍ츄츛','2000. 01. 31 ~ 2000. 02. 09','2025-07-17 07:45:45',0),(126,59,'vcxvcv','efewfw','vcxvvxvcx','2025-10-02 07:19:31',0),(128,66,'fdsfsddff','bvcbcb','2000. 02. 10 ~ 2000. 02. 16','2025-10-03 10:28:55',0),(129,136,'bvcbcb','bvcbcbvb','2000. 01. 24 ~ 재직 중','2025-10-20 07:31:46',0),(132,134,'cxvxvcx','vcxvxvx','2000. 01. 24 ~ 재직 중','2025-10-21 01:24:33',0);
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
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `user_coin_use_logs_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=23 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_coin_use_logs`
--

LOCK TABLES `user_coin_use_logs` WRITE;
/*!40000 ALTER TABLE `user_coin_use_logs` DISABLE KEYS */;
INSERT INTO `user_coin_use_logs` VALUES (5,78,'user_ad_A',200,'2025-06-27 02:09:28','A광고',1550),(6,66,'user_ad_B',150,'2025-06-27 02:22:02','B광고',1450),(7,73,'user_ad_C',150,'2025-06-27 02:56:47','C광고',1850),(8,74,'user_ad_D',150,'2025-06-27 02:59:52','D광고',1850),(9,75,'user_ad_E',150,'2025-06-27 03:00:18','E광고',1850),(10,76,'user_ad_F',150,'2025-06-27 03:00:31','F광고',1850),(11,66,'user_ad_B',200,'2025-07-01 09:25:03','B광고',1250),(12,66,'user_ad_A',200,'2025-08-05 06:05:09','A광고',1050),(13,66,'user_ad_C',150,'2025-08-05 06:05:11','C광고',900),(14,66,'user_ad_D',150,'2025-08-05 06:05:12','D광고',750),(15,66,'user_ad_E',150,'2025-08-05 06:05:13','E광고',600),(16,66,'user_ad_F',150,'2025-08-05 06:05:16','F광고',450),(17,66,'user_ad_A',200,'2025-08-05 06:34:53','A광고',250),(18,66,'user_ad_A',200,'2025-08-21 08:00:27','A광고',20050),(19,66,'user_ad_A',300,'2025-10-11 04:41:30','A광고',19750),(20,1,'user_ad_A',700,'2025-10-29 02:00:52','A광고',9300),(21,1,'user_ad_A',700,'2025-10-29 02:01:48','A광고',18600),(22,136,'user_ad_C',400,'2025-10-29 02:30:09','C광고',99600);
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
  PRIMARY KEY (`id`),
  UNIQUE KEY `order_id` (`order_id`),
  UNIQUE KEY `uk_order` (`order_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `fk_ucp_user_setnull` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `user_consumable_purchases_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_consumable_purchases`
--

LOCK TABLES `user_consumable_purchases` WRITE;
/*!40000 ALTER TABLE `user_consumable_purchases` DISABLE KEYS */;
INSERT INTO `user_consumable_purchases` VALUES (2,66,'coin_2000','2',20000,0,'2025-06-27 01:47:10',NULL),(3,78,'coin_2000','3',20000,1550,'2025-06-27 02:09:14',NULL),(4,73,'coin_2000','4',20000,1850,'2025-06-27 02:55:18',NULL),(8,74,'coin_2000','5',20000,1850,'2025-06-27 02:55:36',NULL),(9,76,'coin_2000','6',20000,1850,'2025-06-27 02:55:43',NULL),(10,75,'coin_2000','7',20000,1850,'2025-06-27 02:55:58',NULL),(11,66,'coin_admin_grant','ADMIN-GRANT-20250820074505-9657245a-7d99-11f0-b4cd-02a3e5071123',20000,19750,'2025-08-20 07:45:05','{\"by\": \"ops\", \"note\": \"manual top-up 20k\", \"type\": \"admin_grant\", \"amount\": 20000}'),(12,1,'coin_300','TEST_ORDER_USER',10000,18600,'2025-10-29 02:00:52','test_receipt'),(14,136,'coin_100k','ADMIN_1761704982',100000,99600,'2025-10-29 02:29:42','admin_add'),(15,59,'coin_100k','ADMIN_1761792331',100000,100000,'2025-10-30 02:45:31','admin_add');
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
  `level` varchar(50) NOT NULL,
  `state` varchar(50) NOT NULL,
  `school_name` varchar(100) NOT NULL,
  `duration` varchar(100) NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `user_id_unique` (`user_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `fk_edu_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `user_education_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=76 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_education`
--

LOCK TABLES `user_education` WRITE;
/*!40000 ALTER TABLE `user_education` DISABLE KEYS */;
INSERT INTO `user_education` VALUES (1,21,'대학교','자퇴','3213','2025-02-25 ~ 2025-03-19','2025-02-04 08:18:34'),(6,50,'고등학교','졸업 예정','fdf','2025-02-25 ~ 2025-03-13','2025-02-04 08:38:16'),(7,22,'대학교','자퇴','321','2025-03-04 ~ 2025-03-28','2025-02-04 08:48:01'),(8,24,'고등학교','자퇴','321','2025-02-25 ~ 2025-03-12','2025-02-04 09:11:04'),(9,25,'고등학교','자퇴','321','2025-02-25 ~ 2025-03-19','2025-02-04 09:26:45'),(10,51,'대학교','자퇴','3213','2025-02-18 ~ 2025-03-27','2025-02-05 07:39:34'),(11,52,'고등학교','자퇴','3213','2025-02-25 ~ 2025-03-20','2025-02-06 04:48:02'),(13,53,'대학교','졸업 예정','321','2025-03-04 ~ 2025-03-27','2025-02-06 05:55:39'),(14,30,'중학교','졸업 예정','321','2025-02-26 ~ 2025-03-13','2025-02-06 07:10:35'),(15,54,'대학교','졸업 예정','한성 대학교','2020-02-26 ~ 2025-03-13','2025-02-06 07:10:35'),(16,55,'대학원','자퇴','가천대','2025-02-10 ~ 2025-03-20','2025-02-12 08:56:06'),(17,56,'고등학교','자퇴','543','2025-02-25 ~ 2025-03-13','2025-02-19 07:29:38'),(18,61,'대학교','자퇴','서울대','2025-03-26 ~ 2025-04-09','2025-03-07 08:06:44'),(22,67,'대학교','자퇴','가천','2025-04-15 ~ 2025-05-15','2025-04-16 01:38:52'),(23,69,'대학교','휴학','gdfg','2025-04-29 ~ 2025-05-16','2025-04-16 07:01:56'),(25,70,'대학교','휴학','tffew','2025-04-29 ~ 2025-05-16','2025-05-09 06:21:55'),(34,62,'대학교','휴학','서울대학교','2025-04-29 ~ 2025-05-16','2025-05-13 01:59:44'),(37,74,'대학교','자퇴','23','2025-05-27 ~ 2025-06-17','2025-05-20 06:24:40'),(38,75,'고등학교','졸업 예정','fdsf','2025-05-27 ~ 2025-06-18','2025-05-20 06:39:30'),(44,76,'대학교','자퇴','r3242','2025-06-03 ~ 2025-06-24','2025-05-20 08:44:20'),(46,77,'대학교','졸업 예정','hgfh','2025-06-03 ~ 2025-06-24','2025-05-21 05:37:41'),(51,78,'대학교','자퇴','fdsfs','2025-05-20 ~ 2025-06-17','2025-05-30 06:53:29'),(52,96,'고등학교','졸업 예정','fdsf','2025-07-16 ~ 2025-08-13','2025-07-16 08:27:05'),(53,97,'대학교','졸업','서울','2025-07-29 ~ 2025-08-12','2025-07-16 08:32:20'),(54,100,'대학교','자퇴','432','2025-07-22 ~ 2025-08-06','2025-07-17 07:45:36'),(57,66,'대학교','휴학','5435234','2025-04-29 ~ 2025-05-16','2025-09-30 09:56:05'),(58,59,'대학교','졸업 예정','12345555','2025.10 ~ 2025.10','2025-10-02 06:52:31'),(60,136,'대학교','자퇴','gfdbd','2025-10-21 ~ 2025-11-20','2025-10-20 07:31:30'),(63,134,'고등학교','졸업 예정','vvcxcv','2025-10-21 ~ 2025-11-13','2025-10-21 01:24:32'),(75,140,'중학교','졸업 예정','sdsad','2025-11-19 ~ 2025-12-10','2025-11-06 08:49:22');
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
  PRIMARY KEY (`id`),
  KEY `fk_user_files_user_id` (`user_id`),
  CONSTRAINT `fk_user_files_user_id` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=33 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_files`
--

LOCK TABLES `user_files` WRITE;
/*!40000 ALTER TABLE `user_files` DISABLE KEYS */;
INSERT INTO `user_files` VALUES (1,22,'portfolio','2024년 이봉주 개인평가 .docx','22-1738660221622-5f6f94a7-cc1b-40f4-af66-f8b243f63d8b','2025-02-04 09:10:21','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/22-1738660221622-5f6f94a7-cc1b-40f4-af66-f8b243f63d8b.docx',NULL,NULL,NULL,NULL,NULL,NULL),(2,24,'portfolio','2024년 이봉주 개인평가 .docx','24-1738660285029-2b720c5e-ee2e-4aa2-88bd-54af5b275fb0','2025-02-04 09:11:25','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/24-1738660285029-2b720c5e-ee2e-4aa2-88bd-54af5b275fb0.docx',NULL,NULL,NULL,NULL,NULL,NULL),(3,24,'portfolio','2024년 이봉주 개인평가 .docx','24-1738660580921-8ef15ae4-476e-4488-a651-3192bea15cb0','2025-02-04 09:16:21','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/24-1738660580921-8ef15ae4-476e-4488-a651-3192bea15cb0.docx',NULL,NULL,NULL,NULL,NULL,NULL),(4,25,'portfolio','2024년 이봉주 개인평가 .docx','25-1738661220344-c8cb8323-76f3-4685-851f-0f301b4ffd46','2025-02-04 09:27:00','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/25-1738661220344-c8cb8323-76f3-4685-851f-0f301b4ffd46.docx',NULL,NULL,NULL,NULL,NULL,NULL),(5,25,'portfolio','2024년 이봉주 개인평가 .docx','25-1738661477726-8227f916-28fb-48dd-9107-df6ab2d06908','2025-02-04 09:31:17','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/25-1738661477726-8227f916-28fb-48dd-9107-df6ab2d06908.docx',NULL,NULL,NULL,NULL,NULL,NULL),(6,51,'portfolio','2024년 이봉주 개인평가 .docx','51-1738741208463-cf5997f6-6f53-4a4c-9237-b013abea7b88','2025-02-05 07:40:08','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/51-1738741208463-cf5997f6-6f53-4a4c-9237-b013abea7b88.docx',NULL,NULL,NULL,NULL,NULL,NULL),(7,51,'portfolio','2024년 이봉주 개인평가 .docx','51-1738741296888-6fc8123e-25b8-46a8-a18d-4a9ad3ff33b2','2025-02-05 07:41:37','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/51-1738741296888-6fc8123e-25b8-46a8-a18d-4a9ad3ff33b2.docx',NULL,NULL,NULL,NULL,NULL,NULL),(8,52,'portfolio','2024년 이봉주 개인평가 .docx','52-1738817320063-1c360870-3441-4c25-b118-4d8cbeace1bd','2025-02-06 04:48:40','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/52-1738817320063-1c360870-3441-4c25-b118-4d8cbeace1bd.docx',NULL,NULL,NULL,NULL,NULL,NULL),(9,52,'portfolio','2024년 이봉주 개인평가 .docx','52-1738817373212-908a1456-71da-40ef-959c-2c3d2b912dc3','2025-02-06 04:49:33','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/52-1738817373212-908a1456-71da-40ef-959c-2c3d2b912dc3.docx',NULL,NULL,NULL,NULL,NULL,NULL),(10,30,'portfolio','2024년 이봉주 개인평가 .docx','30-1738825878147-79a5c98f-9b63-4c07-9665-fd4b5c06a321','2025-02-06 07:11:18','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/30-1738825878147-79a5c98f-9b63-4c07-9665-fd4b5c06a321.docx',NULL,NULL,NULL,NULL,NULL,NULL),(11,30,'portfolio','2024년 이봉주 개인평가 .docx','30-1738825935535-1fd82dc2-e225-43d9-a15a-5a9346f363ad','2025-02-06 07:12:15','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/30-1738825935535-1fd82dc2-e225-43d9-a15a-5a9346f363ad.docx',NULL,NULL,NULL,NULL,NULL,NULL),(12,55,'','2024년 이봉주 개인평가 .docx','55-1739350633240-2b36cdff-29e7-41ce-b520-5dae31b7297e','2025-02-12 08:57:13','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/55-1739350633240-2b36cdff-29e7-41ce-b520-5dae31b7297e.docx',NULL,NULL,NULL,NULL,NULL,NULL),(13,55,'','2024년 이봉주 개인평가 .docx','55-1739350633356-6714accf-105a-4b53-a55b-be6010d78b1d','2025-02-12 08:57:13','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/55-1739350633356-6714accf-105a-4b53-a55b-be6010d78b1d.docx',NULL,NULL,NULL,NULL,NULL,NULL),(14,55,'portfolio','2024년 이봉주 개인평가 .docx','55-1739350633460-0dc82643-6847-4043-b4d1-0e71ecd914b3','2025-02-12 08:57:13','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/55-1739350633460-0dc82643-6847-4043-b4d1-0e71ecd914b3.docx',NULL,NULL,NULL,NULL,NULL,NULL),(15,56,'portfolio','2024년 이봉주 개인평가 .docx','56-1739950248912-4952b036-49d9-4341-8b1f-d4d800577934','2025-02-19 07:30:48','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/56-1739950248912-4952b036-49d9-4341-8b1f-d4d800577934.docx',NULL,NULL,NULL,NULL,NULL,NULL),(16,56,'portfolio','2024년 이봉주 개인평가 .docx','56-1739950255858-d0406480-3879-471e-9302-b0769fa19a30','2025-02-19 07:30:55','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/56-1739950255858-d0406480-3879-471e-9302-b0769fa19a30.docx',NULL,NULL,NULL,NULL,NULL,NULL),(17,62,'','2024년 이봉주 개인평가 .docx','62-1742882840281-448ca4ff-360c-4422-a99e-bff28bb3bbfa','2025-03-25 06:07:20','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/62-1742882840281-448ca4ff-360c-4422-a99e-bff28bb3bbfa.docx',NULL,NULL,NULL,NULL,NULL,NULL),(18,62,'portfolio','2024년 평가 시행 안내(전체크루).pdf','62-1742882840647-4491953a-2198-49b7-abc1-8d2a5bc8edfa','2025-03-25 06:07:20','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/62-1742882840647-4491953a-2198-49b7-abc1-8d2a5bc8edfa.pdf',NULL,NULL,NULL,NULL,NULL,NULL),(19,66,'','image_picker_BF254423-EDF5-483B-9BCA-5EEAA1BFC951-7105-00005851B1420E7F.jpg','66-1744188059850-ad2fb258-41fd-4771-b3e1-ccff2c61116b','2025-04-09 08:41:00','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/66-1744188059850-ad2fb258-41fd-4771-b3e1-ccff2c61116b.jpg','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/66-1744188059850-ad2fb258-41fd-4771-b3e1-ccff2c61116b-compressed.jpeg',NULL,NULL,NULL,NULL,NULL),(20,67,'','image_picker_AACE400A-BBEA-4259-B5E1-33404F96CA13-93469-00009E55CEE2E4BE.jpg','67-1744767533274-97986427-25e0-47b4-b03d-21878aa44a00','2025-04-16 01:38:53','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/67-1744767533274-97986427-25e0-47b4-b03d-21878aa44a00.jpg','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/67-1744767533274-97986427-25e0-47b4-b03d-21878aa44a00-compressed.jpeg',NULL,NULL,NULL,NULL,NULL),(21,69,'','image_picker_8753D62D-064C-4216-BF02-95789AB7467F-30340-0000AFF683E01A22.jpg','69-1744786919951-cdd74b5a-f5b9-4279-8c5c-97cdfa76dd0e','2025-04-16 07:02:00','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/69-1744786919951-cdd74b5a-f5b9-4279-8c5c-97cdfa76dd0e.jpg','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/69-1744786919951-cdd74b5a-f5b9-4279-8c5c-97cdfa76dd0e-compressed.jpeg',NULL,NULL,NULL,NULL,NULL),(22,78,'','image_picker_3079C211-E94C-40F5-8B30-D91A9469E6C8-74259-00052608EB50E346.jpg','78-1748833290164-e743805d-2fd0-47e0-9317-9eb4f675c853','2025-06-02 03:01:30','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/78-1748833290164-e743805d-2fd0-47e0-9317-9eb4f675c853.jpg','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/78-1748833290164-e743805d-2fd0-47e0-9317-9eb4f675c853-compressed.jpeg',NULL,NULL,NULL,NULL,NULL),(23,78,'','image_picker_B4FF0F21-6112-43BB-A67D-1A4FEFFED110-74259-000526D4CBA60818.jpg','78-1748834168682-3bcf8d2d-8582-471a-adb3-389b3fd8dafd','2025-06-02 03:16:08','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/78-1748834168682-3bcf8d2d-8582-471a-adb3-389b3fd8dafd.jpg','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/78-1748834168682-3bcf8d2d-8582-471a-adb3-389b3fd8dafd-compressed.jpeg',NULL,NULL,NULL,NULL,NULL),(24,78,'portfolio','2024년 이봉주 개인평가 .docx','78-1748834168962-354fa8cb-bff3-4629-afeb-d9b790efe7cb','2025-06-02 03:16:09','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/78-1748834168962-354fa8cb-bff3-4629-afeb-d9b790efe7cb.docx',NULL,NULL,NULL,NULL,NULL,NULL),(25,131,'','image_picker_C98D3E90-D5F9-4224-BBFB-6C09E1214203-63500-0001E74A24F3067C.jpg','131-1757316929713-8ea66cd5-2562-4b6e-89c5-6da7aa3fecaa','2025-09-08 07:35:29','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/131-1757316929713-8ea66cd5-2562-4b6e-89c5-6da7aa3fecaa.jpg','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/131-1757316929713-8ea66cd5-2562-4b6e-89c5-6da7aa3fecaa-compressed.jpeg',NULL,NULL,NULL,NULL,NULL),(32,140,'certificate','image_picker_3BFF4491-A9DF-4CFF-AF4B-DEBC4D6D92A8-77686-000710DC00C1F20D.jpg','140-1762418970711-81905b5d-c85e-4e6a-9e5c-eb61a0b2578d','2025-11-06 08:49:30','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/140-1762418970711-81905b5d-c85e-4e6a-9e5c-eb61a0b2578d.jpg','https://trustjob-user-file.s3.ap-northeast-2.amazonaws.com/140-1762418970711-81905b5d-c85e-4e6a-9e5c-eb61a0b2578d-compressed.jpeg',NULL,NULL,NULL,NULL,NULL);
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
  `self_intro` text,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `height` varchar(50) DEFAULT NULL,
  `body` varchar(50) DEFAULT NULL,
  `face` varchar(50) DEFAULT NULL,
  `self_intro2` text,
  `self_intro3` text,
  `smoke` text,
  `drunk` text,
  `religion` text,
  `specialty` text,
  PRIMARY KEY (`id`),
  UNIQUE KEY `user_id_unique` (`user_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `user_keywords_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=51 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_keywords`
--

LOCK TABLES `user_keywords` WRITE;
/*!40000 ALTER TABLE `user_keywords` DISABLE KEYS */;
INSERT INTO `user_keywords` VALUES (1,22,'','E: 외향,S: 감각,T: 사고,J: 판단','사고적인,센치한,논리적인','','2025-02-04 08:48:17','172','슬림탄탄','귀여운',NULL,NULL,'비흡연','안 마셔요','무교','팀워크/협업'),(2,24,'','I: 내향,N: 직관,T: 사고,P: 인식','사고적인,센치한,논리적인','32131','2025-02-04 09:11:19','184','슬림한','청순한',NULL,NULL,'비흡연','즐기는 편','무교','문제 해결 능력'),(3,25,'','E: 외향,S: 감각,T: 사고,J: 판단','사고적인,센치한','','2025-02-04 09:26:52','173','슬림탄탄','귀여운',NULL,NULL,'전자담배','가끔 마셔요','천주교','문제 해결 능력'),(4,21,'','E: 외향,N: 직관,F: 감정,P: 인식','사고적인','','2025-02-04 15:03:59','164','보통','청순한',NULL,NULL,'금연중','즐기는 편','무교','문제 해결 능력'),(7,51,'개발,데이터 분석','E: 외향,S: 감각,T: 사고,J: 판단','사고적인','fdsfds','2025-02-05 07:40:02','152','슬림탄탄','섹시한',NULL,NULL,'전자담배','가끔 마셔요','무교','문제 해결 능력'),(8,52,'개발,데이터 분석','E: 외향,N: 직관,T: 사고,J: 판단','사고적인','gfgfdg','2025-02-06 04:48:34','159','슬림한','섹시한',NULL,NULL,'비흡연','즐기는 편','기독교','커뮤니케이션 능력'),(9,53,'개발,데이터 분석','I: 내향,S: 감각,F: 감정,J: 판단','사고적인,센치한,논리적인','hfdgdf','2025-02-06 05:56:08','188','보통','섹시한',NULL,NULL,'비흡연','안 마셔요','무교','문제 해결 능력'),(10,30,'개발','I: 내향,N: 직관,T: 사고,J: 판단','사고적인','11','2025-02-06 07:11:12','150','슬림탄탄','섹시한',NULL,NULL,'금연중','즐기는 편','무교','커뮤니케이션 능력'),(11,54,'개발,데이터 분석','I: 내향,N: 직관,T: 사고,P: 인식','사고적인','안녕하세요 저는 어렸을 적부터 강인함을 몸에 두루두루 두루치기요','2025-02-06 07:11:12','159','보통','섹시한',NULL,NULL,'비흡연','가끔 마셔요','무교','커뮤니케이션 능력'),(12,55,'개발,데이터 분석,보안','E: 외향,S: 감각,F: 감정,J: 판단','사고적인,센치한,논리적인','서비스 직군을 좋아하고 일을 열심히 하고 돈이 필요 없습니다.','2025-02-12 08:57:05','153','보통','섹시한',NULL,NULL,'금연중','가끔 마셔요','기독교','팀워크/협업'),(13,56,'개발,데이터 분석,보안','I: 내향,N: 직관,F: 감정,P: 인식','사고적인','나는 자랑스러운 태극기 앞에','2025-02-19 07:30:34','183','슬림한','귀여운',NULL,NULL,'전자담배','즐기는 편','기독교','커뮤니케이션 능력'),(14,61,'개발,보안','I: 내향,N: 직관,T: 사고,P: 인식','사고적인,센치한','ㅠㅍ츞ㅊfdsfsfsf','2025-03-07 08:07:21','180','보통','귀여운',NULL,NULL,'비흡연','안 마셔요','기독교','커뮤니케이션 능력'),(16,62,'제조/엔지니어,금융/회계,예술/미디어','E: 외향,N: 직관,T: 사고,P: 인식','사고적인,센치한','bad','2025-03-25 06:07:20','164','슬림탄탄','섹시한','fewfewf','1321321','비흡연','가끔 마셔요','무교','커뮤니케이션 능력'),(17,65,'개발,데이터 분석','I: 내향,N: 직관,F: 감정,J: 판단','사고적인','','2025-03-27 09:37:20','168','슬림탄탄','귀여운',NULL,NULL,'전자담배','즐기는 편','무교','커뮤니케이션 능력'),(18,66,'서비스업,관광/항공','S: 감각,F: 감정,P: 인식,T: 사고','현실적인,리더형,꼼꼼한','vcxvcxv','2025-04-09 08:40:59','','','','efewfew','cxvcxvcxnmtjytjtnt','흡연','금주','종교 없음','리더십,프레젠테이션/발표'),(19,67,'개발,데이터 분석,보안','E: 외향,N: 직관,F: 감정,P: 인식','사고적인,센치한,논리적인','ㅓ리아너링너ㅣ랑너ㅏㅣ러ㅣㅇ나ㅓㅍㅇㄴ몊ㄷ려ㅑㅐㅕㅜ랴ㅐㅁ푸ㅕㅐ갸ㅕ매ㅑ려ㅑㅐㅁㄴ러ㅏㅇㄴ러ㅏㅇ놔렁노머ㅏ로ㅓㅏ푸ㅠㅊ트퓨ㅜㅏㅊㅌ푸ㅠㅏㅓㅊ토퍜노라ㅕ팰ㄷ쟈ㅕㅕㄹ퍄ㅐㄷㅁ주ㅕ랴ㅐㅇ노ㅓㅏ로어ㅏㅁㄴ롸ㅓ','2025-04-16 01:38:53','181','보통','귀여운',NULL,NULL,'비흡연','가끔 마셔요','무교','문제 해결 능력'),(20,68,'','E: 외향,N: 직관,T: 사고,P: 인식','사고적인,센치한,논리적인','','2025-04-16 04:57:10','157','슬림탄탄','귀여운',NULL,NULL,'금연중','가끔 마셔요','무교','문제 해결 능력'),(24,69,'개발,보안','E: 외향,N: 직관,F: 감정,J: 판단','사고적인,센치한,논리적인','bvcbcbcvb','2025-04-16 07:01:59','175','슬림탄탄','귀여운',NULL,NULL,'전자담배','즐기는 편','천주교','팀워크/협업'),(26,28,'','I: 내향,N: 직관,T: 사고,P: 인식','사고적인,센치한','','2025-05-13 07:05:40','170','슬림탄탄','귀여운',NULL,NULL,'비흡연','즐기는 편','무교','팀워크/협업'),(28,73,'PR,홍보','E: 외향,S: 감각,T: 사고,J: 판단','사고적인,센치한','retre','2025-05-19 08:39:56','178','보통','귀여운','nbn','hgfhfg','전자담배','가끔 마셔요','천주교','문제 해결 능력'),(33,74,'','I: 내향,N: 직관,T: 사고,P: 인식','사고적인,센치한','','2025-05-20 05:34:14','188','보통','청순한','','','비흡연','가끔 마셔요','기독교','커뮤니케이션 능력'),(34,75,'데이터 분석','I: 내향,S: 감각,T: 사고,P: 인식','사고적인,센치한','trrt','2025-05-20 06:39:31','174','슬림탄탄','섹시한','hgfhg','yty','전자담배','즐기는 편','천주교','문제 해결 능력'),(35,76,'','E: 외향,N: 직관,F: 감정,J: 판단','사고적인,센치한','','2025-05-20 08:21:38','158','슬림탄탄','청순한','','','비흡연','안 마셔요','천주교','문제 해결 능력'),(36,59,'예술/미디어','S: 감각,P: 인식,I: 내향,J: 판단','센스있는,낙천적인,리더형','fdsfdsf','2025-05-21 05:32:41','161','보통','귀여운','wdwq','vcxvxv','비흡연','즐기는 편','종교 있음','팀워크/협업,커뮤니케이션'),(37,77,'','E: 외향,N: 직관,T: 사고,J: 판단','사고적인,센치한,논리적인','','2025-05-21 05:37:42','180','슬림탄탄','귀여운','','','금연중','가끔 마셔요','무교','팀워크/협업'),(39,63,'법률/정책','E: 외향,S: 감각,T: 사고,P: 인식','사고적인,센치한,논리적인','','2025-06-18 09:56:31','184','슬림한','섹시한','','','전자담배','즐기는 편','천주교','커뮤니케이션 능력'),(41,97,'서비스업','S: 감각,F: 감정,P: 인식,T: 사고','신중한,센스있는,성실한','ㅎㅇㄹㅎㅇㅎ','2025-07-16 08:33:01','170','슬림탄탄','카리스마 있는','ㄷㄱㅈㄱㅈ','휴ㅠㅍ츛','금연중','가끔 마셔요','기독교','빠른 학습 능력,엑셀·문서 작성'),(42,100,'데이터 분석,제조/엔지니어,예술/미디어','I: 내향,S: 감각,F: 감정,J: 판단','꼼꼼한,낙천적인,센스있는','나는 훌륭한 요리사','2025-07-17 07:46:10','185','어꺠넓은','러블리한','정말로 훌륭한 요리사','날 뽑아라','전자담배','가끔 마셔요','천주교','문제 해결 능력,리더십,프레젠테이션/발표'),(45,136,'서비스업','S: 감각,F: 감정,P: 인식,T: 사고','현실적인','kjhk','2025-10-20 07:32:29',NULL,NULL,NULL,',he,h,j',',man,nm,',NULL,NULL,NULL,NULL),(46,134,'서비스업','S: 감각,F: 감정,P: 인식,T: 사고','현실적인','ㄹㅇㄴㄹㅇㄴㄹㅇㄴㄹㅇㄴㄹㅇㄴ','2025-10-21 00:43:27',NULL,NULL,NULL,'ㅠㅍ츞츞ㅊ','ㅍㅇㅍㅇㄴㅍㅇㄴㅍㅇㄴ','비흡연','가끔 마셔요','기독교','문제 해결 능력,프레젠테이션/발표,마케팅 감각'),(49,139,NULL,NULL,NULL,'','2025-11-05 12:59:03',NULL,NULL,NULL,'','',NULL,NULL,NULL,NULL),(50,140,'서비스업','E: 외향,F: 감정,P: 인식,N: 직관','현실적인,센스있는,리더형','vcvxv','2025-11-06 07:09:33',NULL,NULL,NULL,'ewfew','cxvcx','전자담배','가끔 마셔요','천주교','리더십,프레젠테이션/발표,통계 해석');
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
) ENGINE=InnoDB AUTO_INCREMENT=141 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `users`
--

LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
INSERT INTO `users` VALUES (1,'strike123','1234','fe',0,2,'1989-08-20','01051601170','부산 사상구 장인로77번길 120','101-1200','2024-12-03 06:17:02',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,4),(2,'str','1234','ㅎㄹㅇ',1,3,'1989-08-20','01043266213','fd','fds','2024-12-03 09:56:51',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(3,'strike123','qwer1234','이장호',1,4,'1989-08-20','01061527555','부산 사상구 장인로77번길 120','11-203','2024-12-04 02:29:39',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(4,'123','321','aa',0,0,'1989-08-20','01077839141','fd','fd','2024-12-04 03:06:47',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(5,'111','123','dsa',0,2,'1989-08-20','01004613043','321','321','2024-12-04 03:09:30',NULL,NULL,0,1,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(6,'aa','1234','aa',1,3,'1989-08-20','01089547795','321','321','2024-12-04 05:40:34',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(7,'sakura1004','1234','이장호',1,4,'1985-05-15','01033899848','부산 사상구 장인로77번길 120','123-1','2024-12-11 01:54:43',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(8,'1122','123','12',0,0,'1999-08-20','01000855861','부산 사상구 장인로77번길 120','11','2024-12-12 07:51:21',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(10,'asd','123','123',1,3,'1987-05-21','01002579765','부산 사상구 장인로77번길 120','123','2024-12-12 07:55:00',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(11,'1111','123','123',1,4,'1989-08-20','01010331244','부산 사상구 장인로77번길 120','321','2024-12-17 02:44:41',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,3),(12,'1122','123','fdf',0,0,'1989-08-20','01043916929','부산 사상구 장인로77번길 120','123-1','2024-12-18 06:21:19',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(13,'1234','11','123',0,2,'1989-08-20','01088590917','부산 사상구 장인로77번길 120','321','2024-12-18 08:01:49',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(14,'qwer','123','이장호',1,3,'1989-08-20','01011203803','부산 사상구 장인로77번길 120','321','2024-12-26 06:44:28',NULL,NULL,3,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(15,'mnb','123','wdq',1,4,'1985-02-12','01090246265','경기 성남시 분당구 판교역로 4','4-101','2024-12-26 07:06:04',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(16,'jhg','123','123',0,0,'1978-08-20','01017619922','부산 사상구 장인로77번길 120','321','2024-12-27 02:32:02',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(17,'asd','123','dqwq',0,2,'1989-08-20','01017360816','부산 사상구 장인로77번길 120','321','2024-12-27 02:46:58',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,2),(18,'111','123','dsa',1,3,'1859-02-05','01033944318','부산 사상구 장인로77번길 120','321','2024-12-27 02:55:38',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(19,'advv','123','123',1,4,'1989-08-20','01017639148','부산 사상구 장인로77번길 120','123','2024-12-27 05:12:05',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(20,'12','12','1321',0,0,'1989-08-20','01086362788','421','211','2025-01-07 05:31:57',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,3),(21,'11','11','11',0,2,'1989-08-20','01078896499','11','11','2025-01-07 05:35:12',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(22,'22','22','22',1,3,'1987-02-02','01035394137','321','12','2025-01-07 05:39:56',NULL,NULL,1,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(23,'22','22','22',1,4,'1987-02-02','01040281191','321','12','2025-01-07 05:40:01',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(24,'33','33','33',0,0,'1999-09-09','01095223545','121','21','2025-01-07 05:42:53',NULL,NULL,1,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,2),(25,'44','44','44',0,2,'1999-09-09','01055274157','11','123','2025-01-07 05:46:11',NULL,NULL,1,1,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(26,'55','55','55',1,3,'1989-08-20','01090700155','11','11','2025-01-07 05:48:20',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(27,'55','55','55',1,4,'1989-08-20','01087678305','11','11','2025-01-07 05:48:24',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,2),(28,'77','77','77',0,0,'1989-08-20','01066291064','321','321','2025-01-07 05:51:10',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(29,'77','77','77',0,2,'1989-08-20','01068420410','321','321','2025-01-07 05:53:56',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,3),(30,'88','88','88',1,3,'1989-08-20','01043228863','321','121','2025-01-07 05:57:28',NULL,NULL,3,1,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(31,'11','11','11',1,4,'1999-08-08','01010883087','321','21','2025-01-07 06:00:03',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(32,'12','12','12',0,0,'1989-08-20','01024728848','7657865757','76575','2025-01-07 06:02:14',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,3),(33,'11','11','11',0,2,'1989-08-08','01090994985','343','3212','2025-01-07 06:13:16',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,2),(34,'qaz','123','',1,3,'0000-00-00','01080788386','서울 종로구 종로 1',NULL,'2025-01-07 06:15:05',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(35,'12','12','12',1,4,'1989-08-25','01030956975','321','121','2025-01-07 06:45:51',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,2),(36,'123','12','12',0,0,'1915-05-02','01012419724','321','321','2025-01-07 07:43:42',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(37,'432','11','13213',0,2,'1989-08-20','01069227695','부산 사상구 장인로77번길 120','321','2025-01-13 09:48:17',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(38,'111','111','111',1,3,'1989-08-20','01008879308','서울 성동구 난계로 67','321','2025-01-21 01:52:08',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,3),(39,'0000','123','123',1,4,'1989-08-20','01036713459','서울 성동구 난계로 67','321','2025-02-04 02:26:07',NULL,NULL,3,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(40,'aas','123','123',0,0,'1989-08-20','01056929376','321','321','2025-02-04 03:17:21',NULL,NULL,2,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,2),(41,'qwer','123','123',0,2,'1989-08-20','01074506506','321','321','2025-02-04 05:30:43',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,3),(42,'zz','123','123',1,3,'1989-08-20','01001744406','42313','3213','2025-02-04 05:33:29',NULL,NULL,3,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(43,'q1','123','123',1,4,'1989-08-20','01085202515','321','123','2025-02-04 06:21:42',NULL,NULL,1,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(44,'a1','123','123',0,0,'1989-08-20','01020779358','321','321','2025-02-04 06:29:31',NULL,NULL,1,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(45,'b1','123','123',0,2,'1989-08-20','01048289252','321','123','2025-02-04 06:35:15',NULL,NULL,3,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(46,'z1','123','123',1,3,'1989-08-20','01079108190','321','12','2025-02-04 06:58:17',NULL,NULL,3,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(47,'s1','123','123',1,4,'1989-08-20','01050673198','321','21','2025-02-04 07:05:09',NULL,NULL,3,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(48,'d1','123','123',0,0,'1989-08-20','01016041423','321','321','2025-02-04 07:11:41',NULL,NULL,3,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(49,'e1','123','123',0,2,'1989-08-20','01028187525','321','121','2025-02-04 07:52:00',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,2),(50,'bb','123','123',1,3,'1989-08-20','01092813359','321','2131','2025-02-04 08:37:52',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(51,'tt','123','123',1,4,'1989-08-20','01079504223','321','321','2025-02-05 07:39:04',NULL,NULL,3,1,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,6),(52,'aad','123','123',0,0,'1989-08-20','01019081044','3213','4213','2025-02-06 04:47:34',NULL,NULL,3,1,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(53,'nn','123','123',0,2,'1989-08-20','01056892554','321','321','2025-02-06 05:55:07',NULL,NULL,3,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,2),(54,'test','123','백두팔',1,3,'1989-08-20','01027219639','서울 금천구 독산로 24','52-3','2025-02-06 05:55:07',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(55,'zxc','11','이장호',1,4,'1989-08-20','01065420538','경기 성남시 분당구 대왕판교로606번길 45','20-1','2025-02-12 08:54:52',NULL,NULL,3,1,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,2),(56,'vv','123','123',0,0,'1989-08-20','01045443777','서울 용산구 양녕로 446','321','2025-02-19 07:28:54',NULL,NULL,3,1,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,3),(57,'go','123','123',0,2,'1989-08-20','01030957276','대전 유성구 라온1길 61','321','2025-03-06 09:14:36',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(58,'ty','123','ty',1,3,'1989-08-20','01018455053','서울 용산구 양녕로 442','421','2025-03-06 09:21:13',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(59,'as','$2b$10$gk57YLLzWSUTOIT16ePEIOuAnXRyDX1eAuU5y.d83zNa2SIqdcDMG','as',1,4,'1989-08-20','01099403437','경북 김천시 공단1길 83-16','76','2025-03-06 09:54:35',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,17),(60,'123','123','123',0,0,'1989-08-20','01041652033','ㅎㄹ','ㅎㄹㅇ','2025-03-07 06:23:35',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(61,'001','$2b$10$zZ1IaVpk3tn/M4fSYtCtHOKOP.SsR3FJQUsOa.G9Pv4TCcqVu/am.','박영준',0,2,'1989-08-20','01010049858','5435','54353','2025-03-07 08:05:49',NULL,NULL,1,0,NULL,'strike8522@gmail.com',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'corp000000029',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,5),(62,'456','$2b$10$.SprcmU7C7VIkvNw/wG0/OqvGHAc/yDMKTm/v1wrtJmOk5mWf5gVG','신유민',1,1,'1989-08-20','01025293192','retg','gregre','2025-03-25 05:21:32',NULL,NULL,2,1,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'corp000000029',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,9),(63,'4324','123','강감찬',1,4,'0000-00-00','01096316390','32424','532532','2025-03-26 07:09:57',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,'4324',NULL,NULL,NULL,'corp000000029',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(65,'poi','123','진병천',0,2,'2019-08-20','01005702378','서울 강남구 테헤란로 440','13','2025-03-27 09:35:58',NULL,NULL,1,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'corp000000029',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,7),(66,'fgg','123','gfdg',2,1,'1989-08-20','01039562725','서울 강남구 테헤란로 517','4','2025-04-09 08:38:23',NULL,NULL,2,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,28),(67,'zxcv','123','이장호',1,1,'1989-08-20','01080706493','서울 강남구 테헤란로 517','3','2025-04-16 01:36:30',NULL,NULL,3,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,4),(68,'bnm','123','dwssdv',2,1,'1987-02-05','01084844293','서울 강남구 언주로 517','3','2025-04-16 04:08:30',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,6),(69,'lkj','123','213',2,1,'1988-02-05','01082101990','fdgfd','gfdg','2025-04-16 05:13:11',NULL,NULL,1,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,3),(70,'fgh','123','fkdk',1,1,'1989-08-20','01055977075','gugu','chvu','2025-05-09 03:26:15',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(71,'test33','1234','asdaqw',1,1,'0000-00-00','01033579406','asdasd','asdasd','2025-05-12 08:17:36',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(72,'002','1234','fqweqa',1,1,'1111-11-11','01099965812','12312312','123123','2025-05-12 08:19:38',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(73,'za','123','이주빈',2,1,'1989-08-20','01099090845','경기 성남시 분당구 판교역로2번길 1','321','2025-05-19 07:23:37',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(74,'zx','123','이주빈1',2,1,'1989-08-20','01095556790','경기 성남시 분당구 판교역로 4','432555','2025-05-20 03:08:11','2025-08-21 06:16:51',NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,1,0),(75,'zq','123','이주빈3',2,1,'1989-08-20','01080511421','경기 성남시 분당구 판교역로 6-2','321','2025-05-20 06:37:50',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,3),(76,'aq','123','이주빈4',2,1,'1989-08-20','01015886737','경기 성남시 분당구 판교역로 6-2','442','2025-05-20 08:20:55',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(77,'as1','123','이주주',2,1,'1989-08-20','01037899425','경기 성남시 분당구 판교역로 6','54','2025-05-21 05:32:13',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,1,6),(78,'ds','123','dasw',0,3,'1989-08-20','01041836919','경기 성남시 분당구 판교역로 6','321','2025-05-27 07:34:23',NULL,NULL,2,1,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,24),(94,'421123','','이장호',0,0,'1989-08-20','01095486322','판교역로','42121','2025-07-16 07:41:51',NULL,NULL,0,0,NULL,'421123',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,2),(95,'421321','','이장호',1,1,'0000-00-00','01051920857','판교역로','321','2025-07-16 07:47:00',NULL,NULL,0,0,NULL,'421321',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(96,'kakao_4351780624','','이장호',0,0,'0000-00-00','01073145323','fdsf','fdsf','2025-07-16 08:26:01',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'4351780624','이장호',NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(97,'strike8522@gmail.com','','이장호',1,0,'1989-08-20','01009964047','jhgj','jghjg','2025-07-16 08:31:50',NULL,NULL,0,0,NULL,'strike8522@gmail.com',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,4),(100,'naver_j2qNGRgLHWz2jYytb-uBD_x-x2QBmyIgGV4wPUFYtUw','','이장호',NULL,NULL,'0000-00-00','01030384270',NULL,NULL,'2025-07-17 07:39:46',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'j2qNGRgLHWz2jYytb-uBD_x-x2QBmyIgGV4wPUFYtUw',NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(101,'aaawqa','@@as524624','asdasd',0,0,'2000-01-01','01022029213','경기 성남시 분당구 대왕판교로606번길 45','asdasd','2025-08-08 05:41:19',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-08 14:37:38','2025-08-08 05:37:56','SKT',0,0),(108,'ksj5158','@@as524624','kwonsangju',0,0,'1994-06-03','01018993260','경기 광명시 서원로 41','307','2025-08-08 05:42:51',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-08 14:41:42','2025-08-08 05:42:06','SKT',0,2),(114,'fuckuou','@@as524624','aawqd',0,0,'2000-01-01','01028878662','경남 창녕군 남지읍 창날길 3','asdqa','2025-08-08 06:01:14',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-08 15:00:30','2025-08-08 06:00:48','SKT',0,2),(115,'asasddq','@@as524624','asdasd',0,0,'2000-01-01','01087413532','전남 순천시 낙안면 창녕길 9','aasdq','2025-08-08 06:05:00',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-08 15:03:48','2025-08-08 06:04:41','SKT 알뜰폰',0,1),(116,'asasddq','@@as524624','asdasd',0,0,'2000-01-01','01050431681','전남 순천시 낙안면 창녕길 9','aasdq','2025-08-08 06:07:44',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-08 15:03:48','2025-08-08 06:04:41','SKT 알뜰폰',0,2),(117,'aaqqqw','@@as524624','asdasd',0,0,'2000-01-01','01089917812','경기 성남시 분당구 판교역로10번길 3-1','11123','2025-08-08 06:19:58',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-08 15:19:23','2025-08-08 06:19:37','SKT',0,0),(118,'aasdqc','@@as524624','asdasda',0,0,'2000-01-01','01098294021','경기 성남시 분당구 판교역로 6','aasdqd','2025-08-08 06:22:46',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-08 15:21:22','2025-08-08 06:21:37','SKT',0,1),(119,'aasdqc','@@as524624','asdasda',0,0,'2000-01-01','01021716670','경기 성남시 분당구 판교역로 6','aasdqd','2025-08-08 06:23:40',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-08 15:21:22','2025-08-08 06:21:37','SKT',0,0),(120,'cqwasd','@@as524624','asdasd',0,0,'2000-01-01','01013701291','대전 동구 판교1길 3','aasd1','2025-08-13 03:15:00',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-13 12:14:01','2025-08-13 03:14:29','SKT',0,1),(123,'qqqqqq','@@as524624','aasdwq',0,0,'2000-01-01','01003356450','부산 해운대구 APEC로 17','asdw','2025-08-13 05:58:37',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-13 14:57:51','2025-08-13 05:58:12','SKT',0,1),(124,'asdasd','@@as524624','qqqasdqs',0,0,'2000-01-01','01075678382','부산 해운대구 APEC로 17','aaa','2025-08-13 05:59:30',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-13 14:58:53','2025-08-13 05:59:09','SKT',0,1),(125,'asdasdd','@@as524624','qqqasdq',0,0,'0000-00-00','01068322561','부산 해운대구 APEC로 17','aasda','2025-08-13 06:17:49',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-13 14:58:53','2025-08-13 06:17:05','',0,0),(126,'asdasdd','@@as524624','qqqasdq',0,0,'0000-00-00','01014577664','부산 해운대구 APEC로 17','aaaaa','2025-08-13 06:19:33',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-13 14:58:53','2025-08-13 06:19:01','',0,1),(127,'asdasdq','@@as524624','',0,0,'0000-00-00','01067920639','부산 해운대구 APEC로 17','aaaa','2025-08-13 06:32:31',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-13 15:31:23','2025-08-13 06:32:12','',0,4),(128,'awdsasd','@@as524624','',0,0,'0000-00-00','01095870206','울산 중구 만남의거리 1','11123','2025-08-20 05:38:16',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-08-20 14:36:33','2025-08-20 05:37:56','',0,0),(131,'321','','ㄹㅇㄴ',0,0,'1989-08-20','01075589119','543','12321','2025-09-05 06:02:30',NULL,NULL,1,0,NULL,NULL,NULL,NULL,NULL,'000730.2085edc3b6f64e3a8e1c256ae99f2de6.0152','321',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,1),(134,'kakao_4493382522','','이장호',1,1,'1990-01-09','','경기 성남시 분당구 판교역로 4','212','2025-10-17 06:59:15',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'4493382522','이장호',NULL,NULL,NULL,NULL,NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,0),(136,'naver_Ci2pzRmA4xtQ9hrHy6ouZ1zMX0JXvH1shxM19c0Sqvw','','이장호',1,1,'1990-01-22','','경기 성남시 분당구 판교역로 4','3212','2025-10-20 07:29:36',NULL,NULL,0,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Ci2pzRmA4xtQ9hrHy6ouZ1zMX0JXvH1shxM19c0Sqvw',NULL,NULL,NULL,0,0,0,0,NULL,NULL,NULL,0,18),(139,'strike8522','$2b$10$a.kxWZm2Ojc9GFnmpBvvz.a9MBGXoQpwPS1mIPnaiGKo2eVU7OsqW','이장호',0,0,'0000-00-00','01048245325','경기 성남시 분당구 판교역로2번길 1','321','2025-11-05 13:49:00',NULL,NULL,3,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-11-05 13:33:18','2025-11-05 13:48:33','',0,0),(140,'add123','$2b$10$YwWgFhc5Ef4IElhymxfDfOx8IV7jNLj12Zohk9Waqs0I9NirGrC86','이장호',0,0,'2000-01-01','01032128229','경기 성남시 분당구 대왕판교로606번길 45','321','2025-11-06 15:11:04',NULL,NULL,1,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,1,1,1,'2025-11-06 15:10:16','2025-11-06 15:10:42','SKT',0,1);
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
INSERT INTO `work_status` VALUES (1,61,29,'퇴사','2025-03-01','2025-04-30',NULL,'2025-07-08 06:14:13','10:00:00','07:00:00','일반',0),(2,62,29,'재직','2024-01-01','2024-04-30',NULL,'2025-04-24 02:24:41','10:00:00','19:00:00','관리자',0),(3,63,29,'재직','2025-04-01','2025-04-30','2024-02-28','2025-04-23 03:07:46','07:00:00','05:00:00','일반',0),(5,65,29,'재직','2023-12-01','2024-05-31',NULL,'2025-05-20 15:47:32','10:00:00','07:00:00','관리자',0);
/*!40000 ALTER TABLE `work_status` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Dumping routines for database 'trustjob_db'
--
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

-- Dump completed on 2025-11-09 18:52:14
