// job_accept 알림 타입 추가 스크립트
const db = require('./db');

async function addJobAcceptNotification() {
  try {
    console.log('🔔 job_accept 알림 타입 추가 시작...');
    
    // job_accept 알림 타입 추가
    await db.query(`
      INSERT INTO notification_type (type_code, target, default_message, send_fcm) 
      VALUES 
      ('job_accept', 'user', '[{postTitle}] 작업을 [{senderName}]님과 함께 하게되었어요! 😎', 1),
      ('job_accept', 'corp', '[{postTitle}] 작업을 [{senderName}]님과 함께 하게되었어요! 😎', 1)
      ON DUPLICATE KEY UPDATE 
      default_message = VALUES(default_message),
      send_fcm = VALUES(send_fcm)
    `);
    
    console.log('🔔 job_accept 알림 타입 추가 완료!');
    
    // 추가된 알림 타입 확인
    const [rows] = await db.query(`
      SELECT * FROM notification_type WHERE type_code = 'job_accept'
    `);
    
    console.log('🔔 추가된 알림 타입:', rows);
    
  } catch (error) {
    console.error('🔔 job_accept 알림 타입 추가 실패:', error);
  } finally {
    process.exit(0);
  }
}

addJobAcceptNotification();
