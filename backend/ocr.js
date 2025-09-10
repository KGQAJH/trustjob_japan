const express = require('express');
const router = express.Router();
const fetch = require('node-fetch');
const FormData = require('form-data');

// ✅ POST /ocr/infer : 사업자등록증 이미지 → CLOVA 템플릿 OCR → 정규화 응답
router.post('/infer', async (req, res) => {
  try {
    // 1) 업로드 파일 검증 (express-fileupload 사용 가정)
    if (!req.files || !req.files.file) {
      return res.status(400).json({ success: false, message: 'file 필드는 필수입니다.' });
    }
    const file = req.files.file;

    // 2) CLOVA infer 요청 바디 (multipart)
    const form = new FormData();
    form.append('message', JSON.stringify({
      version: 'V2',
      requestId: Date.now().toString(),
      timestamp: Date.now(),
    }));
    form.append('file', file.data, { filename: file.name, contentType: file.mimetype });

    // 3) 인증 헤더 (템플릿용은 X-OCR-SECRET 하나면 충분)
    const headers = {
      ...form.getHeaders(),
      'X-OCR-SECRET': process.env.NCP_OCR_SECRET,
    };

    // 4) 템플릿 infer URL (.env에서 주입)
    const inferUrl = process.env.NCP_INVOKE_URL;
    if (!inferUrl) {
      return res.status(500).json({ success: false, message: '서버 설정 오류: NCP_INVOKE_URL 미설정' });
    }
    if (!process.env.NCP_OCR_SECRET) {
      return res.status(500).json({ success: false, message: '서버 설정 오류: NCP_OCR_SECRET 미설정' });
    }

    // 5) CLOVA 호출
    const resp = await fetch(inferUrl, { method: 'POST', headers, body: form });
    const rawText = await resp.text(); // 실패 시에도 body를 로깅할 수 있게 text로 먼저 받음

    if (!resp.ok) {
      return res.status(resp.status).json({
        success: false,
        message: 'CLOVA OCR 호출 실패',
        detail: rawText?.slice(0, 500),
      });
    }

    const json = JSON.parse(rawText);

    // 6) 템플릿 필드 → 통일 포맷 매핑
    const fields = json?.images?.[0]?.fields || [];
    const get = (label) =>
      fields.find(f => (f.name || '').trim() === label)?.inferText || null;

    const name =
      get('상호') || get('법인명') || get('업체명') || null;
    const owner =
      get('대표자') || get('대표자명') || null;
    const rawBiz =
      (get('사업자등록번호') || get('사업자 번호') || '').replace(/\D/g, '');
    const address =
      get('소재지') || get('사업장 소재지') || get('주소') || null;
    const openRaw =
      get('개업연월일') || get('개업일') || null;

    const bizNo = rawBiz && rawBiz.length === 10 ? rawBiz : null;
    const openDate = normalizeDate(openRaw); // "2024.1.2" → "20240102"

    return res.json({
      success: true,
      data: { name, owner, bizNo, address, openDate },
      // 필요 시 원본 디버깅용:
      // raw: json,
    });
  } catch (err) {
    console.error('[OCR ERROR]', err);
    return res.status(500).json({ success: false, message: '서버 오류(OCR)' });
  }
});

// (선택) 헬스체크
router.get('/health', (_req, res) => {
  const ok = Boolean(process.env.NCP_INVOKE_URL && process.env.NCP_OCR_SECRET);
  return res.json({ success: ok });
});

function normalizeDate(s) {
  if (!s) return null;
  const m = String(s).match(/(\d{4})[./년-]?\s?(\d{1,2})[./월-]?\s?(\d{1,2})/);
  if (!m) return null;
  const [_, y, mo, d] = m;
  return `${y}${mo.padStart(2,'0')}${d.padStart(2,'0')}`;
}

module.exports = router;
