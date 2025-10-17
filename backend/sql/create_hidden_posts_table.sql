-- 사용자가 숨긴 게시물을 저장하는 테이블
-- 실행 방법: mysql -u root -p your_database < create_hidden_posts_table.sql

USE trustjob;

-- hidden_posts 테이블 생성
CREATE TABLE IF NOT EXISTS hidden_posts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL COMMENT '사용자 ID',
    user_type ENUM('user', 'corp') NOT NULL COMMENT '사용자 타입',
    post_id INT NOT NULL COMMENT '숨긴 게시물 ID',
    hidden_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '숨김 처리 시간',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- 복합 인덱스 (사용자별로 같은 게시물을 중복 숨김 방지)
    UNIQUE KEY unique_user_post (user_id, user_type, post_id),
    
    -- 외래키 제약조건 (선택사항 - 데이터 무결성을 위해)
    INDEX idx_user_type (user_id, user_type),
    INDEX idx_post_id (post_id),
    INDEX idx_hidden_at (hidden_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='사용자가 숨긴 게시물 목록';

-- 테이블 생성 확인
SHOW CREATE TABLE hidden_posts;

-- 샘플 데이터 확인 (테이블이 비어있어야 함)
SELECT COUNT(*) as total_hidden_posts FROM hidden_posts;
