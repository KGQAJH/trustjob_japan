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

// ---------- 라우트: 파일 업로드(기존 career_input0 스타일과 동일 버킷) ----------
router.post('/uploadProof', async (req, res) => {
  try {
    if (!req.files || !req.files.file) {
      return res.status(400).json({ success:false, message:'file 필수' });
    }
    const file = req.files.file; // express-fileupload가 제공
    const corpId = (req.body.corpId || '').toString();
    if (!corpId) return res.status(400).json({ success:false, message:'corpId 필수' });
    if (!S3_BUCKET_NAME3) return res.status(500).json({ success:false, message:'S3_BUCKET_NAME3 미설정' });

    const s3Key = buildProofKey(corpId, file.name);

    await s3.upload({
      Bucket: S3_BUCKET_NAME3,
      Key: s3Key,
      Body: file.data,
      ContentType: file.mimetype || 'application/octet-stream',
    }).promise();

    // 요구사항: company 테이블에만 경로 저장
    await db.query('UPDATE company SET proof_file = ? WHERE id = ?', [s3Key, corpId]);

    const url = getPresignedUrl_corp(s3Key); // 미리보기용 선택
    return res.json({ success:true, s3Key, url });
  } catch (err) {
    console.error('[uploadProof ERROR]', err);
    return res.status(500).json({ success:false, message:'서버 오류(uploadProof)' });
  }
});

// ---------- 라우트: 원격 URL로 CLOVA OCR ----------
router.post('/inferByUrl', async (req, res) => {
  try {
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
    const contentType = fileResp.headers['content-type'] || 'application/octet-stream';

    // 🔸 env 값 트리밍 + 템플릿ID 입력(권장: .env에 NCP_TEMPLATE_ID 넣기)
    const OCR_URL    = (process.env.NCP_INVOKE_URL  || '').trim();
    const OCR_SECRET = (process.env.NCP_OCR_SECRET || '').trim();
    const TEMPLATE_ID = (process.env.NCP_TEMPLATE_ID || req.body.templateId || '').trim();

    if (!OCR_URL || !OCR_SECRET) {
      return res.status(500).json({ success:false, message:'OCR 환경변수 미설정' });
    }
    if (!TEMPLATE_ID) {
      return res.status(400).json({ success:false, message:'templateId 미설정(.env NCP_TEMPLATE_ID 또는 body.templateId)' });
    }

    // 2) CLOVA 템플릿 OCR 호출(JSON Base64)
    const ts = Date.now();
    const base64 = buffer.toString('base64');

    const ct = (fileResp.headers['content-type'] || '').toLowerCase();
    let format = 'jpg';
    if (ct.includes('pdf') || /\.pdf($|\?)/i.test(fileUrl)) format = 'pdf';
    else if (ct.includes('png') || /\.png($|\?)/i.test(fileUrl)) format = 'png';

    const payload = {
      version: 'V2',
      requestId: String(ts),
      timestamp: ts,
      templateIds: [TEMPLATE_ID],                 // ✅ 템플릿 OCR 핵심
      images: [{
        format,
        name: 'bizcert',
        data: base64
      }]
    };

    // (선택) 진단 로그: host/path/secret 마스킹
    try {
      const u = new URL(OCR_URL);
      console.log('[OCR CALL]', 'host=', u.host, 'path=', u.pathname,
                  'secret.mask=', OCR_SECRET.slice(0,4)+'•••'+OCR_SECRET.slice(-4),
                  'templateId=', TEMPLATE_ID);
    } catch (_) {}

    const ocrResp = await axios.post(OCR_URL, payload, {
      headers: {
        'Content-Type': 'application/json',
        'X-OCR-SECRET': OCR_SECRET,               // ✅ 정확한 헤더 키
      },
      timeout: 15000
    });

    const json = ocrResp.data;
    const fields = json?.images?.[0]?.fields || [];

    const get = (label) => fields.find(f => (f.name || '').trim() === label)?.inferText || null;

    const name    = get('상호') || get('법인명') || get('업체명') || null;
    const owner   = get('대표자') || get('대표자명') || null;
    const rawBiz  = (get('사업자등록번호') || get('사업자 번호') || '').replace(/\D/g,'');
    const address = get('소재지') || get('사업장 소재지') || get('주소') || null;
    const openRaw = get('개업연월일') || get('개업일') || null;

    const bizNo   = rawBiz && rawBiz.length === 10 ? rawBiz : null;
    const openDate= normalizeDate(openRaw);

    return res.json({
      success:true,
      data:{ name, owner, bizNo, address, openDate, fileUrl }
    });
  } catch (err) {
    console.error('[inferByUrl ERROR]', err);
    return res.status(500).json({ success:false, message:'서버 오류(inferByUrl)' });
  }
});

module.exports = router;                 // ✅ 꼭 필요!
