// ocr.js
const express = require('express');
const router = express.Router();              // ✅ 먼저 선언해야 합니다!

const fetch = require('node-fetch');          // Node18 이상이면 글로벌 fetch 써도 됨 (v2 권장)
const FormData = require('form-data');
const axios = require('axios');
const AWS = require('aws-sdk');
const { v4: uuidv4 } = require('uuid');
const db = require('./db');

const {
  AWS_ACCESS_KEY_ID,
  AWS_SECRET_ACCESS_KEY,
  AWS_REGION,
  S3_BUCKET_NAME3,       // 기존 프로필/이미지 버킷 재사용
  NCP_INVOKE_URL,
  NCP_OCR_SECRET,
} = process.env;

// (경고는 무시 가능) v2 클라이언트 설정
AWS.config.update({
  accessKeyId: AWS_ACCESS_KEY_ID,
  secretAccessKey: AWS_SECRET_ACCESS_KEY,
  region: AWS_REGION || 'ap-northeast-2',
});
const s3 = new AWS.S3();

console.log('[S3] region=', AWS_REGION, ' bucket=', S3_BUCKET_NAME3);

// ---------- 공용 헬퍼 ----------
function stripLeadingLabel(s) {
  if (!s) return '';
  // 1) 모든 공백(전각 포함) 제거
  let t = String(s).trim().replace(/[\s\u3000]+/g, '');
  // 2) 선두 라벨 + 구분자 제거
  t = t.replace(/^(상호|법인명(?:\(단체명\))?|업체명|대표자|대표자명|사업자등록번호|사업자번호|사업장소재지|소재지|주소|개업연월일|개업일)[:：·•-]*/iu, '');
  return t;
}



// ---------- 공용 헬퍼 ----------
function buildProofKey(corpId, originalName) {
  const ts = Date.now();
  const safeBase = String(originalName || 'proof')
    .replace(/[^\w.\-()]/g, '_')
    .replace(/\.[^.]+$/, '');
  const ext = (originalName || 'bin').split('.').pop().toLowerCase();
  return `company/proof/${corpId}/${corpId}-${ts}-${uuidv4()}-${safeBase}-original.${ext}`;
}

function getPresignedUrl_corp(s3Key) {
  if (!s3Key) return null;
  try {
    return s3.getSignedUrl('getObject', {
      Bucket: S3_BUCKET_NAME3,
      Key: s3Key,
      Expires: 3600,
    });
  } catch (e) {
    console.error('[presigned ERROR]', e);
    return null;
  }
}

function normalizeDate(s) {
  if (!s) return null;
  const m = String(s).match(/(\d{4})[./년-]?\s?(\d{1,2})[./월-]?\s?(\d{1,2})/);
  if (!m) return null;
  const [_, y, mo, d] = m;
  return `${y}${mo.padStart(2,'0')}${d.padStart(2,'0')}`;
}

// ⛔️ 같은 IP의 연속 OCR 요청 방어 (예: 8초)
const lastOcrCallByIp = new Map();
function isThrottled(ip, ms = 8000) {
  const now = Date.now();
  const last = lastOcrCallByIp.get(ip) || 0;
  const ok = (now - last) >= ms;
  if (ok) lastOcrCallByIp.set(ip, now);
  return !ok;
}

// ---------- 라우트: 파일 업로드 (DB에 즉시 반영하지 않음) ----------
router.post('/uploadProof', async (req, res) => {
  try {
    if (!req.files || !req.files.file) {
      return res.status(400).json({ success:false, message:'file 필수' });
    }
    const file = req.files.file;
    const corpId = (req.body.corpId || '').toString(); // (옵션) 추후 검증용으로만 사용

    const s3Key = buildProofKey(corpId || 'anon', file.name);

    await s3.upload({
      Bucket: S3_BUCKET_NAME3,
      Key: s3Key,
      Body: file.data,
      ContentType: file.mimetype || 'application/octet-stream',
    }).promise();

    // ✅ 변경점: 여기서는 DB에 쓰지 않음. (최종 가입 단계에서 기록)
    const url = getPresignedUrl_corp(s3Key);
    return res.json({ success:true, s3Key, url });
  } catch (err) {
    console.error('[uploadProof ERROR]', err);
    return res.status(500).json({ success:false, message:'서버 오류(uploadProof)' });
  }
});


