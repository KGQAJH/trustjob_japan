// post_ads.js
const express = require('express');
const router = express.Router();
const db = require('./db');

const BASE_URL = process.env.BASE_URL || 'http://15.165.253.125:3000';
const FALLBACK_IMAGE_PATH = process.env.OVERLAY_IMAGE_PATH || '/static/ads/over_ads.png';
const DEFAULT_TTL_HOURS = parseInt(process.env.OVERLAY_TTL_HOURS || '24', 10); // overlay 호환용
const VERSION = process.env.OVERLAY_VERSION || null;

const useKstNow = (process.env.DB_TIMEZONE_KST || '').toString().trim() === '1';
const NOW_EXPR = useKstNow
  ? "CONVERT_TZ(NOW(), @@session.time_zone, '+09:00')"
  : "NOW()";

const makeAbsolute = (url) => {
  if (!url) return null;
  if (/^https?:\/\//i.test(url)) return url;
  const sep = url.startsWith('/') ? '' : '/';
  return `${BASE_URL}${sep}${url}`;
};

const rowToPayload = (row) => ({
  id: row.id,
  ads_type: row.ads_type,                 // overlay | big | panel | item
  target_component: row.target_component ?? null,  // big_ads | big_ads2 | big_ads3 | all
  image_url: makeAbsolute(row.image_url),
  title: row.title,
  summary: row.summary ?? null,                      // DB에 summary 컬럼이 없으므로 null로 통일
  title_color: row.title_color,
  title_font_size: Number(row.title_font_size),
  summary_color: row.summary_color,
  summary_font_size: Number(row.summary_font_size),
  font_bg_color: row.font_bg_color,
  font_bg_opacity: Number(row.font_bg_opacity),
  start_at: row.start_at,
  end_at: row.end_at,
  act_type: row.act_type ?? null,         // url | route | null
  action: row.action ?? null,             // 링크 또는 라우트(또는 null)
  shadow: !!row.shadow,
});

/**
 * GET /post-ads
 * 공용 리스트 조회
 *   - ?type=overlay|big|panel|item (옵션)
 *   - ?target=big_ads|big_ads2|big_ads3 (옵션)
 *   - ?active=1|0 (기본 1 → 현재 시간(start_at~end_at) 범위만)
 *   - ?limit=10 (1~50)
 *   - ?offset=0
 *   - ?order=recent|oldest|id  (기본 recent → start_at DESC)
 */
router.get('/', async (req, res) => {
  try {
    const type = (req.query.type || '').trim().toLowerCase();          // optional
    const target = (req.query.target || '').trim().toLowerCase();      // optional: big_ads, big_ads2, big_ads3
    const limit = Math.max(1, Math.min(parseInt(req.query.limit || '10', 10), 50));
    const offset = Math.max(0, parseInt(req.query.offset || '0', 10));
    const activeOnly = (req.query.active ?? '1') === '1';
    const order = (req.query.order || 'recent').toLowerCase();

    let orderBy = 'display_order ASC, start_at DESC';
    if (order === 'oldest') orderBy = 'display_order ASC, start_at ASC';
    if (order === 'id') orderBy = 'display_order ASC, id DESC';
    if (order === 'recent') orderBy = 'display_order ASC, start_at DESC';

    const where = [];
    const params = [];

    if (type) {
      where.push('ads_type = ?');
      params.push(type);
    }

    // target_component 필터링: 특정 컴포넌트 or 'all'
    if (target) {
      where.push('(target_component = ? OR target_component = ?)');
      params.push(target, 'all');
    }

    if (activeOnly) {
      where.push(`${NOW_EXPR} BETWEEN start_at AND end_at`);
    }

    const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
    const sql = `
      SELECT
        id, ads_type, target_component, image_url, title, summary,
        title_color, title_font_size,
        summary_color, summary_font_size,
        font_bg_color, font_bg_opacity,
        start_at, end_at,
        act_type, action,
        shadow
      FROM post_ads
      ${whereSql}
      ORDER BY ${orderBy}
      LIMIT ? OFFSET ?
    `;

    params.push(limit, offset);

    const [rows] = await db.query(sql, params);
    const items = rows.map(rowToPayload);

    res.json({
      items,
      count: items.length,
      now: new Date().toISOString(),
      version: VERSION,
    });
  } catch (e) {
    console.error('[post-ads] error', e);
    res.status(500).json({ items: [], count: 0 });
  }
});

/**
 * GET /post-ads/overlay
 * overlay 단건(가장 최근 시작) 조회 — 기존(단건) 응답포맷과 호환
 *  { enabled, ad, ttlHours, version, fallbackImageUrl? }
 */
router.get('/overlay', async (_req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT
        id, ads_type, target_component, image_url, title, summary,
        title_color, title_font_size,
        summary_color, summary_font_size,
        font_bg_color, font_bg_opacity,
        start_at, end_at,
        act_type, action,
        shadow
      FROM post_ads
      WHERE ads_type = 'overlay' AND ${NOW_EXPR} BETWEEN start_at AND end_at
      ORDER BY start_at DESC
      LIMIT 1
    `);

    if (!rows || rows.length === 0) {
      const base = `${BASE_URL}${FALLBACK_IMAGE_PATH}`;
      const imageUrl = VERSION ? `${base}?v=${encodeURIComponent(VERSION)}` : base;
      return res.json({
        enabled: false,
        ad: null,
        ttlHours: DEFAULT_TTL_HOURS,
        version: VERSION,
        fallbackImageUrl: imageUrl,
      });
    }

    const ad = rowToPayload(rows[0]);

    return res.json({
      enabled: true,
      ad,
      ttlHours: DEFAULT_TTL_HOURS,
      version: VERSION,
    });
  } catch (e) {
    console.error('[post-ads/overlay] error', e);
    res.status(500).json({ enabled: false });
  }
});

module.exports = router;
