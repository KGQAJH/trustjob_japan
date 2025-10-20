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
-- Table structure for table `job_match_chat`
--

DROP TABLE IF EXISTS `job_match_chat`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `job_match_chat` (
  `match_id` bigint unsigned NOT NULL,
  `chat_room_id` bigint NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`match_id`),
  CONSTRAINT `fk_jmc_match` FOREIGN KEY (`match_id`) REFERENCES `job_match` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_match_chat`
--

LOCK TABLES `job_match_chat` WRITE;
/*!40000 ALTER TABLE `job_match_chat` DISABLE KEYS */;
/*!40000 ALTER TABLE `job_match_chat` ENABLE KEYS */;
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
) ENGINE=InnoDB AUTO_INCREMENT=31 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_post`
--

LOCK TABLES `job_post` WRITE;
/*!40000 ALTER TABLE `job_post` DISABLE KEYS */;
INSERT INTO `job_post` VALUES (1,'corp',29,NULL,'short_term','서빙 단기 알바 구합니다','점심/저녁 피크타임 서빙 보조 인원 모집',NULL,'서울 강남구 테헤란로 440',NULL,NULL,12000,'hour','KRW','2025-10-20 10:00:00.000','2025-10-20 22:00:00.000',2,2,'open',NULL,'2025-10-13 09:49:00.205','2025-10-16 06:50:06.959',NULL,NULL),(2,'user',NULL,62,'freelancer','포토/영상 프리랜서 작업 가능합니다','행사 스냅/홍보 영상 촬영 편집 가능',NULL,'서울 종로구 종로 1',NULL,NULL,200000,'day','KRW','2025-10-25 09:00:00.000','2025-10-25 18:00:00.000',1,0,'open',NULL,'2025-10-13 09:49:00.227','2025-10-13 09:49:00.227',NULL,NULL),(3,'corp',29,NULL,'short_term','카페 아르바이트 구합니다','평일 오후 시간대 카페 매장 운영 보조 인원을 모집합니다. 커피 제조 경험 우대',NULL,'서울특별시 강남구 역삼동',NULL,NULL,12000,'hour','KRW',NULL,NULL,1,15,'open',NULL,'2025-10-14 01:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(4,'corp',29,NULL,'short_term','편의점 야간 알바 급구','24시 편의점 야간 근무자를 급하게 구합니다. 즉시 근무 가능자 우대',NULL,'서울특별시 서초구 서초동',NULL,NULL,11000,'hour','KRW',NULL,NULL,1,33,'open',NULL,'2025-10-13 23:29:49.000','2025-10-18 18:35:46.355',NULL,NULL),(5,'corp',29,NULL,'short_term','음식점 홀 서빙 모집','이탈리안 레스토랑에서 홀 서빙 및 테이블 세팅 담당 인원을 모집합니다',NULL,'경기도 성남시 분당구',NULL,NULL,90000,'day','KRW',NULL,NULL,1,28,'open',NULL,'2025-10-13 21:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(6,'corp',29,NULL,'short_term','물류센터 상하차 알바','쿠팡 물류센터 상하차 작업 인원 모집. 체력 자신있는 분 우대',NULL,'인천광역시 남동구 논현동',NULL,NULL,150000,'day','KRW',NULL,NULL,1,45,'open',NULL,'2025-10-13 02:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(7,'user',NULL,62,'freelancer','웹사이트 디자인 프로젝트','쇼핑몰 웹사이트 리뉴얼 디자인 작업. Figma 사용 가능자, 포트폴리오 필수',NULL,'서울특별시 마포구 상암동',NULL,NULL,3000000,'task','KRW',NULL,NULL,1,67,'open',NULL,'2025-10-14 00:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(8,'user',NULL,62,'freelancer','모바일 앱 개발자 구합니다','Flutter 기반 배달앱 개발 프로젝트. 3개월 단위 계약, 경력 2년 이상',NULL,'서울특별시 강남구 삼성동',NULL,NULL,5000000,'task','KRW',NULL,NULL,1,90,'open',NULL,'2025-10-13 20:29:49.000','2025-10-14 08:21:47.769',NULL,NULL),(9,'user',NULL,62,'freelancer','영상 편집 및 제작','유튜브 채널 영상 편집 및 썸네일 제작. 프리미어, 애프터이펙트 필수',NULL,'서울특별시 용산구 이태원동',NULL,NULL,800000,'task','KRW',NULL,NULL,1,52,'open',NULL,'2025-10-13 14:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(10,'user',NULL,62,'freelancer','번역 프로젝트 (한영)','기술 문서 한영 번역 작업. IT 용어 이해도 높은 분 우대',NULL,'경기도 수원시 영통구',NULL,NULL,500000,'task','KRW',NULL,NULL,1,23,'open',NULL,'2025-10-12 02:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(11,'user',NULL,62,'errand','마트 장보기 대행','코스트코 장보기 대행 부탁드립니다. 차량 소지자만 지원 가능',NULL,'서울특별시 송파구 잠실동',NULL,NULL,15000,'task','KRW',NULL,NULL,1,10,'open',NULL,'2025-10-14 01:59:49.000','2025-10-15 00:43:43.763',NULL,NULL),(12,'user',NULL,62,'errand','애완동물 산책 도우미','강아지(골든 리트리버) 산책 도우미 구합니다. 주 3회, 1시간씩',NULL,'서울특별시 강동구 천호동',NULL,NULL,20000,'task','KRW',NULL,NULL,1,13,'open',NULL,'2025-10-13 22:29:49.000','2025-10-19 07:29:33.520',NULL,NULL),(13,'user',NULL,62,'errand','짐 옮기기 도와주실 분','원룸 이사 짐 옮기기 도움 필요합니다. 2-3시간 예상',NULL,'경기도 고양시 일산동구',NULL,NULL,50000,'task','KRW',NULL,NULL,1,19,'open',NULL,'2025-10-13 18:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(14,'user',NULL,62,'errand','서류 전달 심부름','강남-여의도 구간 중요 서류 전달 부탁드립니다. 오늘 중 배송 필요',NULL,'서울특별시 영등포구 여의도동',NULL,NULL,30000,'task','KRW',NULL,NULL,1,6,'open',NULL,'2025-10-11 02:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(15,'user',NULL,62,'errand','asdasd','asdcqwce',NULL,'',NULL,NULL,11123,'','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,0,'open',NULL,'2025-10-16 07:51:58.035','2025-10-16 07:51:58.035',NULL,NULL),(16,'user',NULL,62,'freelancer','캄보디아에 서류 배달 해주실 분 🤗','친 형이 중요한 서류를 집에 놓고 출국해버렸네요..\n급하게 배달해야하는데 저도 일정이 있어서 어려운 상태에요 ㅠㅠ\n비행기 왕복 티켓 비용도 추가로 드리겠습니다!',NULL,'',NULL,NULL,2500000,'','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,1,'open',NULL,'2025-10-16 08:06:01.929','2025-10-18 18:35:43.389',NULL,NULL),(17,'user',NULL,62,'short_term','asdasdasdas','casdqqqqasdqwdqwdqwd',NULL,'',NULL,NULL,50000,'','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,0,'open',NULL,'2025-10-16 08:12:53.510','2025-10-16 08:12:53.510',NULL,NULL),(18,'user',NULL,62,'errand','asdasdaqacq','casdcasdcasdcasdcasd',NULL,'',NULL,NULL,1111111,'task','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,0,'open',NULL,'2025-10-16 08:20:45.531','2025-10-16 08:20:45.531',NULL,NULL),(19,'user',NULL,62,'short_term','cascascascascsc','asdascasdcasdcqwcd',NULL,'',NULL,NULL,11123123,'day','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,0,'open',NULL,'2025-10-16 08:24:13.386','2025-10-16 08:24:13.386',NULL,NULL),(20,'user',NULL,62,'errand','casdcascdasdc','qcweqwceqwceqwceqwceqwc',NULL,'',NULL,NULL,12312312,'task','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,0,'open',NULL,'2025-10-16 08:27:06.453','2025-10-16 08:27:06.453',NULL,NULL),(21,'user',NULL,62,'freelancer','CEQWE1G123','CQWCQCDQWCQWC',NULL,'retg',NULL,NULL,123123123,'task','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,0,'open',NULL,'2025-10-16 08:39:34.556','2025-10-16 08:39:34.556',NULL,NULL),(22,'user',NULL,62,'short_term','asdasdcasdcasdc','ascdascdasc',NULL,'retg',NULL,NULL,123123123,'day','KRW','2025-10-21 00:00:00.000','2025-10-21 00:00:00.000',1,0,'open',NULL,'2025-10-16 08:44:46.719','2025-10-16 08:44:46.719',NULL,NULL),(23,'user',NULL,62,'short_term','12c123c123c123c123c','12c3123c12',NULL,'retg',NULL,NULL,121231,'task','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,0,'open',NULL,'2025-10-16 08:49:23.946','2025-10-16 08:49:23.946',NULL,NULL),(24,'user',NULL,62,'errand','12c123c123','12c3123c123c123',NULL,'retg',NULL,NULL,123123,'task','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,0,'open',NULL,'2025-10-16 09:11:06.905','2025-10-16 09:11:06.905',NULL,NULL),(25,'user',NULL,62,'errand','12c3123c123','1231231231c2312c3',NULL,'retg',NULL,NULL,123123123,'day','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,0,'open',NULL,'2025-10-16 09:14:29.158','2025-10-16 09:14:29.158',NULL,NULL),(26,'user',NULL,62,'errand','12c1323c123c1','123c123c12',NULL,'retg',NULL,NULL,1231231,'hour','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,1,'open',NULL,'2025-10-16 09:19:58.454','2025-10-19 09:45:46.986',NULL,NULL),(27,'user',NULL,62,'errand','ascd1wc1c2c1','12c123c123c123c123c123',NULL,'retg',NULL,NULL,1231231,'day','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,2,'open',NULL,'2025-10-16 09:32:08.965','2025-10-19 09:46:01.878',NULL,NULL),(28,'user',NULL,62,'errand','casdc1wc','21c31323c123c',NULL,'retg',NULL,NULL,123123,'day','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,4,'open',NULL,'2025-10-16 09:35:26.756','2025-10-20 14:26:08.021',NULL,NULL),(29,'user',NULL,62,'freelancer','123c123c123c1','2624565464426',NULL,'retg',NULL,NULL,32,'task','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,73,'open',NULL,'2025-10-16 09:38:08.046','2025-10-20 06:15:50.326','https://trustjob-company-image.s3.ap-northeast-2.amazonaws.com/job_posts/user/62/1760607487745-85781758-8a8f-456d-b17d-60422c744e08-compressed.jpg','job_posts/user/62/1760607487745-85781758-8a8f-456d-b17d-60422c744e08-compressed.jpg'),(30,'corp',29,NULL,'short_term','ㅁㄴㅇㅁㄴㅇㅁㄴㅇ','ㅂㅊㅂㅈㄷㅊㅂㅈㅊ',NULL,'서울 강남구 테헤란로 440',NULL,NULL,111111,'task','KRW','2025-10-20 00:00:00.000','2025-10-20 00:00:00.000',1,6,'open',NULL,'2025-10-19 07:30:35.379','2025-10-20 14:26:10.155',NULL,NULL);
/*!40000 ALTER TABLE `job_post` ENABLE KEYS */;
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
) ENGINE=InnoDB AUTO_INCREMENT=232 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_preferences`
--

LOCK TABLES `job_preferences` WRITE;
/*!40000 ALTER TABLE `job_preferences` DISABLE KEYS */;
INSERT INTO `job_preferences` VALUES (1,22,'정규직, 계약직','서울시, 부산시','서빙, 주방보조',NULL,NULL,'협의','2025-02-04 08:48:11'),(2,24,'알바,정규직','고양시 덕양구','쇼핑몰인바운드',NULL,NULL,'최저시급 이상','2025-02-04 09:11:12'),(3,25,'정규직, 계약직','서울시, 부산시','서빙, 주방보조',NULL,NULL,'최저시급 이상','2025-02-04 09:26:46'),(4,21,'정규직, 계약직','서울시, 부산시','서빙, 주방보조',NULL,NULL,'최저시급 이상','2025-02-04 15:25:48'),(7,51,'알바,정규직,계약직,파견직,인턴','강남구','서빙','1개월','상관없음','협의','2025-02-05 07:39:48'),(8,52,'알바,정규직,계약직,파견직,인턴','서울 전체','서빙,주차유도/안내','1개월','상관없음','최저시급 이상','2025-02-06 04:48:18'),(9,53,'알바,계약직,파견직,인턴,정규직','서울 전체','서빙,금형/사출/프레스/사상','1개월','상관없음','상관없음','2025-02-06 05:55:56'),(10,30,'알바,계약직,파견직,인턴,정규직','서울 전체,경기 전체,인천 전체','서빙,매장 관리/판매,고객상담/인바운드','1개월','상관없음','협의','2025-02-06 07:11:00'),(11,55,'알바,정규직,계약직,파견직,인턴','서울 전체,경기 전체,인천 전체','서빙,매장 관리/판매,놀이공원/테마파크','1개월','상관없음','최저시급 이상','2025-02-12 08:56:32'),(12,56,'알바,정규직,계약직,파견직,인턴','서울 전체,경기 전체,인천 전체','서빙,매장 관리/판매,요가/필라테스 강사','1개월','상관없음','협의','2025-02-19 07:30:15'),(13,61,'계약직,정규직,파견직','강남구,강릉시,세종 전체','주방보조/설거지,서빙,서버/시스템 관리','1개월','202025-05-','협의','2025-03-07 08:07:08'),(15,62,'정규직,계약직','서울시,부산시','서빙,주방보조','1개월','20202025-0','협의','2025-03-25 06:07:19'),(16,65,'정규직,파견직,인턴','서울 전체,고성군','사무보조,고객상담/인바운드,전기/배관/설비','6개월 이상','상관없음','최저시급 이상','2025-03-27 09:37:19'),(17,66,'정규직, 계약직','서울시, 부산시','서빙, 주방보조','6개월 이상','상관없음','협의','2025-04-09 08:40:59'),(18,67,'정규직, 계약직','서울시, 부산시','서빙, 주방보조','1개월','2025-05-13','상관없음','2025-04-16 01:38:53'),(19,68,'정규직, 계약직','서울시, 부산시','서빙, 주방보조',NULL,NULL,'최저시급 이상','2025-04-16 04:57:10'),(23,69,'정규직, 계약직','서울시, 부산시','서빙, 주방보조','3개월','상관없음','상관없음','2025-04-16 07:01:59'),(95,28,'정규직, 계약직','서울시, 부산시','서빙, 주방보조',NULL,NULL,'상관없음','2025-05-13 07:05:39'),(135,73,'정규직,계약직','서울 전체','캐셔/카운터','6개월 이상','2025-05-19','협의','2025-05-19 07:24:53'),(158,74,'','','','','','협의','2025-05-20 05:34:14'),(168,75,'','','','1개월','2025-05-20','협의','2025-05-20 06:39:30'),(170,76,'','','','','','협의','2025-05-20 08:21:38'),(177,59,'아르바이트','경기 수원,서울 영등포,경기 용인','양식 셰프,간호조무사/간호사,원무/코디네이터','1개월','즉시 가능','협의','2025-05-21 05:32:41'),(178,77,'','','','','','협의','2025-05-21 05:37:42'),(212,63,NULL,NULL,NULL,NULL,NULL,'최저시급 이상','2025-06-18 09:56:19'),(216,96,'아르바이트','서울 강남','버스/셔틀운전,반려동물미용,헤어디자이너','1년 이상','일주일 내 가능','최저시급 이상','2025-07-16 08:27:28'),(218,97,'아르바이트','서울 강서','서빙,주방장/조리사,주방보조/설거지','2개월','일주일 내 가능','최저시급 이상','2025-07-16 08:32:51'),(220,100,'정규직','서울 강동','주방장/조리사','1년 이상','즉시 가능','상관없음','2025-07-17 07:45:51'),(230,136,'아르바이트','강원 원주','주방장/조리사,양식 셰프,소믈리에','2개월','일주일 내 가능','최저시급 이상','2025-10-20 07:31:59');
/*!40000 ALTER TABLE `job_preferences` ENABLE KEYS */;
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
  `message` text,
  `status` enum('applied','withdrawn','rejected','accepted') NOT NULL DEFAULT 'applied',
  `viewed_by_corp_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_job_apply_once` (`post_id`,`user_id`),
  KEY `idx_job_apply_post` (`post_id`,`status`,`created_at` DESC),
  KEY `idx_job_apply_user` (`user_id`,`created_at` DESC),
  CONSTRAINT `fk_job_apply_post` FOREIGN KEY (`post_id`) REFERENCES `job_post` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_job_apply_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_apply`
--

LOCK TABLES `job_apply` WRITE;
/*!40000 ALTER TABLE `job_apply` DISABLE KEYS */;
INSERT INTO `job_apply` VALUES (1,29,62,'지원합니다.','applied',NULL,'2025-10-19 09:14:24.815','2025-10-19 09:14:24.815'),(10,30,62,'지원합니다.','applied',NULL,'2025-10-20 06:12:31.609','2025-10-20 06:12:31.609');
/*!40000 ALTER TABLE `job_apply` ENABLE KEYS */;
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
SET @@SESSION.SQL_LOG_BIN = @MYSQLDUMP_TEMP_LOG_BIN;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2025-10-20 23:36:04