// ---------- 라우트: 원격 URL로 CLOVA OCR ----------
router.post('/inferByUrl', async (req, res) => {
  try {
    // ✅ 실 IP + Throttle
    const realIp = (req.headers['x-forwarded-for'] || req.ip || '')
      .toString().split(',')[0].trim();
    if (isThrottled(realIp, 8000)) {
      return res.status(429).json({ success:false, message:'요청이 너무 빠릅니다. 잠시 후 다시 시도해주세요.' });
    }

    const { corpId, fileUrl } = req.body || {};
    if (!corpId || !fileUrl) {
      return res.status(400).json({ success:false, message:'corpId, fileUrl 필수' });
    }
    if (!NCP_INVOKE_URL || !NCP_OCR_SECRET) {
      return res.status(500).json({ success:false, message:'OCR 환경변수 미설정' });
    }

    // 1) 원격 파일 바이트
    const fileResp = await axios.get(fileUrl, { responseType: 'arraybuffer' });
    const buffer = Buffer.from(fileResp.data);

    // 2) CLOVA 템플릿 OCR 호출
    const OCR_URL    = (process.env.NCP_INVOKE_URL  || '').trim();
    const OCR_SECRET = (process.env.NCP_OCR_SECRET || '').trim();
    const TEMPLATE_ID = (process.env.NCP_TEMPLATE_ID || req.body.templateId || '').trim();
    if (!OCR_URL || !OCR_SECRET) {
      return res.status(500).json({ success:false, message:'OCR 환경변수 미설정' });
    }
    if (!TEMPLATE_ID) {
      return res.status(400).json({ success:false, message:'templateId 미설정(.env NCP_TEMPLATE_ID 또는 body.templateId)' });
    }

    const ct = (fileResp.headers['content-type'] || '').toLowerCase();
    let format = 'jpg';
    if (ct.includes('pdf') || /\.pdf($|\?)/i.test(fileUrl)) format = 'pdf';
    else if (ct.includes('png') || /\.png($|\?)/i.test(fileUrl)) format = 'png';

    const ts = Date.now();
    const payload = {
      version: 'V2',
      requestId: String(ts),
      timestamp: ts,
      templateIds: [TEMPLATE_ID],
      images: [{ format, name: 'bizcert', data: buffer.toString('base64') }]
    };

    try {
      const u = new URL(OCR_URL);
      console.log('[OCR CALL]', 'host=', u.host, 'path=', u.pathname,
        'secret.mask=', OCR_SECRET.slice(0,4)+'•••'+OCR_SECRET.slice(-4),
        'templateId=', TEMPLATE_ID);
    } catch (_) {}

    const ocrResp = await axios.post(OCR_URL, payload, {
      headers: { 'Content-Type': 'application/json', 'X-OCR-SECRET': OCR_SECRET },
      timeout: 15000
    });

    const json = ocrResp.data;
    const fields = json?.images?.[0]?.fields || [];
    const get = (label) => fields.find(f => (f.name || '').trim() === label)?.inferText || null;

    const name  = get('상호') || get('법인명') || get('업체명') || null;
    const owner = get('대표자') || get('대표자명') || null;

    // 사업자번호
    let bizNoRawStr = stripLeadingLabel(get('사업자등록번호') || get('사업자 번호') || '');
    if (!bizNoRawStr) {
      const joinedText = (fields.map(f => f.inferText).join(' ') || '').trim();
      const m = joinedText.match(/(\d{3})[^\d]?(\d{2})[^\d]?(\d{5})/);
      if (m) bizNoRawStr = `${m[1]}-${m[2]}-${m[3]}`;
    }
    const bizOnlyDigits = (bizNoRawStr || '').replace(/\D/g, '');
    const bizNo = bizOnlyDigits.length === 10 ? bizOnlyDigits : null;

    // 주소
    const address = get('소재지') || get('사업장 소재지') || get('주소') || null;

    // ✅ 라인 정렬 + 라벨 제거
    function _v(f) {
      const v = f?.boundingPoly?.vertices?.[0] || {};
      return { x: Number(v.x || 0), y: Number(v.y || 0) };
    }
    const orderedLines = (fields || [])
      .map(f => {
        const t = String(f?.inferText || '').trim();
        const { x, y } = _v(f);
        return { t, x, y };
      })
      .filter(o => o.t)
      .sort((a, b) => (a.y - b.y) || (a.x - b.x))
      .map(o => stripLeadingLabel(o.t));

    return res.json({
      success: true,
      data: { name, owner, bizNo, bizNoRaw: bizNoRawStr, address, lines: orderedLines, fileUrl }
    });
  } catch (err) {
    console.error('[inferByUrl ERROR]', err);
    return res.status(500).json({ success:false, message:'서버 오류(inferByUrl)' });
  }
});

module.exports = router;                 // ✅ 꼭 필요!
