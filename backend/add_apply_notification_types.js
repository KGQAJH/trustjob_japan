// add_apply_notification_types.js - 지원/찜 알림 타입 추가
const db = require('./db');

async function addNotificationTypes() {
  try {
    console.log('\n=== 지원/찜 알림 타입 추가 ===\n');

    const types = [
      // 유저 → 기업 지원
      {
        type_code: 'apply',
        target: 'corp',
        default_message: '{user}님이 지원했습니다! 프로필을 확인해보세요.',
        send_fcm: 1
      },
      // 기업 → 유저 찜
      {
        type_code: 'corp_favorite',
        target: 'user',
        default_message: '{corp}에서 회원님을 찜했습니다! 관심을 보이고 있어요.',
        send_fcm: 1
      },
      // 채팅방 생성 - 유저용
      {
        type_code: 'chat_start',
        target: 'user',
        default_message: '{corp}과 대화가 시작되었습니다! 채팅을 확인해보세요.',
        send_fcm: 1
      },
      // 채팅방 생성 - 기업용
      {
        type_code: 'chat_start',
        target: 'corp',
        default_message: '{user}님과 대화가 시작되었습니다! 채팅을 확인해보세요.',
        send_fcm: 1
      }
    ];

    for (const type of types) {
      try {
        // 중복 체크
        const [[existing]] = await db.query(
          'SELECT id FROM notification_type WHERE type_code = ? AND target = ?',
          [type.type_code, type.target]
        );

        if (existing) {
          console.log(`⏭️  이미 존재: ${type.type_code} (target: ${type.target})`);
        } else {
          await db.query(
            `INSERT INTO notification_type (type_code, target, default_message, send_fcm)
             VALUES (?, ?, ?, ?)`,
            [type.type_code, type.target, type.default_message, type.send_fcm]
          );
          console.log(`✅ 추가됨: ${type.type_code} (target: ${type.target})`);
        }
      } catch (err) {
        console.error(`❌ 오류 (${type.type_code}):`, err.message);
      }
    }

    // 최종 확인
    console.log('\n=== 현재 등록된 알림 타입 ===\n');
    const [allTypes] = await db.query(
      `SELECT type_code, target, default_message, send_fcm
       FROM notification_type
       WHERE type_code IN ('apply', 'corp_favorite', 'chat_start')
       ORDER BY type_code, target`
    );

    allTypes.forEach(t => {
      const fcm = t.send_fcm ? '✅ FCM' : '❌ FCM';
      console.log(`${fcm} | ${t.type_code.padEnd(15)} | ${t.target.padEnd(6)} | ${t.default_message}`);
    });

    console.log('\n완료!\n');

  } catch (err) {
    console.error('❌ 오류:', err);
  } finally {
    await db.end();
  }
}

addNotificationTypes();
