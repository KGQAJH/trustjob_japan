// add_display_order.js - Add display_order column to post_ads table
const db = require('./db');

async function addDisplayOrderColumn() {
  try {
    console.log('Adding display_order column to post_ads table...');

    // Check if column already exists
    const [columns] = await db.query(`
      SHOW COLUMNS FROM post_ads LIKE 'display_order'
    `);

    if (columns.length === 0) {
      // Add display_order column
      await db.query(`
        ALTER TABLE post_ads
        ADD COLUMN display_order TINYINT UNSIGNED DEFAULT 99
        COMMENT '표시 순서 (1-4: 그리드 위치, 99: 미지정)'
        AFTER target_component
      `);
      console.log('✅ display_order column added successfully');
    } else {
      console.log('⚠️  display_order column already exists');
    }

    // Update existing panel ads with sequential order
    const [panelAds] = await db.query(`
      SELECT id FROM post_ads
      WHERE ads_type = 'panel'
      ORDER BY id ASC
    `);

    for (let i = 0; i < panelAds.length; i++) {
      await db.query(`
        UPDATE post_ads SET display_order = ? WHERE id = ?
      `, [i + 1, panelAds[i].id]);
    }

    console.log(`✅ ${panelAds.length} existing panel ads updated with display_order`);

    // Check the results
    const [rows] = await db.query(`
      SELECT id, title, ads_type, display_order
      FROM post_ads
      WHERE ads_type = 'panel'
      ORDER BY display_order ASC
    `);

    console.log('\n현재 패널 광고 목록:');
    rows.forEach(row => {
      console.log(`  - [위치 ${row.display_order}] ${row.title} (ID: ${row.id})`);
    });

    process.exit(0);
  } catch (error) {
    console.error('❌ Error:', error);
    process.exit(1);
  }
}

addDisplayOrderColumn();
