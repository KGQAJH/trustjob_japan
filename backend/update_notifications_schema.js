// notifications 테이블에 job_post_id 컬럼 추가 스크립트
const db = require('./db');

async function updateNotificationsSchema() {
  try {
    console.log('🔔 notifications 테이블 스키마 업데이트 시작...');
    
    // job_post_id 컬럼 추가
    await db.query(`
      ALTER TABLE notifications 
      ADD COLUMN job_post_id INT NULL AFTER link_url
    `);
    
    console.log('🔔 job_post_id 컬럼 추가 완료!');
    
    // 인덱스 추가
    await db.query(`
      CREATE INDEX idx_notifications_job_post_id ON notifications(job_post_id)
    `);
    
    console.log('🔔 job_post_id 인덱스 추가 완료!');
    
    // 테이블 구조 확인
    const [columns] = await db.query(`
      DESCRIBE notifications
    `);
    
    console.log('🔔 notifications 테이블 구조:', columns);
    
  } catch (error) {
    if (error.code === 'ER_DUP_FIELDNAME') {
      console.log('🔔 job_post_id 컬럼이 이미 존재합니다.');
    } else if (error.code === 'ER_DUP_KEYNAME') {
      console.log('🔔 job_post_id 인덱스가 이미 존재합니다.');
    } else {
      console.error('🔔 스키마 업데이트 실패:', error);
    }
  } finally {
    process.exit(0);
  }
}

updateNotificationsSchema();
