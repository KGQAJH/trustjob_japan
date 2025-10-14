require('dotenv').config();
const express = require('express');
const router = express.Router();
const axios = require('axios');

/**
 * Google Vision API를 통한 이미지 검증 엔드포인트
 *
 * POST /vision_api/validate
 * Body: {
 *   imageBase64: string (Base64로 인코딩된 이미지),
 *   imageType: 'id' | 'full' | 'face'
 * }
 *
 * Response: {
 *   success: boolean,
 *   valid: boolean,
 *   message: string,
 *   labels?: string[]
 * }
 */
router.post('/validate', async (req, res) => {
  try {
    const { imageBase64, imageType } = req.body;

    // 입력 검증
    if (!imageBase64 || !imageType) {
      return res.status(400).json({
        success: false,
        message: '이미지 데이터와 타입이 필요합니다.'
      });
    }

    if (!['id', 'full', 'face'].includes(imageType)) {
      return res.status(400).json({
        success: false,
        message: '유효하지 않은 이미지 타입입니다.'
      });
    }

    // Google Vision API 키 확인
    const apiKey = process.env.GOOGLE_VISION_API_KEY;
    if (!apiKey) {
      console.error('❌ GOOGLE_VISION_API_KEY가 환경변수에 설정되지 않았습니다.');
      console.error('❌ .env 파일에 GOOGLE_VISION_API_KEY를 추가해주세요.');
      return res.status(500).json({
        success: false,
        message: '서버 설정 오류가 발생했습니다.',
        errorHint: process.env.NODE_ENV === 'development' ? 'GOOGLE_VISION_API_KEY not set in .env' : undefined
      });
    }

    // Google Vision API 호출
    const visionUrl = `https://vision.googleapis.com/v1/images:annotate?key=${apiKey}`;

    const response = await axios.post(visionUrl, {
      requests: [{
        image: { content: imageBase64 },
        features: [
          { type: 'FACE_DETECTION' },
          { type: 'LABEL_DETECTION' },
          { type: 'OBJECT_LOCALIZATION' }
        ]
      }]
    });

    // API 응답 확인
    if (!response.data || !response.data.responses || response.data.responses.length === 0) {
      return res.status(500).json({
        success: false,
        message: 'Vision API 응답이 유효하지 않습니다.'
      });
    }

    const visionResult = response.data.responses[0];

    // 에러 체크
    if (visionResult.error) {
      console.error('Vision API 오류:', visionResult.error);
      return res.status(500).json({
        success: false,
        message: 'Vision API 처리 중 오류가 발생했습니다.'
      });
    }

    // 라벨 추출
    const labelAnnotations = visionResult.labelAnnotations || [];
    const labels = labelAnnotations.map(annotation =>
      annotation.description.toLowerCase()
    );

    // 이미지 타입별 검증
    let isValid = false;
    let message = '';

    switch (imageType) {
      case 'id':
        // 증명사진: 얼굴이 정면으로 명확히 보이는 프로필, 여권사진 스타일
        isValid = labels.some(label =>
          label.includes('portrait') ||
          label.includes('face') ||
          label.includes('headshot') ||
          label.includes('photo') ||
          label.includes('person')
        );
        message = isValid
          ? '증명사진으로 적합합니다.'
          : '증명사진(정면 얼굴 사진)이 아닙니다.';
        break;

      case 'full':
        // 전신사진
        isValid = labels.some(label =>
          label.includes('person') ||
          label.includes('standing') ||
          label.includes('dress') ||
          label.includes('fashion') ||
          label.includes('clothing') ||
          label.includes('formal wear') ||
          label.includes('suit') ||
          label.includes('body') ||
          label.includes('waist') ||
          label.includes('garment') ||
          label.includes('fashion model') ||
          label.includes('apparel') ||
          label.includes('one-piece')
        );
        message = isValid
          ? '전신 사진으로 적합합니다.'
          : '전신 사진이 아닙니다.';
        break;

      case 'face':
        // 얼굴사진 (완화된 기준)
        isValid = labels.some(label =>
          label.includes('portrait') ||
          label.includes('face') ||
          label.includes('selfie') ||
          label.includes('skin') ||
          label.includes('chin') ||
          label.includes('eyebrow') ||
          label.includes('lip') ||
          label.includes('facial') ||
          label.includes('expression') ||
          label.includes('photo') ||
          label.includes('person') ||
          label.includes('headshot') ||
          label.includes('head')
        );
        message = isValid
          ? '얼굴 사진으로 적합합니다.'
          : '얼굴 중심 사진이 아닙니다.';
        break;

      default:
        message = '알 수 없는 이미지 타입입니다.';
    }

    // 성공 응답
    return res.json({
      success: true,
      valid: isValid,
      message: message,
      labels: labels
    });

  } catch (error) {
    console.error('❌ Vision API 처리 중 오류:', error.message);
    console.error('❌ 에러 스택:', error.stack);
    if (error.response) {
      console.error('❌ Vision API 응답 오류:', error.response.status);
      console.error('❌ Vision API 응답 데이터:', JSON.stringify(error.response.data));
    }

    // 상세 에러는 로그에만, 클라이언트에는 일반적인 메시지만
    return res.status(500).json({
      success: false,
      message: '이미지 검증 중 오류가 발생했습니다.',
      errorDetails: process.env.NODE_ENV === 'development' ? {
        message: error.message,
        status: error.response?.status
      } : undefined
    });
  }
});

module.exports = router;
