const db = require('./db');
const fs = require('fs');
const path = require('path');

async function runMigration() {
  console.log('🔄 reports 테이블에 user_id, corp_id 컬럼 추가 시작...');

  try {
    // SQL 파일 읽기
    const sqlPath = path.join(__dirname, 'sql', 'add_user_corp_id_to_reports.sql');
    const sqlContent = fs.readFileSync(sqlPath, 'utf8');

    // SQL 문을 세미콜론으로 분리 (주석과 빈 줄 제거)
    const statements = sqlContent
      .split(';')
      .map(stmt => stmt.trim())
      .filter(stmt => stmt.length > 0 && !stmt.startsWith('--'));

    // 각 SQL 문 실행
    for (let i = 0; i < statements.length; i++) {
      const stmt = statements[i];
      console.log(`\n📝 실행 중 (${i + 1}/${statements.length}):`, stmt.substring(0, 80) + '...');

      try {
        await db.query(stmt);
        console.log(`✅ 성공`);
      } catch (err) {
        // 컬럼이 이미 존재하는 경우 등의 에러는 무시
        if (err.code === 'ER_DUP_FIELDNAME') {
          console.log(`⚠️  컬럼이 이미 존재합니다 (무시됨)`);
        } else if (err.code === 'ER_DUP_KEYNAME') {
          console.log(`⚠️  인덱스가 이미 존재합니다 (무시됨)`);
        } else {
          throw err;
        }
      }
    }

    // 트리거 생성
    console.log('\n📝 트리거 생성 중...');
    const triggerSQL = `
CREATE TRIGGER after_report_insert
AFTER INSERT ON reports
FOR EACH ROW
BEGIN
  DECLARE v_user_id VARCHAR(255);
  DECLARE v_corp_id VARCHAR(255);

  IF NEW.reported_type = 'user' THEN
    SET v_user_id = NEW.reported_id;
    SET v_corp_id = NULL;
  ELSE
    SET v_user_id = NULL;
    SET v_corp_id = NEW.reported_id;
  END IF;

  INSERT INTO report_counts (target_type, target_id, user_id, corp_id, report_count, is_hidden)
  VALUES (NEW.reported_type, NEW.reported_id, v_user_id, v_corp_id, 1, FALSE)
  ON DUPLICATE KEY UPDATE
    report_count = report_count + 1,
    is_hidden = IF(report_count + 1 >= 5, TRUE, is_hidden),
    hidden_at = IF(report_count + 1 >= 5 AND hidden_at IS NULL, NOW(), hidden_at);
END
`;

    try {
      await db.query(triggerSQL);
      console.log('✅ 트리거 생성 성공');
    } catch (err) {
      if (err.code === 'ER_TRG_ALREADY_EXISTS') {
        console.log('⚠️  트리거가 이미 존재합니다 (무시됨)');
      } else {
        console.error('❌ 트리거 생성 실패:', err.message);
        throw err;
      }
    }

    // reports 테이블 데이터 확인
    const [rows] = await db.query(`
      SELECT
        report_id,
        reporter_type,
        reporter_id,
        reported_type,
        reported_id,
        user_id,
        corp_id,
        reason,
        created_at
      FROM reports
      LIMIT 5
    `);

    console.log('\n📊 reports 테이블 - 업데이트된 데이터 샘플:');
    console.table(rows);

    // reports 테이블 통계 확인
    const [stats] = await db.query(`
      SELECT
        COUNT(*) as total,
        SUM(CASE WHEN user_id IS NOT NULL THEN 1 ELSE 0 END) as with_user_id,
        SUM(CASE WHEN corp_id IS NOT NULL THEN 1 ELSE 0 END) as with_corp_id
      FROM reports
    `);

    console.log('\n📈 reports 테이블 통계:');
    console.table(stats);

    // report_counts 테이블 데이터 확인
    const [countRows] = await db.query(`
      SELECT
        target_type,
        target_id,
        user_id,
        corp_id,
        report_count,
        is_hidden,
        hidden_at
      FROM report_counts
      LIMIT 5
    `);

    console.log('\n📊 report_counts 테이블 - 업데이트된 데이터 샘플:');
    console.table(countRows);

    // report_counts 테이블 통계 확인
    const [countStats] = await db.query(`
      SELECT
        COUNT(*) as total,
        SUM(CASE WHEN user_id IS NOT NULL THEN 1 ELSE 0 END) as with_user_id,
        SUM(CASE WHEN corp_id IS NOT NULL THEN 1 ELSE 0 END) as with_corp_id,
        SUM(CASE WHEN is_hidden = TRUE THEN 1 ELSE 0 END) as hidden_count
      FROM report_counts
    `);

    console.log('\n📈 report_counts 테이블 통계:');
    console.table(countStats);

    console.log('\n✅ 마이그레이션 완료!');
    process.exit(0);
  } catch (error) {
    console.error('\n❌ 오류 발생:', error);
    process.exit(1);
  }
}

// 실행
runMigration();
