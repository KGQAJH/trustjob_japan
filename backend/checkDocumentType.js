const express = require('express');
const multer = require('multer');
const fs = require('fs');
const axios = require('axios');
const FormData = require('form-data');

const router = express.Router();
const upload = multer({ dest: 'uploads/' });

const NAVER_OCR_URL = 'https://q7un7ok3mn.apigw.ntruss.com/custom/v1/45584/4d26c632f16e46b1aa5c4bd8ab64d963c48cb27cbe3bcbf6b2933fb4cacc0cde/general';  // 실제 URL 입력
const NAVER_OCR_SECRET = 'dUVJdFh4THdFb3hRb3NhVFFuUVhnUXdpSlRRR3N1WUE=';  // 실제 SECRET 입력

router.post('/', upload.single('file'), async (req, res) => {
  const filePath = req.file.path;
  const { requiredDocType } = req.body;

  try {
    const form = new FormData();
    form.append('file', fs.createReadStream(filePath));
    
    form.append(
      'message',
      JSON.stringify({
        version: 'V2',
        requestId: 'sample_id',
        timestamp: new Date().getTime(),
        images: [{ name: 'sample_image', format: 'jpg' }],
      }),
    );
    
    const ocrResponse = await axios.post(NAVER_OCR_URL, form, {
      headers: {
        ...form.getHeaders(),
        'X-OCR-SECRET': NAVER_OCR_SECRET,
      },
    });

    const fields = ocrResponse.data.images[0].fields;
    const extractedText = fields.map(f => f.inferText).join('').replace(/\s/g, '');

    const docKeywords = {
      "졸업증명서": ["졸업증명서", "학위", "졸업일", "총장", "학교명"],
      "자격증": ["자격증", "자격번호", "발급기관", "취득일"],
    };

    const keywords = docKeywords[requiredDocType];
    const isValid = keywords?.some(keyword => extractedText.includes(keyword)) || false;

    fs.unlinkSync(filePath);

    res.json({ isValid, detectedType: isValid ? requiredDocType : "알 수 없음" });
  } catch (error) {
    console.error("OCR 처리 중 오류 발생:", error); // 👈 에러 전체 출력
    fs.unlinkSync(filePath);
    res.status(500).json({ isValid: false, error: error.message });
  }
});

module.exports = router;
