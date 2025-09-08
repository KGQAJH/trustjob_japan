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
  const filePath = req.file.path;
  const { requiredDocType } = req.body;

  try {
    const form = new FormData();
    form.append('file', fs.createReadStream(filePath));
    
    // 파일 확장자 감지
    const fileExtension = req.file.originalname.split('.').pop().toLowerCase();
    const format = fileExtension === 'pdf' ? 'pdf' : 'jpg';
    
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
    
    console.log('OCR 요청 시작...');
    
    const ocrResponse = await axios.post(NAVER_OCR_URL, form, {
      headers: {
        ...form.getHeaders(),
        'X-OCR-SECRET': NAVER_OCR_SECRET,
      },
      timeout: 30000
    });

    console.log('OCR 응답 성공:', JSON.stringify(ocrResponse.data, null, 2));

    const fields = ocrResponse.data.images[0].fields;
    const extractedText = fields.map(f => f.inferText).join('').replace(/\s/g, '');

    const docKeywords = {
      "졸업증명서": ["졸업증명서", "학위", "졸업", "총장", "학교"],
      "자격증": ["자격증", "자격번호", "발급기관", "취득"],
    };

    const keywords = docKeywords[requiredDocType];
    const isValid = keywords?.some(keyword => extractedText.includes(keyword)) || false;

    fs.unlinkSync(filePath);

    res.json({ 
      isValid, 
      detectedType: isValid ? requiredDocType : "알 수 없음",
      extractedText: extractedText.substring(0, 100) // 디버그용
    });
  } catch (error) {
    console.error("OCR 처리 오류:", error.response?.data || error.message);
    if (fs.existsSync(filePath)) {
      fs.unlinkSync(filePath);
    }
    res.status(500).json({ isValid: false, error: error.message });
  }
});

module.exports = router;