-- job_posts 테이블 생성
-- 실행 방법: mysql -u root -p your_database < create_job_posts_table.sql

USE trustjob;

-- job_posts 테이블 생성
CREATE TABLE IF NOT EXISTS job_posts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    author_type ENUM('user', 'corp') NOT NULL COMMENT '작성자 타입',
    author_corp_id INT NULL COMMENT '기업 작성자 ID',
    author_user_id INT NULL COMMENT '개인 작성자 ID',
    type ENUM('short_term', 'freelancer', 'errand') NOT NULL COMMENT '작업 유형',
    title VARCHAR(255) NOT NULL COMMENT '제목',
    content TEXT NOT NULL COMMENT '내용',
    category_id INT NULL COMMENT '카테고리 ID',
    location_text VARCHAR(255) NULL COMMENT '위치 텍스트',
    latitude DECIMAL(10, 8) NULL COMMENT '위도',
    longitude DECIMAL(11, 8) NULL COMMENT '경도',
    pay_amount INT NULL COMMENT '급여 금액',
    pay_unit ENUM('hour', 'day', 'task') NULL COMMENT '급여 단위',
    work_date_from DATE NULL COMMENT '근무 시작일',
    work_date_to DATE NULL COMMENT '근무 종료일',
    slots INT DEFAULT 1 COMMENT '모집 인원',
    views INT DEFAULT 0 COMMENT '조회수',
    status ENUM('open', 'closed', 'completed') DEFAULT 'open' COMMENT '상태',
    image_url VARCHAR(500) NULL COMMENT '이미지 URL',
    image_key VARCHAR(255) NULL COMMENT '이미지 키',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '생성일',
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '수정일',
    
    -- 인덱스
    INDEX idx_author_type (author_type),
    INDEX idx_author_corp_id (author_corp_id),
    INDEX idx_author_user_id (author_user_id),
    INDEX idx_type (type),
    INDEX idx_status (status),
    INDEX idx_created_at (created_at),
    INDEX idx_location (latitude, longitude)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='구인/구직 게시물';

-- 테이블 생성 확인
SHOW CREATE TABLE job_posts;

-- 샘플 데이터 확인
SELECT COUNT(*) as total_job_posts FROM job_posts;
