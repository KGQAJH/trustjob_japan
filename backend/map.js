// map.js - Enhanced version with better error handling
require('dotenv').config();

const express = require('express');
const router = express.Router();
const fetch = (...args) => import('node-fetch').then(({ default: f }) => f(...args));

const NCP_HOST = 'https://maps.apigw.ntruss.com';

// --- env 검증 & 정규화 ---
function getNcpCreds() {
  const id = (process.env.NCP_KEY_ID || '').trim();
  const key = (process.env.NCP_KEY || '').trim();
  
  console.log(`[DEBUG] NCP_KEY_ID exists: ${!!id}, length: ${id.length}`);
  console.log(`[DEBUG] NCP_KEY exists: ${!!key}, length: ${key.length}`);
  console.log(`[DEBUG] Full NCP_KEY_ID: "${id}"`);
  console.log(`[DEBUG] Full NCP_KEY: "${key}"`);
  console.log(`[DEBUG] NCP_KEY first 10 chars: "${key.substring(0, 10)}"`);
  console.log(`[DEBUG] Expected NCP_KEY prefix: "HN1lmTVnhR"`);
  
  if (!id || !key) {
    throw new Error('NCP_KEY_ID / NCP_KEY is required (check PM2 env or .env)');
  }
  return { id, key };
}

// --- 공통 fetch 유틸 (로깅 포함) ---
async function passthrough(res, url, headers) {
  console.log(`[DEBUG] Request URL: ${url}`);
  console.log(`[DEBUG] Request Headers:`, JSON.stringify(headers, null, 2));
  
  const r = await fetch(url, { 
    headers: { 
      Accept: 'application/json', 
      ...headers 
    } 
  });
  
  const raw = await r.text();

  // 상세한 디버그용 로깅
  console.log(`[map] ${url}`);
  console.log(`[map] Status: ${r.status}`);
  console.log(`[map] Content-Type: ${r.headers.get('content-type')}`);
  console.log(`[map] Trace-ID: ${r.headers.get('x-ncp-trace-id')}`);
  console.log(`[map] Raw Response: ${raw}`);

  // 에러 응답인 경우 추가 로깅
  if (r.status >= 400) {
    console.error(`[ERROR] NCP API Error - Status: ${r.status}`);
    console.error(`[ERROR] Response Body: ${raw}`);
    
    try {
      const errorObj = JSON.parse(raw);
      console.error(`[ERROR] Parsed Error:`, JSON.stringify(errorObj, null, 2));
    } catch (parseErr) {
      console.error(`[ERROR] Could not parse error response as JSON`);
    }
  }

  // NCP 응답을 그대로 전달 (래핑 X)
  res
    .status(r.status)
    .type(r.headers.get('content-type') || 'application/json')
    .send(raw);
}

// API 키 테스트 엔드포인트 추가
router.get('/test-credentials', async (req, res) => {
  try {
    const { id, key } = getNcpCreds();
    
    // 간단한 테스트 요청으로 API 키 유효성 확인
    const testUrl = `${NCP_HOST}/map-geocode/v2/geocode?query=서울시청`;
    const testHeaders = {
     'x-ncp-apigw-api-key-id': id,
     'x-ncp-apigw-api-key': key,
    };
    
    console.log(`[TEST] Testing credentials with URL: ${testUrl}`);
    
    const r = await fetch(testUrl, { 
      headers: { 
        Accept: 'application/json', 
        ...testHeaders 
      } 
    });
    
    const responseText = await r.text();
    
    res.json({
      status: r.status,
      statusText: r.statusText,
      headers: {
        contentType: r.headers.get('content-type'),
        traceId: r.headers.get('x-ncp-trace-id')
      },
      body: responseText,
      credentials: {
        keyIdLength: id.length,
        keyLength: key.length,
        keyIdPrefix: id.substring(0, 3) + '***'
      }
    });
    
  } catch (e) {
    console.error('[map/test-credentials] error:', e);
    res.status(500).json({ error: String(e) });
  }
});

// 주소 → 좌표
router.get('/geocode', async (req, res) => {
  try {
    const q = (req.query.q || '').toString();
    if (!q) return res.status(400).json({ error: 'q required' });

    const { id, key } = getNcpCreds();
    const url = `${NCP_HOST}/map-geocode/v2/geocode?query=${encodeURIComponent(q)}`;

    await passthrough(res, url, {
     'x-ncp-apigw-api-key-id': id,
     'x-ncp-apigw-api-key': key,
    });
  } catch (e) {
    console.error('[map/geocode] error:', e);
    res.status(500).json({ error: String(e) });
  }
});

// 좌표 → 주소 (경도,위도)
router.get('/reverse', async (req, res) => {
  try {
    const lon = (req.query.lon || '').toString();
    const lat = (req.query.lat || '').toString();
    if (!lon || !lat) return res.status(400).json({ error: 'lon,lat required' });

    const { id, key } = getNcpCreds();
    const url = `${NCP_HOST}/map-reversegeocode/v2/gc?coords=${lon},${lat}&sourcecrs=epsg:4326&orders=roadaddr&output=json`;
    await passthrough(res, url, {
     'x-ncp-apigw-api-key-id': id,
     'x-ncp-apigw-api-key': key,
    });
  } catch (e) {
    console.error('[map/reverse] error:', e);
    res.status(500).json({ error: String(e) });
  }
});

module.exports = router;