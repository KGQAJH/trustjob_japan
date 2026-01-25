-- 프로필 임베딩 저장 테이블
-- text-embedding-3-small: 1536 차원

CREATE TABLE IF NOT EXISTS profile_embeddings (
  id INT AUTO_INCREMENT PRIMARY KEY,
  profile_type ENUM('user', 'corp') NOT NULL,
  profile_id INT NOT NULL,
  embedding JSON NOT NULL,  -- 1536차원 벡터 저장
  text_hash VARCHAR(64) NOT NULL,  -- 텍스트 변경 감지용 해시
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

  UNIQUE KEY unique_profile (profile_type, profile_id),
  INDEX idx_profile_type (profile_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 사용 예시:
-- INSERT INTO profile_embeddings (profile_type, profile_id, embedding, text_hash)
-- VALUES ('user', 152, '[0.1, 0.2, ...]', 'sha256hash');
