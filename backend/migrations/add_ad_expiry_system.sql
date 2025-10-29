-- ============================================
-- 광고 만료 알림 시스템 추가
-- (기존 테이블 수정 + 새 테이블 생성)
-- ============================================

-- ============================================
-- 1. user_active_ads 테이블 수정 (SEARCH 타입 추가)
-- ============================================
ALTER TABLE `user_active_ads`
MODIFY COLUMN `ad_type` enum('A','B','C','D','E','F','SEARCH_A','SEARCH_B','SEARCH_C','SEARCH_D','SEARCH_E','SEARCH_F') NOT NULL COMMENT '광고 타입';

-- ============================================
-- 2. corp_active_ads 테이블 수정 (SEARCH 타입 추가)
-- ============================================
ALTER TABLE `corp_active_ads`
MODIFY COLUMN `ad_type` enum('A','B','C','D','E','F','SEARCH_A','SEARCH_B','SEARCH_C') NOT NULL COMMENT '광고 타입';

-- ============================================
-- 3. 유저 광고 만료 알림 대기 테이블 생성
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
-- 4. 기업 광고 만료 알림 대기 테이블 생성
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
