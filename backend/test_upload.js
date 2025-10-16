/**
 * 이미지 업로드 API 테스트 스크립트
 * 실행: node test_upload.js
 */

const axios = require('axios');
const FormData = require('form-data');
const fs = require('fs');
const path = require('path');

async function testImageUpload() {
  console.log('🧪 이미지 업로드 테스트 시작...\n');

  try {
    // 테스트용 이미지 파일 경로 (존재하는 이미지 파일로 변경 필요)
    const testImagePath = path.join(__dirname, 'public', 'test.png');
    
    // 파일이 없으면 에러
    if (!fs.existsSync(testImagePath)) {
      console.error('❌ 테스트 이미지 파일이 없습니다:', testImagePath);
      console.log('💡 public/test.png 파일을 생성하거나 다른 이미지 경로를 사용하세요.');
      return;
    }

    const form = new FormData();
    form.append('image', fs.createReadStream(testImagePath));
    form.append('author_id', '62');
    form.append('author_type', 'user');

    console.log('📤 요청 전송 중...');
    const response = await axios.post(
      'http://15.165.253.125:3000/job_posts/upload-image',
      form,
      {
        headers: form.getHeaders(),
      }
    );

    console.log('✅ 업로드 성공!');
    console.log('응답:', JSON.stringify(response.data, null, 2));
  } catch (error) {
    console.error('❌ 업로드 실패!');
    if (error.response) {
      console.error('상태 코드:', error.response.status);
      console.error('응답 데이터:', error.response.data);
    } else {
      console.error('에러:', error.message);
    }
  }
}

testImageUpload();

