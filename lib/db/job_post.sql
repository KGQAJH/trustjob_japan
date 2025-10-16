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
) ENGINE=InnoDB AUTO_INCREMENT=18 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_post`
--

LOCK TABLES `job_post` WRITE;
/*!40000 ALTER TABLE `job_post` DISABLE KEYS */;
INSERT INTO `job_post` VALUES (1,'corp',29,NULL,'short_term','서빙 단기 알바 구합니다','점심/저녁 피크타임 서빙 보조 인원 모집',NULL,'서울 강남구 테헤란로 440',NULL,NULL,12000,'hour','KRW','2025-10-20 10:00:00.000','2025-10-20 22:00:00.000',2,2,'open',NULL,'2025-10-13 09:49:00.205','2025-10-16 06:50:06.959',NULL,NULL),(2,'user',NULL,62,'freelancer','포토/영상 프리랜서 작업 가능합니다','행사 스냅/홍보 영상 촬영 편집 가능',NULL,'서울 종로구 종로 1',NULL,NULL,200000,'day','KRW','2025-10-25 09:00:00.000','2025-10-25 18:00:00.000',1,0,'open',NULL,'2025-10-13 09:49:00.227','2025-10-13 09:49:00.227',NULL,NULL),(3,'corp',29,NULL,'short_term','카페 아르바이트 구합니다','평일 오후 시간대 카페 매장 운영 보조 인원을 모집합니다. 커피 제조 경험 우대',NULL,'서울특별시 강남구 역삼동',NULL,NULL,12000,'hour','KRW',NULL,NULL,1,15,'open',NULL,'2025-10-14 01:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(4,'corp',29,NULL,'short_term','편의점 야간 알바 급구','24시 편의점 야간 근무자를 급하게 구합니다. 즉시 근무 가능자 우대',NULL,'서울특별시 서초구 서초동',NULL,NULL,11000,'hour','KRW',NULL,NULL,1,32,'open',NULL,'2025-10-13 23:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(5,'corp',29,NULL,'short_term','음식점 홀 서빙 모집','이탈리안 레스토랑에서 홀 서빙 및 테이블 세팅 담당 인원을 모집합니다',NULL,'경기도 성남시 분당구',NULL,NULL,90000,'day','KRW',NULL,NULL,1,28,'open',NULL,'2025-10-13 21:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(6,'corp',29,NULL,'short_term','물류센터 상하차 알바','쿠팡 물류센터 상하차 작업 인원 모집. 체력 자신있는 분 우대',NULL,'인천광역시 남동구 논현동',NULL,NULL,150000,'day','KRW',NULL,NULL,1,45,'open',NULL,'2025-10-13 02:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(7,'user',NULL,62,'freelancer','웹사이트 디자인 프로젝트','쇼핑몰 웹사이트 리뉴얼 디자인 작업. Figma 사용 가능자, 포트폴리오 필수',NULL,'서울특별시 마포구 상암동',NULL,NULL,3000000,'task','KRW',NULL,NULL,1,67,'open',NULL,'2025-10-14 00:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(8,'user',NULL,62,'freelancer','모바일 앱 개발자 구합니다','Flutter 기반 배달앱 개발 프로젝트. 3개월 단위 계약, 경력 2년 이상',NULL,'서울특별시 강남구 삼성동',NULL,NULL,5000000,'task','KRW',NULL,NULL,1,90,'open',NULL,'2025-10-13 20:29:49.000','2025-10-14 08:21:47.769',NULL,NULL),(9,'user',NULL,62,'freelancer','영상 편집 및 제작','유튜브 채널 영상 편집 및 썸네일 제작. 프리미어, 애프터이펙트 필수',NULL,'서울특별시 용산구 이태원동',NULL,NULL,800000,'task','KRW',NULL,NULL,1,52,'open',NULL,'2025-10-13 14:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(10,'user',NULL,62,'freelancer','번역 프로젝트 (한영)','기술 문서 한영 번역 작업. IT 용어 이해도 높은 분 우대',NULL,'경기도 수원시 영통구',NULL,NULL,500000,'task','KRW',NULL,NULL,1,23,'open',NULL,'2025-10-12 02:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(11,'user',NULL,62,'errand','마트 장보기 대행','코스트코 장보기 대행 부탁드립니다. 차량 소지자만 지원 가능',NULL,'서울특별시 송파구 잠실동',NULL,NULL,15000,'task','KRW',NULL,NULL,1,10,'open',NULL,'2025-10-14 01:59:49.000','2025-10-15 00:43:43.763',NULL,NULL),(12,'user',NULL,62,'errand','애완동물 산책 도우미','강아지(골든 리트리버) 산책 도우미 구합니다. 주 3회, 1시간씩',NULL,'서울특별시 강동구 천호동',NULL,NULL,20000,'task','KRW',NULL,NULL,1,12,'open',NULL,'2025-10-13 22:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(13,'user',NULL,62,'errand','짐 옮기기 도와주실 분','원룸 이사 짐 옮기기 도움 필요합니다. 2-3시간 예상',NULL,'경기도 고양시 일산동구',NULL,NULL,50000,'task','KRW',NULL,NULL,1,19,'open',NULL,'2025-10-13 18:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(14,'user',NULL,62,'errand','서류 전달 심부름','강남-여의도 구간 중요 서류 전달 부탁드립니다. 오늘 중 배송 필요',NULL,'서울특별시 영등포구 여의도동',NULL,NULL,30000,'task','KRW',NULL,NULL,1,6,'open',NULL,'2025-10-11 02:29:49.000','2025-10-14 02:29:49.433',NULL,NULL),(15,'user',NULL,62,'errand','asdasd','asdcqwce',NULL,'',NULL,NULL,11123,'','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,0,'open',NULL,'2025-10-16 07:51:58.035','2025-10-16 07:51:58.035',NULL,NULL),(16,'user',NULL,62,'freelancer','캄보디아에 서류 배달 해주실 분 🤗','친 형이 중요한 서류를 집에 놓고 출국해버렸네요..\n급하게 배달해야하는데 저도 일정이 있어서 어려운 상태에요 ㅠㅠ\n비행기 왕복 티켓 비용도 추가로 드리겠습니다!',NULL,'',NULL,NULL,2500000,'','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,0,'open',NULL,'2025-10-16 08:06:01.929','2025-10-16 08:06:01.929',NULL,NULL),(17,'user',NULL,62,'short_term','asdasdasdas','casdqqqqasdqwdqwdqwd',NULL,'',NULL,NULL,50000,'','KRW','2025-10-16 00:00:00.000','2025-10-16 00:00:00.000',1,0,'open',NULL,'2025-10-16 08:12:53.510','2025-10-16 08:12:53.510',NULL,NULL);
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

-- Dump completed on 2025-10-16 17:16:55
