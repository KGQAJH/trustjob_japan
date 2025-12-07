-- 광고 알림 시스템 v2.2 테이블 생성
-- 실행: mysql -u trustjob -p trustjob < create_ad_notification_tables.sql

-- 1. 5분 전 알림 기록 테이블
CREATE TABLE IF NOT EXISTS ad_expiry_5min_notifications (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  target_type ENUM('user', 'corp') NOT NULL,
  target_id INT NOT NULL,
  ad_type VARCHAR(20) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_target (target_type, target_id, ad_type),
  INDEX idx_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. 만료 알림 브로드캐스트 기록 테이블
CREATE TABLE IF NOT EXISTS ad_expiry_broadcasts (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  target_type ENUM('user', 'corp') NOT NULL,
  ad_type VARCHAR(20) NOT NULL,
  expired_at DATETIME NOT NULL,
  expired_owner_id INT NOT NULL,
  notified_count INT DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_target_adtype (target_type, ad_type),
  INDEX idx_expired (expired_at),
  UNIQUE KEY uk_broadcast (target_type, ad_type, expired_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. 야간 개인 알림 대기열 테이블
CREATE TABLE IF NOT EXISTS ad_night_notification_queue (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  target_type ENUM('user', 'corp') NOT NULL,
  target_id INT NOT NULL,
  ad_type VARCHAR(20) NOT NULL,
  notification_type VARCHAR(20) NOT NULL COMMENT '5min_warning, expired_owner',
  sent BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_sent (sent),
  INDEX idx_created (created_at),
  UNIQUE KEY uk_notification (target_type, target_id, ad_type, notification_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. 야간 브로드캐스트 대기열 테이블
CREATE TABLE IF NOT EXISTS ad_night_broadcast_queue (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  target_type ENUM('user', 'corp') NOT NULL,
  ad_type VARCHAR(20) NOT NULL,
  expired_owner_id INT NOT NULL,
  sent BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_sent (sent),
  INDEX idx_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 기존 테이블 삭제 (선택사항 - 기존 시스템 정리용)
-- DROP TABLE IF EXISTS ad_expiry_pending_broadcasts;
-- DROP TABLE IF EXISTS corp_ad_expiry_pending_broadcasts;
