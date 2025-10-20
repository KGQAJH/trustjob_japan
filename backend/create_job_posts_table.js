/**
 * job_posts 테이블 생성 스크립트
 * 실행 방법: node create_job_posts_table.js
 */

const mysql = require('mysql2/promise');

async function createJobPostsTable() {
  console.log('🔧 job_posts 테이블 생성 시작...\n');

  let connection;
  try {
    // DB 연결 (기존 설정과 동일하게)
    connection = await mysql.createConnection({
      host: 'localhost',
      port: 3306,
      user: 'root',
      password: 'tkdcn1234',
      database: 'trustjob'
    });

    // 1. 테이블 생성
    console.log('📋 job_posts 테이블 생성 중...');
    const createTableSQL = `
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
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='구인/구직 게시물'
    `;

    await connection.execute(createTableSQL);
    console.log('✅ job_posts 테이블 생성 완료');

    // 2. 테이블 구조 확인
    console.log('\n📊 테이블 구조 확인:');
    const [columns] = await connection.execute('DESCRIBE job_posts');
    console.table(columns);

    // 3. 샘플 데이터 확인
    console.log('\n📈 데이터 현황:');
    const [countResult] = await connection.execute('SELECT COUNT(*) as total FROM job_posts');
    console.log(`총 게시물 수: ${countResult[0].total}`);

    // 4. 샘플 데이터가 없으면 추가
    if (countResult[0].total === 0) {
      console.log('\n📝 샘플 데이터 추가 중...');
      const sampleData = [
        {
          author_type: 'corp',
          author_corp_id: 29,
          type: 'short_term',
          title: '카페 알바 구인',
          content: '친근한 카페에서 함께 일할 알바생을 구합니다.',
          location_text: '서울시 강남구',
          pay_amount: 10000,
          pay_unit: 'hour',
          slots: 2
        },
        {
          author_type: 'user',
          author_user_id: 1,
          type: 'freelancer',
          title: '웹사이트 개발 프로젝트',
          content: '소상공인을 위한 간단한 웹사이트 개발 프로젝트입니다.',
          location_text: '서울시 마포구',
          pay_amount: 500000,
          pay_unit: 'task',
          slots: 1
        }
      ];

      for (const data of sampleData) {
        await connection.execute(`
          INSERT INTO job_posts (author_type, author_corp_id, author_user_id, type, title, content, location_text, pay_amount, pay_unit, slots)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `, [
          data.author_type,
          data.author_corp_id,
          data.author_user_id,
          data.type,
          data.title,
          data.content,
          data.location_text,
          data.pay_amount,
          data.pay_unit,
          data.slots
        ]);
      }
      console.log('✅ 샘플 데이터 추가 완료');
    }

    console.log('\n🎉 job_posts 테이블 설정 완료!');

  } catch (error) {
    console.error('❌ 오류 발생:', error);
  } finally {
    if (connection) {
      await connection.end();
    }
  }
}

// 스크립트 실행
createJobPostsTable();
