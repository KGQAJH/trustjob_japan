// create_notice_board_table.js - 공지사항 테이블 생성 스크립트
const db = require('./db');

async function createNoticeBoardTable() {
  try {
    console.log('📌 notice_board 테이블 생성 시작...');

    // 1. 테이블 생성
    await db.query(`
      CREATE TABLE IF NOT EXISTS notice_board (
        id INT AUTO_INCREMENT PRIMARY KEY COMMENT '게시글 ID',
        title VARCHAR(200) NOT NULL COMMENT '제목',
        content TEXT NOT NULL COMMENT '내용',
        target_type ENUM('all', 'user', 'corp') DEFAULT 'all' COMMENT '대상 (all: 전체, user: 개인회원, corp: 기업회원)',
        is_active TINYINT(1) DEFAULT 1 COMMENT '활성 여부 (1: 활성, 0: 비활성)',
        view_count INT DEFAULT 0 COMMENT '조회수',
        display_order INT DEFAULT 0 COMMENT '표시 순서 (높을수록 상단)',
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '생성일시 (KST)',
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '수정일시 (KST)',
        INDEX idx_target_type (target_type),
        INDEX idx_is_active (is_active),
        INDEX idx_display_order (display_order),
        INDEX idx_created_at (created_at)
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='공지사항 & 이벤트 게시판'
    `);
    console.log('✅ notice_board 테이블 생성 완료!');

    // 2. 샘플 데이터 삽입
    console.log('📌 샘플 데이터 삽입 시작...');
    await db.query(`
      INSERT INTO notice_board (title, content, target_type, is_active, display_order, view_count) VALUES
      (
        '매칭률을 높히는 효과적인 방법!',
        '안녕하세요.
즐거운 미식 생활의 시작, 개치데이블입니다.

[빛냥 12주년 행운맞집 이벤트] 당첨자 안내드립니다.
*당첨자 1인 당 2~4식사 제공

▶ 1차 당첨자: [11/15(토)~11/19(수)] 식사권 15명
▶ 개별 연락 진행 중

▷ 2차 당첨자: [11/20(목)~11/26(수)] 식사권 16명
▷ 11/12 (수) 이후 개별 연락

▷ 3차 당첨자: [11/28(금)~11/29(토)] 식사권 4명
▷ 11/18(수) 이후 개별 연락

▷ 4차 당첨자: [12/03(수)~12/04(목)] 식사권 4명
▷ 11/26(수) 이후 개별 연락

이벤트 당첨 및 식사 시간 안내는 당첨자에게 개별 연락을 통해 안내드릴 예정입니다.

◈ 기한 내, 제세공과금 처리 관련 서류 제출이 완료되지 않을 경우, 당첨이 자동 취소되며 예비 당첨자에게 기회가 넘어갑 수 있습니다.

◈ 당첨자 및 동반인 개인의 알러지, 음식섭취제한 취향은 매뉴에 반영되지 않습니다.',
        'all',
        1,
        100,
        0
      ),
      (
        '직잡 서비스 이용 가이드',
        '직잡 서비스를 효과적으로 이용하는 방법을 안내드립니다.

1. 프로필을 상세하게 작성해주세요
프로필 사진, 경력, 자격증을 정확히 입력하면 매칭률이 높아집니다.

2. 정기적으로 앱을 방문해주세요
자주 로그인하는 회원에게 더 많은 매칭 기회가 제공됩니다.

3. 매칭 알림을 활성화해주세요
실시간 알림을 통해 빠르게 응답하면 성공률이 올라갑니다.

4. 채팅으로 적극 소통하세요
매칭 후 빠른 응답과 성실한 대화가 중요합니다.',
        'all',
        1,
        90,
        0
      ),
      (
        '서비스 업데이트 안내 (v1.2.0)',
        '직잡 서비스가 업데이트되었습니다.

[새로운 기능]
• 실시간 채팅 기능 개선
• 매칭 알고리즘 업데이트
• UI/UX 개선
• 알림 설정 기능 추가

[버그 수정]
• 푸시 알림 오류 수정
• 프로필 이미지 업로드 오류 수정
• 채팅방 목록 정렬 오류 수정

더욱 편리해진 직잡을 경험해보세요!',
        'all',
        1,
        80,
        0
      )
    `);
    console.log('✅ 샘플 데이터 삽입 완료!');

    // 3. 확인
    const [rows] = await db.query('SELECT COUNT(*) AS total_notices FROM notice_board');
    console.log(`✅ 총 ${rows[0].total_notices}개의 공지사항이 등록되었습니다.`);

    process.exit(0);
  } catch (error) {
    console.error('❌ 테이블 생성 실패:', error);
    process.exit(1);
  }
}

createNoticeBoardTable();
