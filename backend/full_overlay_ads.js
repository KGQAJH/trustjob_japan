// routes/full_overlay_ads.js
const express = require('express');
const router = express.Router();
const db = require('./db');

const BASE_URL = process.env.BASE_URL || 'http://15.165.253.125:3000';
const FALLBACK_IMAGE_PATH = process.env.OVERLAY_IMAGE_PATH || '/static/ads/over_ads.png';
const TTL_HOURS = parseInt(process.env.OVERLAY_TTL_HOURS || '24', 10);
const VERSION = process.env.OVERLAY_VERSION || null;
const CLICK_URL = process.env.OVERLAY_CLICK_URL || null;

const useKstNow = (process.env.DB_TIMEZONE_KST || '').toString().trim() === '1';
const NOW_EXPR = useKstNow ? "CONVERT_TZ(NOW(), @@session.time_zone, '+09:00')" : "NOW()";

router.get('/', async (_req, res) => {
  try {
    const [rows] = await db.query(
      `
        SELECT
        id, image_url, title,
        title_color, title_font_size,
        summary_color, summary_font_size,
        font_bg_color, font_bg_opacity,
        start_at, end_at
        FROM full_overlay_ads
        WHERE NOW() BETWEEN start_at AND end_at
        ORDER BY start_at DESC
        LIMIT 1
      `
    );

    if (!rows || rows.length === 0) {
      // 현재 노출할 광고 없음 → enabled:false
      const base = `${BASE_URL}${FALLBACK_IMAGE_PATH}`;
      const imageUrl = VERSION ? `${base}?v=${encodeURIComponent(VERSION)}` : base;
      return res.json({
        enabled: false,
        ad: null,
        ttlHours: TTL_HOURS,
        version: VERSION,
        clickUrl: CLICK_URL,
        fallbackImageUrl: imageUrl,
      });
    }

    const ad = rows[0];

    // ✅ DB image_url이 상대경로면 절대경로로 변환 (/로 시작하든 말든 모두 커버)
    const makeAbsolute = (url) => {
      if (!url) return null;
      if (/^https?:\/\//i.test(url)) return url;
      const sep = url.startsWith('/') ? '' : '/';
      return `${BASE_URL}${sep}${url}`;
    };

    const payload = {
        id: ad.id,
        image_url: makeAbsolute(ad.image_url),
        title: ad.title,
        summary: ad.summary ?? null, // ← DB에 summary가 없으므로 안전하게 null
        title_color: ad.title_color,
        title_font_size: Number(ad.title_font_size),
        summary_color: ad.summary_color,
        summary_font_size: Number(ad.summary_font_size),
        font_bg_color: ad.font_bg_color,
        font_bg_opacity: Number(ad.font_bg_opacity),
        start_at: ad.start_at,
        end_at: ad.end_at,
    };


    return res.json({
      enabled: true,
      ad: payload,
      ttlHours: TTL_HOURS,
      version: VERSION,
      clickUrl: CLICK_URL,
    });
  } catch (e) {
    console.error('[overlay-ad] error', e);
    return res.status(500).json({ enabled: false });
  }
});

module.exports = router;
