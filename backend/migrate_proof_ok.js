// Migration script to add proof_ok field to Company table
require('dotenv').config();
const db = require('./db');

async function migrate() {
  try {
    console.log('🔄 Starting migration: add proof_ok to company table...');

    // Add proof_ok column
    await db.query(`
      ALTER TABLE company
      ADD COLUMN proof_ok TINYINT DEFAULT 0 AFTER proof_file
    `);
    console.log('✅ Added proof_ok column');

    // Create index
    await db.query(`
      CREATE INDEX idx_proof_ok ON company(proof_ok)
    `);
    console.log('✅ Created index on proof_ok');

    // Update existing records
    await db.query(`
      UPDATE company SET proof_ok = 0 WHERE proof_ok IS NULL
    `);
    console.log('✅ Updated existing records');

    // Verify the change
    const [rows] = await db.query(`
      SELECT COLUMN_NAME, DATA_TYPE, COLUMN_DEFAULT
      FROM INFORMATION_SCHEMA.COLUMNS
      WHERE TABLE_SCHEMA = 'trustjob_db'
      AND TABLE_NAME = 'company'
      AND COLUMN_NAME = 'proof_ok'
    `);

    if (rows.length > 0) {
      console.log('✅ Migration completed successfully!');
      console.log('Column details:', rows[0]);
    } else {
      console.log('❌ Migration verification failed');
    }

    process.exit(0);
  } catch (err) {
    if (err.code === 'ER_DUP_FIELDNAME') {
      console.log('⚠️  Column proof_ok already exists');
      process.exit(0);
    } else {
      console.error('❌ Migration failed:', err);
      process.exit(1);
    }
  }
}

migrate();
