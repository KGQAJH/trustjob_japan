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
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_post`
--

LOCK TABLES `job_post` WRITE;
/*!40000 ALTER TABLE `job_post` DISABLE KEYS */;
INSERT INTO `job_post` VALUES (1,'corp',29,NULL,'short_term','서빙 단기 알바 구합니다','점심/저녁 피크타임 서빙 보조 인원 모집',NULL,'서울 강남구 테헤란로 440',NULL,NULL,12000,'hour','KRW','2025-10-20 10:00:00.000','2025-10-20 22:00:00.000',2,0,'open',NULL,'2025-10-13 09:49:00.205','2025-10-13 09:49:00.205'),(2,'user',NULL,62,'freelancer','포토/영상 프리랜서 작업 가능합니다','행사 스냅/홍보 영상 촬영 편집 가능',NULL,'서울 종로구 종로 1',NULL,NULL,200000,'day','KRW','2025-10-25 09:00:00.000','2025-10-25 18:00:00.000',1,0,'open',NULL,'2025-10-13 09:49:00.227','2025-10-13 09:49:00.227');
/*!40000 ALTER TABLE `job_post` ENABLE KEYS */;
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

-- Dump completed on 2025-10-14 11:27:47
