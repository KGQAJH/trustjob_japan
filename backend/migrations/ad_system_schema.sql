-- ============================================
-- 광고 시스템 통합 스키마
-- ============================================

-- ============================================
-- 1. 유저 활성 광고 테이블
-- ============================================
CREATE TABLE IF NOT EXISTS `user_active_ads` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `ad_type` enum('A','B','C','D','E','F','SEARCH_A','SEARCH_B','SEARCH_C','SEARCH_D','SEARCH_E','SEARCH_F') NOT NULL COMMENT '광고 타입',
  `activated_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '광고 활성화 시간',
  `expires_at` timestamp NULL DEFAULT NULL COMMENT '광고 만료 시간',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_ad` (`user_id`,`ad_type`),
  UNIQUE KEY `uniq_active_ad` (`ad_type`),
  CONSTRAINT `fk_active_ads_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='유저 활성 광고';

-- ============================================
-- 2. 기업 활성 광고 테이블
-- ============================================
CREATE TABLE IF NOT EXISTS `corp_active_ads` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL,
  `ad_type` enum('A','B','C','D','E','F','SEARCH_A','SEARCH_B','SEARCH_C') NOT NULL COMMENT '광고 타입',
  `activated_at` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '광고 활성화 시간',
  `expires_at` timestamp NULL DEFAULT NULL COMMENT '광고 만료 시간',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_corp_ad` (`corp_id`,`ad_type`),
  UNIQUE KEY `uniq_active_ad` (`ad_type`),
  CONSTRAINT `fk_active_ads_corp` FOREIGN KEY (`corp_id`) REFERENCES `corp_information` (`corp_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='기업 활성 광고';

-- ============================================
-- 3. 유저 광고 만료 알림 대기 테이블
-- ============================================
CREATE TABLE IF NOT EXISTS `ad_expiry_pending_broadcasts` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL COMMENT '광고를 소유했던 유저 ID',
  `ad_type` varchar(20) NOT NULL COMMENT '만료된 광고 타입 (A, B, C, etc.)',
  `expired_at` datetime NOT NULL COMMENT '광고가 만료된 시간',
  `broadcast_scheduled_at` datetime NOT NULL COMMENT '브로드캐스트 예정 시간 (만료 시간 + 1시간)',
  `broadcast_sent` boolean DEFAULT false COMMENT '브로드캐스트 전송 여부',
  `skipped` boolean DEFAULT false COMMENT '다른 유저가 재구매하여 브로드캐스트 스킵됨',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '레코드 생성 시간',
  PRIMARY KEY (`id`),
  KEY `idx_user_ad_type` (`user_id`,`ad_type`,`expired_at`),
  KEY `idx_broadcast_schedule` (`broadcast_scheduled_at`,`broadcast_sent`),
  KEY `idx_cleanup` (`expired_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='유저 광고 만료 브로드캐스트 대기 테이블';

-- ============================================
-- 4. 기업 광고 만료 알림 대기 테이블
-- ============================================
CREATE TABLE IF NOT EXISTS `corp_ad_expiry_pending_broadcasts` (
  `id` int NOT NULL AUTO_INCREMENT,
  `corp_id` int NOT NULL COMMENT '광고를 소유했던 기업 ID',
  `ad_type` varchar(20) NOT NULL COMMENT '만료된 광고 타입 (A, B, C, etc.)',
  `expired_at` datetime NOT NULL COMMENT '광고가 만료된 시간',
  `broadcast_scheduled_at` datetime NOT NULL COMMENT '브로드캐스트 예정 시간 (만료 시간 + 1시간)',
  `broadcast_sent` boolean DEFAULT false COMMENT '브로드캐스트 전송 여부',
  `skipped` boolean DEFAULT false COMMENT '다른 기업이 재구매하여 브로드캐스트 스킵됨',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '레코드 생성 시간',
  PRIMARY KEY (`id`),
  KEY `idx_corp_ad_type` (`corp_id`,`ad_type`,`expired_at`),
  KEY `idx_broadcast_schedule` (`broadcast_scheduled_at`,`broadcast_sent`),
  KEY `idx_cleanup` (`expired_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='기업 광고 만료 브로드캐스트 대기 테이블';
