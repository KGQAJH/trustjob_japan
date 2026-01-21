// ocr.js
const express = require('express');
const router = express.Router();              // ✅ 먼저 선언
const fs = require('fs');                       // ✅ fs 모듈 추가

const fetch = require('node-fetch');          // (선택) Node18 이상은 글로벌 fetch 가능
const FormData = require('form-data');
const axios = require('axios');
const AWS = require('aws-sdk');
const crypto = require('crypto');
const uuidv4 = () => crypto.randomUUID();
const db = require('./db');

const {
  AWS_ACCESS_KEY_ID,
  AWS_SECRET_ACCESS_KEY,
  AWS_REGION,
  S3_BUCKET_NAME3,       // 기존 프로필/이미지 버킷 재사용
  NCP_INVOKE_URL,
  NCP_OCR_SECRET,
} = process.env;

// ---------- AWS S3 기본 설정 ----------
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

// ======================================================================
// 업로드: 임시(temp) 경로에 저장만 수행 (DB 반영 X)
// - 프론트는 응답으로 받은 tempId/tempKey를 캐시에 모아두고,
//   "최종 제출" 시 한 번에 서버에 전달하여 승격/DB 반영.
// ======================================================================
router.post('/uploadProof', async (req, res) => {
  try {
    // express-fileupload 기준 (req.files.file)
    if (!req.files || !req.files.file) {
      console.error('[uploadProof ERROR] file 필수');
      return res.status(400).json({ success:false, message:'file 필수' });
    }
    const file = req.files.file;

    // 멀티파트에서 meta가 문자열 JSON일 수 있음
    let meta = {};
    if (typeof req.body?.meta === 'string') {
      try { meta = JSON.parse(req.body.meta); } catch (e) {}
    }

    // 1) tempId 확보 (없으면 생성)
    let tempId = meta.tempId || req.body?.tempId;
    if (!tempId) tempId = uuidv4();

    // 2) corpId는 여기서 사용하지 않음 (최종 단계에서만 필요)
    //    하위호환 위해 body.corpId 수신은 허용하되 무시함.
    // const corpId = (req.body.corpId || '').toString();

    // 3) 임시 키로 저장 (DB 저장 금지)
    const ext = (file.name.split('.').pop() || 'bin').toLowerCase();
    const uuidName = `${uuidv4()}.${ext}`;
    const tempKey = `temp/proof/${tempId}/${uuidName}`;   // ✅ 임시 경로 (나중 승격)

    // ✅ useTempFiles: true 옵션 사용 시 file.data가 비어있으므로 tempFilePath 사용
    let fileBody;
    if (file.data && file.data.length > 0) {
      fileBody = file.data;
    } else if (file.tempFilePath) {
      fileBody = fs.readFileSync(file.tempFilePath);
    } else {
      throw new Error('파일 데이터를 찾을 수 없습니다');
    }

    await s3.upload({
      Bucket: S3_BUCKET_NAME3,
      Key: tempKey,
      Body: fileBody,
      ContentType: file.mimetype || 'application/octet-stream',
      ACL: 'private',  // presigned로만 접근하게; 정책에 맞게 조정 가능
    }).promise();

    // 4) (선택) 여기서 OCR을 바로 실행하고 싶다면 아래처럼 수행 가능
    //    현재는 업로드만 하고, OCR은 inferByUrl 등 별도 라우트로 호출하도록 유지
    //    const ocrResult = await runOcrOnS3Key(tempKey);

    // 편의상 presigned URL도 함께 반환 (미리보기 용도)
    const url = s3.getSignedUrl('getObject', {
      Bucket: S3_BUCKET_NAME3,
      Key: tempKey,
      Expires: 60 * 60 // 1시간
    });

    return res.json({
      success: true,
      tempId,
      tempKey,    // 👉 최종 단계에서 승격 대상
      url,        // 👉 미리보기 편의
      // ocr: ocrResult, // OCR을 이 단계에서 했다면 포함
    });
  } catch (err) {
    console.error('[uploadProof ERROR]', err);
    return res.status(500).json({ success:false, message:'서버 오류(uploadProof)' });
  }
});

// ======================================================================
// presigned URL 발급 (corpId로 검색해 company.proof_file의 실제 접근 URL 발급)
// ======================================================================
router.get('/:id/proof-url', async (req, res) => {
  try {
    const id = Number(req.params.id);
    const [[row]] = await db.query('SELECT proof_file FROM company WHERE id = ? LIMIT 1', [id]);

    if (!row || !row.proof_file) {
      return res.status(404).json({ success:false, message:'proof_file 없음' });
    }

    const v = String(row.proof_file);

    // 과거 URL 저장 데이터 호환 (이미 URL이면 그대로 반환)
    if (/^https?:\/\//i.test(v)) {
      return res.json({ success:true, url: v, type: 'url-direct' });
    }

    // s3Key일 경우 presigned 발급
    const url = s3.getSignedUrl('getObject', {
      Bucket: S3_BUCKET_NAME3,
      Key: v,
      Expires: 60 * 60, // 1시간
    });
    return res.json({ success:true, url, type: 'presigned' });
  } catch (e) {
    console.error('[GET /company/:id/proof-url ERROR]', e);
    return res.status(500).json({ success:false, message:'server error' });
  }
});

