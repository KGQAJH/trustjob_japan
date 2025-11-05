const express = require('express');
const multer = require('multer');
const fs = require('fs');
const axios = require('axios');
const FormData = require('form-data');

const router = express.Router();
const upload = multer({ dest: 'uploads/' });

const NAVER_OCR_URL = 'https://ak61j0jeqg.apigw.ntruss.com/custom/v1/45584/4d26c632f16e46b1aa5c4bd8ab64d963c48cb27cbe3bcbf6b2933fb4cacc0cde/general';
const NAVER_OCR_SECRET = 'dUVJdFh4THdFb3hRb3NhVFFuUVhnUXdpSlRRR3N1WUE=';

router.post('/', upload.single('file'), async (req, res) => {
  let filePath = null;

  try {
    // ✅ 파일 및 필수 파라미터 검증
    if (!req.file) {
      console.error('[ERROR] 파일이 업로드되지 않았습니다');
      return res.status(400).json({ isValid: false, error: '파일이 필요합니다' });
    }

    filePath = req.file.path;
    const { requiredDocType } = req.body;

    console.log(`[INFO] OCR 검증 요청: ${requiredDocType}, 파일: ${req.file.originalname}`);

    if (!requiredDocType) {
      console.error('[ERROR] requiredDocType이 누락되었습니다');
      return res.status(400).json({ isValid: false, error: 'requiredDocType이 필요합니다' });
    }

    // ✅ 파일 스트림 생성
    const form = new FormData();
    form.append('file', fs.createReadStream(filePath));

    // 파일 확장자 감지
    const fileExtension = req.file.originalname.split('.').pop().toLowerCase();
    const format = ['pdf'].includes(fileExtension) ? 'pdf' : 'jpg';

    console.log(`[INFO] 파일 형식: ${format}, 크기: ${req.file.size} bytes`);

    form.append('message', JSON.stringify({
      version: "V2",
      requestId: `req_${Date.now()}`,
      timestamp: Date.now(),
      lang: "ko",
      images: [{
        format: format,
        name: "demo"
      }],
      enableTableDetection: false
    }));

    console.log('[INFO] Naver OCR API 호출 시작...');

    // ✅ 타임아웃을 60초로 증가 (OCR은 시간이 오래 걸림)
    const ocrResponse = await axios.post(NAVER_OCR_URL, form, {
      headers: {
        ...form.getHeaders(),
        'X-OCR-SECRET': NAVER_OCR_SECRET,
      },
      timeout: 60000,  // 60초
      maxContentLength: Infinity,
      maxBodyLength: Infinity
    });

    console.log('[INFO] OCR 응답 성공');

    if (!ocrResponse.data.images || !ocrResponse.data.images[0]) {
      throw new Error('OCR 응답에 이미지 데이터가 없습니다');
    }

    const fields = ocrResponse.data.images[0].fields;

    if (!fields || fields.length === 0) {
      console.log('[WARN] OCR에서 텍스트를 추출하지 못했습니다');
      fs.unlinkSync(filePath);
      return res.json({
        isValid: false,
        detectedType: "텍스트 없음",
        extractedText: ""
      });
    }

    // ✅ 텍스트 추출 (공백 포함/제외 버전 모두 생성)
    const extractedTextWithSpace = fields.map(f => f.inferText).join(' ');
    const extractedText = extractedTextWithSpace.replace(/\s/g, '');

    console.log(`[DEBUG] 추출된 텍스트 (공백 제거): ${extractedText.substring(0, 200)}`);

    const docKeywords = {
      "졸업증명서": ["졸업증명서", "학위", "졸업", "총장", "학교", "대학교", "증명서"],
      "자격증": ["자격증", "자격번호", "발급기관", "취득", "합격"],
    };

    const keywords = docKeywords[requiredDocType];

    if (!keywords) {
      console.error(`[ERROR] 알 수 없는 문서 타입: ${requiredDocType}`);
      fs.unlinkSync(filePath);
      return res.status(400).json({ isValid: false, error: '알 수 없는 문서 타입' });
    }

    // ✅ 키워드 매칭 (대소문자 무시)
    const isValid = keywords.some(keyword => {
      const found = extractedText.includes(keyword);
      console.log(`[DEBUG] 키워드 "${keyword}" 검색: ${found}`);
      return found;
    });

    console.log(`[INFO] OCR 검증 결과: ${isValid} (문서 타입: ${requiredDocType})`);

    fs.unlinkSync(filePath);

    res.json({
      isValid,
      detectedType: isValid ? requiredDocType : "알 수 없음",
      extractedText: extractedText.substring(0, 100) // 디버그용
    });
  } catch (error) {
    console.error("[ERROR] OCR 처리 중 오류 발생:", error.message);
    console.error("[ERROR] Error stack:", error.stack);

    if (error.response) {
      console.error("[ERROR] OCR API 응답 오류:", error.response.data);
      console.error("[ERROR] 상태 코드:", error.response.status);
    }

    if (filePath && fs.existsSync(filePath)) {
      fs.unlinkSync(filePath);
    }

    res.status(500).json({
      isValid: false,
      error: error.message,
      details: error.response?.data || null
    });
  }
});

module.exports = router;