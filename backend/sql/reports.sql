-- 신고 내역 테이블
CREATE TABLE IF NOT EXISTS reports (
  report_id INT AUTO_INCREMENT PRIMARY KEY,
  reporter_type ENUM('user', 'corp') NOT NULL COMMENT '신고자 타입',
  reporter_id VARCHAR(255) NOT NULL COMMENT '신고자 ID',
  reported_type ENUM('user', 'corp') NOT NULL COMMENT '신고 대상 타입',
  reported_id VARCHAR(255) NOT NULL COMMENT '신고 대상 ID',
  reason VARCHAR(100) NOT NULL COMMENT '신고 사유',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '신고 일시',
  INDEX idx_reporter (reporter_type, reporter_id),
  INDEX idx_reported (reported_type, reported_id),
  -- 동일 신고자가 동일 대상을 중복 신고하지 못하도록
  UNIQUE KEY unique_report (reporter_type, reporter_id, reported_type, reported_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='신고 내역';

-- 신고 카운트 통계 테이블 (성능 최적화)
CREATE TABLE IF NOT EXISTS report_counts (
  target_type ENUM('user', 'corp') NOT NULL COMMENT '대상 타입',
  target_id VARCHAR(255) NOT NULL COMMENT '대상 ID',
  report_count INT DEFAULT 0 COMMENT '누적 신고 횟수',
  is_hidden BOOLEAN DEFAULT FALSE COMMENT '숨김 처리 여부',
  hidden_at TIMESTAMP NULL COMMENT '숨김 처리 시각',
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (target_type, target_id),
  INDEX idx_hidden (is_hidden),
  INDEX idx_report_count (report_count)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='신고 횟수 통계';

-- 신고 횟수 증가 트리거
DELIMITER //
CREATE TRIGGER after_report_insert
AFTER INSERT ON reports
FOR EACH ROW
BEGIN
  -- report_counts 테이블에 카운트 증가
  INSERT INTO report_counts (target_type, target_id, report_count, is_hidden)
  VALUES (NEW.reported_type, NEW.reported_id, 1, FALSE)
  ON DUPLICATE KEY UPDATE
    report_count = report_count + 1,
    is_hidden = IF(report_count + 1 >= 5, TRUE, is_hidden),
    hidden_at = IF(report_count + 1 >= 5 AND hidden_at IS NULL, NOW(), hidden_at);
END//
DELIMITER ;

-- 신고 삭제 시 카운트 감소 트리거
DELIMITER //
CREATE TRIGGER after_report_delete
AFTER DELETE ON reports
FOR EACH ROW
BEGIN
  UPDATE report_counts
  SET report_count = GREATEST(0, report_count - 1),
      is_hidden = IF(report_count - 1 < 5, FALSE, is_hidden),
      hidden_at = IF(report_count - 1 < 5, NULL, hidden_at)
  WHERE target_type = OLD.reported_type
    AND target_id = OLD.reported_id;
END//
DELIMITER ;

-- 신고 횟수 조회 뷰 (편의성)
CREATE OR REPLACE VIEW v_report_statistics AS
SELECT
  rc.target_type,
  rc.target_id,
  rc.report_count,
  rc.is_hidden,
  rc.hidden_at,
  COUNT(DISTINCT r.reporter_id) as unique_reporters,
  GROUP_CONCAT(DISTINCT r.reason ORDER BY r.created_at DESC SEPARATOR ', ') as reasons
FROM report_counts rc
LEFT JOIN reports r ON rc.target_type = r.reported_type AND rc.target_id = r.reported_id
GROUP BY rc.target_type, rc.target_id, rc.report_count, rc.is_hidden, rc.hidden_at;