// ======================================================================
// 원격 URL로 CLOVA OCR (템플릿 기반)
// ======================================================================
router.post('/inferByUrl', async (req, res) => {
  try {
    // ✅ 실 IP + Throttle
    const realIp = (req.headers['x-forwarded-for'] || req.ip || '')
      .toString().split(',')[0].trim();
    if (isThrottled(realIp, 8000)) {
      return res.status(429).json({ success:false, message:'요청이 너무 빠릅니다. 잠시 후 다시 시도해주세요.' });
    }

    const { fileUrl } = req.body || {};
    if (!fileUrl) {
      return res.status(400).json({ success:false, message:'fileUrl 필수' });
    }

    const OCR_URL    = (process.env.NCP_INVOKE_URL  || NCP_INVOKE_URL  || '').trim();
    const OCR_SECRET = (process.env.NCP_OCR_SECRET || NCP_OCR_SECRET || '').trim();
    const TEMPLATE_ID = (process.env.NCP_TEMPLATE_ID || req.body.templateId || '').trim();

    if (!OCR_URL || !OCR_SECRET) {
      return res.status(500).json({ success:false, message:'OCR 환경변수 미설정' });
    }
    if (!TEMPLATE_ID) {
      return res.status(400).json({ success:false, message:'templateId 미설정(.env NCP_TEMPLATE_ID 또는 body.templateId)' });
    }

    // 1) 원격 파일 바이트
    const fileResp = await axios.get(fileUrl, {
      responseType: 'arraybuffer',
      timeout: 10000,
      maxContentLength: 50 * 1024 * 1024, // 50MB
    });

    const buffer = Buffer.from(fileResp.data);

    if (buffer.length === 0) {
      console.error('[inferByUrl ERROR] 다운로드된 파일이 비어있습니다');
      return res.status(400).json({ success:false, message:'다운로드된 파일이 비어있습니다' });
    }

    // 2) 포맷 추정
    const ct = (fileResp.headers['content-type'] || '').toLowerCase();
    let format = 'jpg';
    if (ct.includes('pdf') || /\.pdf($|\?)/i.test(fileUrl)) format = 'pdf';
    else if (ct.includes('png') || /\.png($|\?)/i.test(fileUrl)) format = 'png';

    // 3) CLOVA 템플릿 OCR 호출
    const ts = Date.now();
    const base64Data = buffer.toString('base64');

    const payload = {
      version: 'V2',
      requestId: String(ts),
      timestamp: ts,
      templateIds: [TEMPLATE_ID],
      images: [{ format, name: 'bizcert', data: base64Data }]
    };

    const ocrResp = await axios.post(OCR_URL, payload, {
      headers: { 'Content-Type': 'application/json', 'X-OCR-SECRET': OCR_SECRET },
      timeout: 15000
    });

    const json = ocrResp.data;
    const fields = json?.images?.[0]?.fields || [];
    const get = (label) => fields.find(f => (f.name || '').trim() === label)?.inferText || null;

    const name  = get('상호') || get('법인명') || get('업체명') || null;
    // ✅ 대표자 값에서도 레이블 제거 (OCR이 "대표자 홍길동" 형태로 반환하는 경우 대비)
    const rawOwner = get('대표자') || get('대표자명') || null;
    const owner = rawOwner ? stripLeadingLabel(rawOwner).replace(/[\(\（][^)\）]*[\)\）]/g, '').replace(/(직인|도장|印|인)$/g, '').trim() : null;

    // ✅ 디버그 로깅
    console.log('📋 [OCR 추출] rawOwner:', rawOwner, '→ owner:', owner);

    // 사업자번호
    let bizNoRawStr = stripLeadingLabel(get('사업자등록번호') || get('사업자 번호') || '');
    if (!bizNoRawStr) {
      const joinedText = (fields.map(f => f.inferText).join(' ') || '').trim();
      const m = joinedText.match(/(\d{3})[^\d]?(\d{2})[^\d]?(\d{5})/);
      if (m) bizNoRawStr = `${m[1]}-${m[2]}-${m[3]}`;
    }
    const bizOnlyDigits = (bizNoRawStr || '').replace(/\D/g, '');
    const bizNo = bizOnlyDigits.length === 10 ? bizOnlyDigits : null;

    // ✅ 디버그 로깅
    console.log('📋 [OCR 추출] bizNoRaw:', bizNoRawStr, '→ bizNo:', bizNo);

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

module.exports = router; // ✅ 꼭 필요!
