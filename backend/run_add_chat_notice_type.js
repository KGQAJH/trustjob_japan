// chat_notice_type 테이블에 기본 데이터 추가
require('dotenv').config();
const db = require('./db');

async function addChatNoticeTypes() {
  try {
    console.log('chat_notice_type 테이블 확인 및 생성...');

    // 테이블 생성 (없으면)
    await db.query(`
      CREATE TABLE IF NOT EXISTS chat_notice_type (
        id INT AUTO_INCREMENT PRIMARY KEY,
        type_code VARCHAR(50) NOT NULL UNIQUE,
        default_message TEXT NOT NULL,
        background_color VARCHAR(20) DEFAULT '#EAB349',
        text_color VARCHAR(20) DEFAULT '#FFFFFF',
        target VARCHAR(20) DEFAULT 'all' COMMENT 'all, user, corp',
        priority INT DEFAULT 100,
        is_active TINYINT(1) DEFAULT 1,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
      )
    `);
    console.log('✅ 테이블 생성/확인 완료');

    // 기본 데이터 삽입
    const noticeTypes = [
      ['all_time', '서로를 존중하는 건전한 대화 문화를 만들어 주세요.', '#EAB349', '#FFFFFF', 'all', 1],
      ['exit', '상대방이 채팅에서 퇴장하였습니다.', '#FF6B6B', '#FFFFFF', 'all', 10],
      ['warning', '부적절한 언어 사용이 감지되었습니다.', '#FF9800', '#FFFFFF', 'all', 5],
      ['system', '시스템 공지입니다.', '#2196F3', '#FFFFFF', 'all', 50]
    ];

    for (const [type_code, default_message, background_color, text_color, target, priority] of noticeTypes) {
      await db.query(`
        INSERT INTO chat_notice_type (type_code, default_message, background_color, text_color, target, priority)
        VALUES (?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
          default_message = VALUES(default_message),
          background_color = VALUES(background_color),
          text_color = VALUES(text_color),
          target = VALUES(target),
          priority = VALUES(priority)
      `, [type_code, default_message, background_color, text_color, target, priority]);
      console.log(`✅ ${type_code} 타입 추가/업데이트 완료`);
    }

    // 결과 확인
    const [rows] = await db.query('SELECT * FROM chat_notice_type');
    console.log('\n📋 chat_notice_type 테이블 데이터:');
    console.table(rows);

    console.log('\n✅ 모든 작업 완료!');
    process.exit(0);
  } catch (error) {
    console.error('❌ 오류 발생:', error);
    process.exit(1);
  }
}

addChatNoticeTypes();
