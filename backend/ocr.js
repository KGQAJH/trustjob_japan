// ocr.js (일부)
const express = require('express');
const router = express.Router();
const fetch = require('node-fetch');
const FormData = require('form-data');
const axios = require('axios'); // 원격 파일 가져오기용

router.post('/inferByUrl', async (req, res) => {
  try {
    const { corpId, fileUrl } = req.body || {};
    if (!corpId || !fileUrl) {
      return res.status(400).json({ success:false, message:'corpId, fileUrl 필수' });
    }

    // 1) 원격 파일 가져오기
    const fileResp = await axios.get(fileUrl, { responseType: 'arraybuffer' });
    const buffer = Buffer.from(fileResp.data);
    const contentType = fileResp.headers['content-type'] || 'application/octet-stream';

    // 2) CLOVA OCR 호출 (기존 infer 로직과 동일)
    const ts = Date.now();
    const form = new FormData();
    form.append('message', JSON.stringify({
      version: 'V2',
      requestId: ts.toString(),
      timestamp: ts,
    }));
    form.append('file', buffer, { filename: 'proof.jpg', contentType });

    const headers = {
      ...form.getHeaders(),
      'X-OCR-SECRET': process.env.NCP_OCR_SECRET,
    };
    const inferUrl = process.env.NCP_INVOKE_URL;
    if (!inferUrl || !process.env.NCP_OCR_SECRET) {
      return res.status(500).json({ success:false, message:'OCR 환경변수 미설정' });
    }

    const ocrResp = await fetch(inferUrl, { method:'POST', headers, body: form });
    const rawText = await ocrResp.text();
    if (!ocrResp.ok) {
      return res.status(ocrResp.status).json({ success:false, message:'CLOVA 호출 실패', detail: rawText?.slice(0,500) });
    }
    const json = JSON.parse(rawText);
    const fields = json?.images?.[0]?.fields || [];
    const get = (label) => fields.find(f => (f.name || '').trim() === label)?.inferText || null;

    const name   = get('상호')   || get('법인명') || get('업체명') || null;
    const owner  = get('대표자') || get('대표자명') || null;
    const rawBiz = (get('사업자등록번호') || get('사업자 번호') || '').replace(/\D/g,'');
    const address= get('소재지') || get('사업장 소재지') || get('주소') || null;
    const openRaw= get('개업연월일') || get('개업일') || null;

    const bizNo = rawBiz && rawBiz.length === 10 ? rawBiz : null;
    const openDate = normalizeDate(openRaw);

    return res.json({
      success:true,
      data:{ name, owner, bizNo, address, openDate, fileUrl }
    });
  } catch (err) {
    console.error('[inferByUrl ERROR]', err);
    return res.status(500).json({ success:false, message:'서버 오류(inferByUrl)' });
  }
});

function normalizeDate(s) {
  if (!s) return null;
  const m = String(s).match(/(\d{4})[./년-]?\s?(\d{1,2})[./월-]?\s?(\d{1,2})/);
  if (!m) return null;
  const [_, y, mo, d] = m;
  return `${y}${mo.padStart(2,'0')}${d.padStart(2,'0')}`;
}

module.exports = router;
