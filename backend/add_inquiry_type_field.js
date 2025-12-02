const pool = require('./db');

async function addInquiryTypeField() {
  const conn = await pool.getConnection();
  try {
    console.log('Adding inquiry_type column to questions table...');

    // inquiry_type 컬럼 추가
    await conn.query(`
      ALTER TABLE questions
      ADD COLUMN inquiry_type VARCHAR(50) DEFAULT '일반문의' AFTER email
    `);

    console.log('✅ inquiry_type column added successfully');

    // 테이블 구조 확인
    const [columns] = await conn.query('DESCRIBE questions');
    console.log('\n현재 questions 테이블 구조:');
    console.table(columns);

  } catch (err) {
    if (err.code === 'ER_DUP_FIELDNAME') {
      console.log('⚠️ inquiry_type 컬럼이 이미 존재합니다.');

      // 테이블 구조 확인
      const [columns] = await conn.query('DESCRIBE questions');
      console.log('\n현재 questions 테이블 구조:');
      console.table(columns);
    } else {
      console.error('❌ Error:', err.message);
      throw err;
    }
  } finally {
    conn.release();
    process.exit(0);
  }
}

addInquiryTypeField();
