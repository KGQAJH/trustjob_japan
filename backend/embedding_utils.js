/**
 * embedding_utils.js - OpenAI 임베딩 기반 유사도 매칭
 *
 * 사용 모델: text-embedding-3-small (1536차원)
 * 비용: $0.00002 / 1K 토큰 (거의 무료)
 */

const crypto = require('crypto');

const OPENAI_API_KEY = process.env.OPENAI_API_KEY;
const EMBEDDING_MODEL = 'text-embedding-3-small';
const EMBEDDING_DIMENSIONS = 1536;

/**
 * 텍스트의 SHA256 해시 생성 (변경 감지용)
 */
function getTextHash(text) {
  return crypto.createHash('sha256').update(text || '').digest('hex');
}

/**
 * OpenAI API로 텍스트 임베딩 생성
 * @param {string} text - 임베딩할 텍스트
 * @returns {Promise<number[]>} - 1536차원 벡터
 */
async function createEmbedding(text) {
  if (!text || text.trim().length === 0) {
    return null;
  }

  if (!OPENAI_API_KEY) {
    console.error('[Embedding] OPENAI_API_KEY가 설정되지 않음');
    return null;
  }

  try {
    const response = await fetch('https://api.openai.com/v1/embeddings', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${OPENAI_API_KEY}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        model: EMBEDDING_MODEL,
        input: text.substring(0, 8000), // 최대 8K 토큰 제한
      }),
    });

    if (!response.ok) {
      const error = await response.text();
      console.error('[Embedding] API 오류:', error);
      return null;
    }

    const data = await response.json();
    return data.data[0].embedding;
  } catch (error) {
    console.error('[Embedding] 요청 실패:', error.message);
    return null;
  }
}

/**
 * 코사인 유사도 계산 (API 호출 없음, 로컬 계산)
 * @param {number[]} vecA - 벡터 A
 * @param {number[]} vecB - 벡터 B
 * @returns {number} - 유사도 (0~1)
 */
function cosineSimilarity(vecA, vecB) {
  if (!vecA || !vecB || vecA.length !== vecB.length) {
    return 0;
  }

  let dotProduct = 0;
  let normA = 0;
  let normB = 0;

  for (let i = 0; i < vecA.length; i++) {
    dotProduct += vecA[i] * vecB[i];
    normA += vecA[i] * vecA[i];
    normB += vecB[i] * vecB[i];
  }

  if (normA === 0 || normB === 0) return 0;

  return dotProduct / (Math.sqrt(normA) * Math.sqrt(normB));
}

/**
 * 유사도를 0~10 점수로 변환
 * 코사인 유사도는 보통 0.5~1.0 범위에 분포
 */
function similarityToScore(similarity) {
  if (similarity <= 0) return 0;
  if (similarity >= 1) return 10;

  // 0.5 이하: 0~2점
  // 0.5~0.7: 2~5점
  // 0.7~0.85: 5~8점
  // 0.85~1.0: 8~10점
  if (similarity < 0.5) {
    return Math.round(similarity * 4);
  } else if (similarity < 0.7) {
    return Math.round(2 + (similarity - 0.5) * 15);
  } else if (similarity < 0.85) {
    return Math.round(5 + (similarity - 0.7) * 20);
  } else {
    return Math.round(8 + (similarity - 0.85) * 13.33);
  }
}

/**
 * 유저 프로필 텍스트 생성 (임베딩용)
 */
function buildUserProfileText(userData) {
  const parts = [];

  // 자기소개
  if (userData.self_intro) {
    parts.push(`자기소개: ${userData.self_intro}`);
  }
  if (userData.self_intro2) {
    parts.push(userData.self_intro2);
  }
  if (userData.self_intro3) {
    parts.push(userData.self_intro3);
  }

  // 직무 경험
  if (userData.job_experience) {
    parts.push(`직무경험: ${userData.job_experience}`);
  }

  // 희망 직종
  if (userData.jobs) {
    parts.push(`희망직종: ${userData.jobs}`);
  }

  // 경력 (배열인 경우)
  if (userData.careers && Array.isArray(userData.careers)) {
    const careerText = userData.careers
      .map(c => `${c.company || ''} ${c.task || ''}`)
      .join(', ');
    if (careerText.trim()) {
      parts.push(`경력: ${careerText}`);
    }
  }

  // 특기
  if (userData.specialty) {
    parts.push(`특기: ${userData.specialty}`);
  }

  return parts.join('\n').trim();
}

/**
 * 기업 프로필 텍스트 생성 (임베딩용)
 */
function buildCorpProfileText(corpData) {
  const parts = [];

  // 회사 소개
  if (corpData.corp_introduce) {
    parts.push(`회사소개: ${corpData.corp_introduce}`);
  }

  // 차별점
  if (corpData.corp_different) {
    parts.push(`차별점: ${corpData.corp_different}`);
  }

  // 인재상/요구사항
  if (corpData.self_intro) {
    parts.push(`인재상: ${corpData.self_intro}`);
  }
  if (corpData.self_intro2) {
    parts.push(corpData.self_intro2);
  }
  if (corpData.self_intro3) {
    parts.push(corpData.self_intro3);
  }

  // 모집 직종
  if (corpData.jobs) {
    parts.push(`모집직종: ${corpData.jobs}`);
  }

  // 요구 경험
  if (corpData.job_experience) {
    parts.push(`요구경험: ${corpData.job_experience}`);
  }

  return parts.join('\n').trim();
}

module.exports = {
  EMBEDDING_MODEL,
  EMBEDDING_DIMENSIONS,
  getTextHash,
  createEmbedding,
  cosineSimilarity,
  similarityToScore,
  buildUserProfileText,
  buildCorpProfileText,
};
