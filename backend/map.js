// routes/geo.js
const express = require('express');
const fetch = require('node-fetch');

const router = express.Router();

// ⛔️ 서버 환경변수로 관리하세요 (process.env.NCP_KEY_ID / NCP_KEY)
const NCP_KEY_ID = process.env.NCP_KEY_ID;
const NCP_KEY    = process.env.NCP_KEY;

const NCP_HOST = 'https://naveropenapi.apigw.ntruss.com';

// 간단 메모리 캐시 (주소→좌표), 필요시 Redis 권장
const cache = new Map();

router.get('/geocode', async (req, res) => {
  const q = req.query.q;
  if (!q) return res.status(400).json({ ok:false, message:'q required' });

  const key = `g:${q}`;
  if (cache.has(key)) return res.json({ ok:true, fromCache:true, data: cache.get(key) });

  const url = `${NCP_HOST}/map-geocode/v2/geocode?query=${encodeURIComponent(q)}`;
  const r = await fetch(url, {
    headers: {
      'X-NCP-APIGW-API-KEY-ID': NCP_KEY_ID,
      'X-NCP-APIGW-API-KEY':    NCP_KEY,
      'Accept': 'application/json',
    }
  });

  const raw = await r.text();
  if (!r.ok) return res.status(r.status).json({ ok:false, raw });

  const json = JSON.parse(raw);
  cache.set(key, json);
  res.json({ ok:true, data: json });
});

router.get('/reverse', async (req, res) => {
  const { lon, lat } = req.query;
  if (!lon || !lat) return res.status(400).json({ ok:false, message:'lon,lat required' });

  const key = `r:${lon},${lat}`;
  if (cache.has(key)) return res.json({ ok:true, fromCache:true, data: cache.get(key) });

  const url = `${NCP_HOST}/map-reversegeocode/v2/gc?coords=${lon},${lat}&orders=addr,roadaddr&output=json`;
  const r = await fetch(url, {
    headers: {
      'X-NCP-APIGW-API-KEY-ID': NCP_KEY_ID,
      'X-NCP-APIGW-API-KEY':    NCP_KEY,
      'Accept': 'application/json',
    }
  });

  const raw = await r.text();
  if (!r.ok) return res.status(r.status).json({ ok:false, raw });

  const json = JSON.parse(raw);
  cache.set(key, json);
  res.json({ ok:true, data: json });
});

module.exports = router;
