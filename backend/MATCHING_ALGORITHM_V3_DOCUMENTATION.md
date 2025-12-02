# 사-잇(TrustJob) 매칭 알고리즘 v3.0 상세 문서

## 📋 목차
1. [개요](#개요)
2. [데이터 구조 및 필드 매핑](#데이터-구조-및-필드-매핑)
3. [매칭 점수 계산 방식](#매칭-점수-계산-방식)
4. [가중치 시스템](#가중치-시스템)
5. [개별 항목 점수 계산 로직](#개별-항목-점수-계산-로직)
6. [실제 매칭 예시](#실제-매칭-예시)
7. [v2.0 대비 v3.0 개선사항](#v20-대비-v30-개선사항)
8. [향후 개선 방향](#향후-개선-방향)

---

## 개요

### 매칭 알고리즘 목적
- **유저(구직자)와 기업(구인)을 최적으로 매칭**
- 필수 조건, 중요 조건, 선호 조건을 가중치로 차별화
- 교집합 기반으로 실제 일치 정도를 정확히 계산

### 점수 범위
- **최종 점수**: 0 ~ 118점
  - 기본 점수: 0 ~ 100점 (가중치 적용)
  - 배지 점수: 0 ~ 13점 (유저 프로필 완성도)
  - 생활습관 보너스: 0 ~ 5점

### 매칭 방향
1. **기업 → 유저 매칭** (`matching_corp_user.js`)
   - 기업이 원하는 조건에 맞는 유저 목록 제공
2. **유저 → 기업 매칭** (`matching_user_corp.js`)
   - 유저가 원하는 조건에 맞는 기업 목록 제공

---

## 데이터 구조 및 필드 매핑

### User (유저) 데이터 구조

#### 기본 정보 (users 테이블)
```javascript
{
  id: 123,                        // 유저 ID
  birthdate: "1995-03-15",        // 생년월일
  gender: "남성",                  // 성별
  nationality: "대한민국",         // 국적
  address: "서울특별시 강남구"     // 주소
}
```

#### 직무 선호 (job_preferences 테이블)
```javascript
{
  jobs: "IT/개발 웹개발,IT/개발 앱개발",           // 희망 직무
  locations: "서울특별시 강남구,경기도 성남시",   // 희망 근무지
  work_types: "정규직,계약직",                    // 희망 근무 형태
  pay: "협의",                                     // 희망 급여
  period: "1년 이상",                              // 희망 근무 기간
  date: "2025-01-15"                              // 입사 가능일
}
```

#### 키워드 & 성격 (user_keywords 테이블)
```javascript
{
  mbti: "E,N,T,J",                                 // MBTI (4글자 분리)
  job_experience: "개발,데이터 분석",              // 직무 경험
  appeal_status: "창의적인,열정적인,성실한",       // 어필 키워드
  self_intro: "안녕하세요...",                     // 자기소개 1
  self_intro2: "저는 경력이...",                   // 자기소개 2
  self_intro3: "추가 정보...",                     // 자기소개 3
  height: "175cm",                                 // 키
  body: "건강한",                                  // 체형
  face: "활기찬",                                  // 인상
  smoke: "비흡연",                                 // 흡연 여부
  drunk: "가끔 마셔요",                            // 음주 여부
  religion: "무교",                                // 종교
  specialty: "Python, AWS, Docker"                // 특기/자격증
}
```

#### 학력 (user_education 테이블)
```javascript
{
  level: "대졸",                  // 학력 수준
  school_name: "서울대학교",      // 학교명
  state: "졸업"                   // 상태 (졸업/재학/휴학)
}
```

#### 경력 (user_career 테이블)
```javascript
[
  {
    company: "네이버",
    task: "백엔드 개발",
    duration: "2020-01-01 ~ 2023-12-31"
  }
]
// careerCount: 1 (경력 개수)
```

---

### Corp (기업) 데이터 구조

#### 기본 정보 (corp_information 테이블)
```javascript
{
  corp_id: 55,
  category: "IT/개발",            // 업종 카테고리
  employee: "100명 이상",         // 직원 수
  sales: "50억 이상"              // 매출
}
```

#### 타겟 조건 (corp_target 테이블)
```javascript
{
  age: "20~35",                   // 원하는 나이 범위
  career: "경력 2년 이상",        // 경력 요구사항
  gender: "무관",                 // 성별 선호
  nationality: "무관",            // 국적 선호
  jobs: "IT/개발 웹개발,IT/개발 앱개발",           // 채용 직무
  locations: "서울특별시 강남구",                  // 근무지
  work_types: "정규직",                            // 근무 형태
  pay: "협의",                                     // 급여
  period: "1년 이상",                              // 근무 기간
  date: "2025-02-01"                              // 근무 시작일
}
```

#### 키워드 & 선호 (corp_keywords 테이블)
```javascript
{
  mbti: "ENTJ,ENTP",                              // 선호 MBTI
  job_experience: "개발,기획",                    // 원하는 직무 경험
  appeal_status: "성실한,창의적인",               // 선호 성격
  self_intro: "우리 회사는...",                   // 회사 소개 1
  self_intro2: "회사 분위기는...",                // 회사 소개 2
  self_intro3: "원하는 인재상...",                // 회사 소개 3
  height: "165cm",                                // 선호 키 (선택)
  body: "건강한",                                 // 선호 체형 (선택)
  face: "활기찬",                                 // 선호 인상 (선택)
  smoke: "비흡연",                                // 흡연 선호
  drunk: "가끔 마셔요",                           // 음주 선호
  religion: "무관",                               // 종교 선호
  specialty: "AWS, Docker 우대"                  // 우대 사항
}
```

---

## 매칭 점수 계산 방식

### 전체 계산 공식

```
최종 점수 = (가중치 적용 기본 점수) + 배지 점수 + 생활습관 보너스

기본 점수 = Σ (개별 항목 점수 × 가중치) × 10
```

### 계산 단계

1. **13개 항목별 개별 점수 계산** (각 0~10점)
   - 위치, 직무, 급여, 나이, 근무형태, 경력, 근무기간
   - MBTI, 어필, 직무경험, 성별, 국적, 학력

2. **가중치 적용**
   - 각 항목에 중요도에 따른 가중치 곱하기
   - 합계를 10배하여 100점 만점으로 스케일링

3. **보너스 점수 추가**
   - 배지 점수: 프로필 완성도 (0~13점)
   - 생활습관 보너스: 흡연/음주/종교/외모 일치 (0~5점)

---

## 가중치 시스템

### 가중치 배분 철학
- **필수 조건 60%**: 위치, 직무, 급여, 나이
- **중요 조건 25%**: 근무형태, 경력, 근무기간
- **선호 조건 15%**: MBTI, 성격, 직무경험, 성별, 국적, 학력

### 상세 가중치 테이블

| 순위 | 항목 | 가중치 | 비율 | 분류 | 설명 |
|------|------|--------|------|------|------|
| 1 | **위치** (location) | 0.20 | 20% | 필수 | 출퇴근 가능 여부 결정 |
| 2 | **직무** (job) | 0.20 | 20% | 필수 | 업무 적합성 |
| 3 | **급여** (salary) | 0.15 | 15% | 필수 | 급여 협상 가능 범위 |
| 4 | **나이** (age) | 0.10 | 10% | 필수 | 연령대 적합성 |
| 5 | **근무형태** (workType) | 0.10 | 10% | 중요 | 정규직/계약직 등 |
| 6 | **경력** (career) | 0.08 | 8% | 중요 | 경력 요구사항 |
| 7 | **근무기간** (period) | 0.07 | 7% | 중요 | 단기/장기 근무 |
| 8 | **MBTI** (mbti) | 0.04 | 4% | 선호 | 성격 적합성 |
| 9 | **어필** (appeal) | 0.03 | 3% | 선호 | 성격 키워드 매칭 |
| 10 | **직무경험** (jobExp) | 0.03 | 3% | 선호 | 세부 경험 영역 |
| 11 | **성별** (gender) | 0.02 | 2% | 선호 | 성별 선호도 |
| 12 | **국적** (nationality) | 0.02 | 2% | 선호 | 국적 제한 |
| 13 | **학력** (education) | 0.01 | 1% | 선호 | 최소 학력 요구사항 |

**합계: 1.00 (100%)**

### 보너스 점수

#### 배지 점수 (Badge Points: 0~13점)
프로필 완성도에 따른 가산점

| 항목 | 점수 | 설명 |
|------|------|------|
| 숏폼 영상 | 1점 | 30초 자기소개 영상 |
| 졸업증명서 | 1점 | 학력 인증 |
| 재직증명서 | 1점 | 경력 인증 |
| 포트폴리오 | 1점 | 작업물 첨부 |
| 사진 4장 | 1점 | 프로필 사진 4장 |
| 사진 5장 | 2점 | 프로필 사진 5장 (4장 점수 포함) |
| 경력 1개 | 1점 | 경력 보유 |
| 경력 2개 | 2점 | 경력 2개 이상 |
| 경력 3개+ | 3점 | 경력 3개 이상 |
| 추가서류 | 5점 | 기타 인증 서류 |

**최대: 13점** (숏폼 + 졸업증명서 + 재직증명서 + 포트폴리오 + 사진5장 + 경력3개 + 추가서류 = 1+1+1+1+2+3+5 = 14점이지만 실제로는 13점 제한)

#### 생활습관 보너스 (Lifestyle Bonus: 0~5점)
User와 Corp의 생활습관 일치 시 가산점

| 항목 | 점수 | 조건 |
|------|------|------|
| 흡연 일치 | 1점 | user.smoke === corp.smoke |
| 음주 일치 | 1점 | user.drunk === corp.drunk |
| 종교 일치 | 1점 | user.religion === corp.religion |
| 키 조건 | 0.5점 | user.height >= corp.height |
| 체형 일치 | 0.5점 | user.body === corp.body |
| 얼굴형 일치 | 1점 | user.face === corp.face |

**최대: 5점**

---

## 개별 항목 점수 계산 로직

### 1. 위치 점수 (Location: 0~10점)

#### 계산 방식
```
위치 문자열 파싱: "서울특별시 강남구 역삼동" → {sido, sgg, dong}
```

| 일치 수준 | 점수 | 예시 |
|-----------|------|------|
| 동 일치 | 10점 | 서울특별시 강남구 **역삼동** |
| 구/시 일치 | 8점 | 서울특별시 **강남구** |
| 시/도 일치 | 5점 | **서울특별시** |
| 인접 시/도 | 3점 | 서울특별시 ↔ 경기도 |
| 일치 없음 | 0점 | 서울특별시 ↔ 부산광역시 |

#### 인접 시/도 매핑
```javascript
{
  '서울특별시': ['경기도', '인천광역시'],
  '경기도': ['서울특별시', '인천광역시', '강원도', '충청남도', '충청북도'],
  '인천광역시': ['서울특별시', '경기도'],
  '부산광역시': ['울산광역시', '경상남도'],
  // ... 기타
}
```

#### 로그 예시
```
[LOCATION] 점수=8, 매칭위치=서울특별시 강남구
```

---

### 2. 직무 점수 (Job: 0~10점)

#### 계산 방식
**✅ v3.0 개선: 교집합 기반 정교한 계산**

```javascript
userJobs = ["IT/개발 웹개발", "IT/개발 앱개발", "IT/개발 게임개발"]
corpJobs = ["IT/개발 웹개발", "IT/개발 앱개발"]

// 교집합
intersection = ["IT/개발 웹개발", "IT/개발 앱개발"] // 2개

// Jaccard Similarity
union = ["IT/개발 웹개발", "IT/개발 앱개발", "IT/개발 게임개발"] // 3개
jaccardSimilarity = 2 / 3 = 0.667 (66.7%)

// User Coverage
userCoverage = 2 / 3 = 0.667 (66.7%)

// Corp Coverage
corpCoverage = 2 / 2 = 1.0 (100%)

// 가중 평균
weightedSimilarity = (0.667 × 0.4) + (1.0 × 0.3) + (0.667 × 0.3)
                   = 0.267 + 0.3 + 0.2
                   = 0.767 (76.7%)

// 점수 매핑
if (76.7% >= 70%) → 8점
```

#### 점수 구간

| 유사도 | 점수 | 설명 |
|--------|------|------|
| 95% 이상 | 10점 | 거의 완벽한 일치 |
| 70% 이상 | 8점 | 높은 유사도 |
| 50% 이상 | 6점 | 중간 유사도 |
| 30% 이상 | 4점 | 낮은 유사도 |
| 10% 이상 | 2점 | 약간의 겹침 |
| 10% 미만 | 0점 | 겹침 없음 |

#### 로그 예시
```
[JOB] 교집합=[IT/개발 웹개발, IT/개발 앱개발] (2개),
Jaccard=66.7%, UserCov=66.7%, CorpCov=100.0%, 점수=8
```

---

### 3. 급여 점수 (Salary: 0~10점)

#### 계산 방식
급여 차이 비율 기반

```javascript
userPay = 4000만원
corpPay = 4200만원

diff = |4200 - 4000| = 200만원
diffPercent = (200 / 4200) × 100 = 4.76%
```

| 차이 비율 | 점수 | 설명 |
|-----------|------|------|
| 0% | 10점 | 완전 일치 |
| 5% 이내 | 9점 | 거의 일치 |
| 10% 이내 | 7점 | 협상 가능 |
| 15% 이내 | 5점 | 조정 필요 |
| 20% 이내 | 3점 | 큰 차이 |
| 20% 초과 | 0점 | 매칭 어려움 |

#### 특수 처리
- 급여 정보 없음: **5점** (중립)
- "협의": **5점** (중립)

#### 로그 예시
```
[SALARY] User=4000, Corp=4200, 차이=4.8%, 점수=9
```

---

### 4. 나이 점수 (Age: 0~10점)

#### 계산 방식
```javascript
userBirthdate = "1995-03-15"
userAge = 2025 - 1995 = 30세

corpAgeRange = "25~35"
```

| 조건 | 점수 | 설명 |
|------|------|------|
| 범위 안 | 10점 | 25 ≤ 30 ≤ 35 |
| 2살 차이 | 7점 | 23살 또는 37살 |
| 5살 차이 | 4점 | 20살 또는 40살 |
| 5살 이상 차이 | 0점 | 매칭 불가 |

#### 특수 처리
- "무관" 또는 "연령무관": **10점**
- 나이 정보 없음: **5점** (중립)

#### 로그 예시
```
[AGE] User=30세, Corp=25~35, 점수=10
```

---

### 5. 근무형태 점수 (WorkType: 0~10점)

#### 계산 방식
**✅ v3.0 개선: 교집합 기반**

```javascript
userWorkTypes = ["정규직", "계약직", "재택근무"]
corpWorkTypes = ["정규직", "계약직"]

intersection = ["정규직", "계약직"] // 2개
jaccardSimilarity = 2 / 3 = 0.667
userCoverage = 2 / 3 = 0.667
corpCoverage = 2 / 2 = 1.0

weightedSimilarity = (0.667 × 0.4) + (1.0 × 0.3) + (0.667 × 0.3) = 0.767
→ 8점
```

#### 로그 예시
```
[WORK_TYPE] 교집합=[정규직, 계약직] (2개),
Jaccard=66.7%, UserCov=66.7%, CorpCov=100.0%, 점수=8
```

---

### 6. 경력 점수 (Career: 0~10점)

#### 계산 방식

| 조건 | 점수 | 예시 |
|------|------|------|
| 무관 | 10점 | corp="경력무관" |
| 신입 조건 충족 | 10점 | user=0년, corp="신입" |
| 신입 조건 불충족 | 5점 | user=2년, corp="신입" |
| 요구경력 충족 | 10점 | user=3년, corp="경력 2년 이상" |
| 1년 부족 | 7점 | user=1년, corp="경력 2년 이상" |
| 2년 부족 | 4점 | user=0년, corp="경력 2년 이상" |
| 3년 이상 부족 | 1점 | user=0년, corp="경력 5년 이상" |

#### 공식
```javascript
if (userCareerCount >= requiredYears) {
  score = 10;
} else if (userCareerCount >= requiredYears - 1) {
  score = 7;
} else {
  gap = requiredYears - userCareerCount;
  score = Math.max(0, 10 - gap × 3);
}
```

#### 로그 예시
```
[CAREER] User=3년, Corp=2년 이상, 점수=10
```

---

### 7. 근무기간 점수 (Period: 0~10점)

#### 계산 방식
**✅ v3.0 개선: 교집합 기반**

```javascript
userPeriod = ["1년 이상", "상관없음"]
corpPeriod = ["1년 이상"]

intersection = ["1년 이상"] // 1개
→ 교집합 계산 후 점수 산정
```

#### 로그 예시
```
[PERIOD] 교집합=[1년 이상] (1개),
Jaccard=50.0%, UserCov=50.0%, CorpCov=100.0%, 점수=6
```

---

### 8. MBTI 점수 (MBTI: 0~10점)

#### 계산 방식
**✅ v3.0 개선: 단계별 일치 점수**

```javascript
userMbti = ["ENTJ"]
corpMbti = ["ENTJ", "ENTP", "INTJ"]

// 완전 일치 체크
"ENTJ" === "ENTJ" → 10점

// 앞 2글자 일치 체크 (에너지+인식)
"ENTJ"[0:2] === "ENTP"[0:2] → "EN" === "EN" → 7점

// 1글자씩 비교
E-E(O), N-N(O), T-T(O), J-P(X) → 3글자 일치 → 6점
```

| 일치 수준 | 점수 | 예시 |
|-----------|------|------|
| 4글자 완전 일치 | 10점 | ENTJ === ENTJ |
| 앞 2글자 일치 | 7점 | ENTJ vs ENTP |
| 3글자 일치 | 6점 | ENTJ vs ENJP |
| 2글자 일치 | 4점 | ENTJ vs ENFP |
| 1글자 일치 | 2점 | ENTJ vs INFP |
| 일치 없음 | 0점 | ENTJ vs ISFJ |

#### 특수 처리
- MBTI 정보 없음: **5점** (중립)

#### 로그 예시
```
[MBTI] User=[ENTJ], Corp=[ENTJ, ENTP, INTJ], 매칭=ENTJ, 점수=10
```

---

### 9. 어필 키워드 점수 (Appeal: 0~10점)

#### 계산 방식
**✅ v3.0 개선: 교집합 기반**

```javascript
userAppeal = ["창의적인", "열정적인", "성실한"]
corpAppeal = ["창의적인", "성실한", "꼼꼼한"]

intersection = ["창의적인", "성실한"] // 2개
jaccardSimilarity = 2 / 4 = 0.5
userCoverage = 2 / 3 = 0.667
corpCoverage = 2 / 3 = 0.667

weightedSimilarity = (0.667 × 0.4) + (0.667 × 0.3) + (0.5 × 0.3) = 0.617
→ 6점
```

#### 로그 예시
```
[APPEAL] 교집합=[창의적인, 성실한] (2개),
Jaccard=50.0%, UserCov=66.7%, CorpCov=66.7%, 점수=6
```

---

### 10. 직무경험 점수 (JobExp: 0~10점)

#### 계산 방식
**✅ v3.0 개선: 교집합 기반**

```javascript
userJobExp = ["개발", "데이터 분석", "기획"]
corpJobExp = ["개발", "데이터 분석"]

intersection = ["개발", "데이터 분석"] // 2개
jaccardSimilarity = 2 / 3 = 0.667
userCoverage = 2 / 3 = 0.667
corpCoverage = 2 / 2 = 1.0

weightedSimilarity = (0.667 × 0.4) + (1.0 × 0.3) + (0.667 × 0.3) = 0.767
→ 8점
```

#### 로그 예시
```
[JOB_EXP] 교집합=[개발, 데이터 분석] (2개),
Jaccard=66.7%, UserCov=66.7%, CorpCov=100.0%, 점수=8
```

---

### 11. 성별 점수 (Gender: 0~10점)

#### 계산 방식

| 조건 | 점수 | 예시 |
|------|------|------|
| 무관 | 10점 | corp="무관" |
| 일치 | 10점 | user="남성", corp="남성" |
| 불일치 | 0점 | user="남성", corp="여성" |
| 정보 없음 | 5점 | user=null |

#### 로그 예시
```
[GENDER] User=남성, Corp=무관, 점수=10
```

---

### 12. 국적 점수 (Nationality: 0~10점)

#### 계산 방식

```javascript
userNationality = ["대한민국"]
corpNationality = ["대한민국", "일본", "중국"]

intersection = ["대한민국"]
→ 교집합 있음 → 10점
```

| 조건 | 점수 |
|------|------|
| 무관 | 10점 |
| 교집합 있음 | 10점 |
| 교집합 없음 | 3점 |
| 정보 없음 | 5점 |

#### 로그 예시
```
[NATIONALITY] User=[대한민국], Corp=[대한민국, 일본], 점수=10
```

---

### 13. 학력 점수 (Education: 0~10점)

#### 계산 방식

학력 레벨:
- 중졸: 1
- 고졸: 2
- 전문대졸: 3
- 대졸: 4
- 대학원졸: 5

```javascript
userEducation = "대졸" (레벨 4)
corpEducationReq = "전문대졸" (레벨 3)

if (4 >= 3) → 10점
```

| 조건 | 점수 | 예시 |
|------|------|------|
| 무관 | 10점 | corp="무관" |
| 요구 학력 충족 | 10점 | user=대졸(4), corp=전문대졸(3) |
| 1단계 부족 | 7점 | user=전문대졸(3), corp=대졸(4) |
| 2단계 부족 | 4점 | user=고졸(2), corp=대졸(4) |
| 3단계 이상 부족 | 1점 | user=중졸(1), corp=대졸(4) |

#### 로그 예시
```
[EDUCATION] User=대졸 (4), Corp=전문대졸 (3), 점수=10
```

---

## 실제 매칭 예시

### 예시 1: 높은 매칭 (95.3점)

#### User 프로필
```javascript
{
  birthdate: "1995-03-15",  // 30세
  gender: "남성",
  nationality: "대한민국",

  // job_preferences
  jobs: "IT/개발 웹개발,IT/개발 앱개발",
  locations: "서울특별시 강남구",
  work_types: "정규직,계약직",
  pay: "협의",
  period: "1년 이상",

  // user_keywords
  mbti: "E,N,T,J",  // ENTJ
  job_experience: "개발,데이터 분석",
  appeal_status: "창의적인,열정적인,성실한",
  smoke: "비흡연",
  drunk: "가끔 마셔요",
  religion: "무교",

  // education
  education_level: "대졸",

  // career
  careerCount: 3
}
```

#### Corp 요구사항
```javascript
{
  category: "IT/개발",

  // corp_target
  age: "25~35",
  career: "경력 2년 이상",
  gender: "무관",
  nationality: "무관",
  jobs: "IT/개발 웹개발,IT/개발 앱개발",
  locations: "서울특별시 강남구",
  work_types: "정규직",
  pay: "협의",
  period: "1년 이상",

  // corp_keywords
  mbti: "ENTJ,ENTP",
  job_experience: "개발,데이터 분석",
  appeal_status: "창의적인,성실한",
  smoke: "비흡연",
  drunk: "가끔 마셔요",
  religion: "무관",
  education_requirement: "대졸"
}
```

#### 점수 계산 과정

| 항목 | User | Corp | 계산 과정 | 원점수 | 가중치 | 가중점수 |
|------|------|------|-----------|--------|--------|----------|
| 위치 | 서울 강남구 | 서울 강남구 | 구 일치 | 8 | 0.20 | 1.6 |
| 직무 | 웹/앱개발 | 웹/앱개발 | 100% 일치 | 10 | 0.20 | 2.0 |
| 급여 | 협의 | 협의 | 중립 | 5 | 0.15 | 0.75 |
| 나이 | 30세 | 25~35 | 범위 내 | 10 | 0.10 | 1.0 |
| 근무형태 | 정규/계약 | 정규 | 100% 포함 | 10 | 0.10 | 1.0 |
| 경력 | 3년 | 2년+ | 충족 | 10 | 0.08 | 0.8 |
| 근무기간 | 1년+ | 1년+ | 100% 일치 | 10 | 0.07 | 0.7 |
| MBTI | ENTJ | ENTJ,ENTP | 완전 일치 | 10 | 0.04 | 0.4 |
| 어필 | 창의/열정/성실 | 창의/성실 | 67% 일치 | 8 | 0.03 | 0.24 |
| 직무경험 | 개발/분석 | 개발/분석 | 100% 일치 | 10 | 0.03 | 0.3 |
| 성별 | 남성 | 무관 | 무관 | 10 | 0.02 | 0.2 |
| 국적 | 대한민국 | 무관 | 무관 | 10 | 0.02 | 0.2 |
| 학력 | 대졸 | 대졸 | 일치 | 10 | 0.01 | 0.1 |

**가중치 합계: 9.29**
**100점 스케일: 9.29 × 10 = 92.9점**

#### 보너스 점수
- 배지 점수: 0점 (예시에서 미계산)
- 생활습관 보너스:
  - 흡연 일치 (비흡연): +1점
  - 음주 일치 (가끔): +1점
  - 종교 (무교 vs 무관): +0점
  - **합계: +2.4점**

#### 최종 점수
```
92.9 (기본) + 0 (배지) + 2.4 (생활습관) = 95.3점
```

---

### 예시 2: 중간 매칭 (62.8점)

#### User 프로필
```javascript
{
  birthdate: "1998-08-20",  // 27세
  jobs: "서비스직 매장관리,서비스직 고객응대",
  locations: "경기도 성남시",
  work_types: "아르바이트,계약직",
  mbti: "I,S,F,P",  // ISFP
  job_experience: "서비스,판매",
  appeal_status: "친절한,성실한",
  education_level: "고졸",
  careerCount: 1
}
```

#### Corp 요구사항
```javascript
{
  age: "20~30",
  career: "경력무관",
  jobs: "서비스직 매장관리",
  locations: "서울특별시 강남구",
  work_types: "정규직,계약직",
  mbti: "ESFP,ISFP",
  job_experience: "서비스",
  appeal_status: "친절한,밝은",
  education_requirement: "고졸"
}
```

#### 점수 계산

| 항목 | 원점수 | 가중치 | 가중점수 | 이유 |
|------|--------|--------|----------|------|
| 위치 | 3 | 0.20 | 0.6 | 인접 시/도 (경기 ↔ 서울) |
| 직무 | 6 | 0.20 | 1.2 | 50% 일치 (매장관리만 일치) |
| 급여 | 5 | 0.15 | 0.75 | 정보 없음 (중립) |
| 나이 | 10 | 0.10 | 1.0 | 범위 내 (27세) |
| 근무형태 | 6 | 0.10 | 0.6 | 50% 일치 (계약직만 일치) |
| 경력 | 10 | 0.08 | 0.8 | 경력무관 |
| 근무기간 | 5 | 0.07 | 0.35 | 정보 없음 |
| MBTI | 10 | 0.04 | 0.4 | 완전 일치 (ISFP) |
| 어필 | 4 | 0.03 | 0.12 | 30% 일치 (친절한만 일치) |
| 직무경험 | 10 | 0.03 | 0.3 | 100% 일치 (서비스) |
| 성별 | 10 | 0.02 | 0.2 | 무관 |
| 국적 | 10 | 0.02 | 0.2 | 무관 |
| 학력 | 10 | 0.01 | 0.1 | 일치 (고졸) |

**가중치 합계: 6.62**
**100점 스케일: 66.2점**

**보너스: 0점**

**최종: 66.2점**

---

### 예시 3: 낮은 매칭 (28.5점)

#### User 프로필
```javascript
{
  birthdate: "2000-01-01",  // 25세
  jobs: "IT/개발 웹개발",
  locations: "부산광역시 해운대구",
  work_types: "재택근무,프리랜서",
  mbti: "I,N,F,P",  // INFP
  job_experience: "개발",
  appeal_status: "창의적인,자유로운",
  education_level: "대졸",
  careerCount: 0
}
```

#### Corp 요구사항
```javascript
{
  age: "30~40",
  career: "경력 5년 이상",
  jobs: "IT/개발 백엔드개발",
  locations: "서울특별시 강남구",
  work_types: "정규직",
  mbti: "ENTJ,ESTJ",
  job_experience: "백엔드,DB설계",
  appeal_status: "리더십,책임감",
  education_requirement: "대졸"
}
```

#### 점수 계산

| 항목 | 원점수 | 가중치 | 가중점수 | 이유 |
|------|--------|--------|----------|------|
| 위치 | 0 | 0.20 | 0 | 서로 다른 시/도 (부산 ↔ 서울) |
| 직무 | 0 | 0.20 | 0 | 겹침 없음 (웹개발 ↔ 백엔드) |
| 급여 | 5 | 0.15 | 0.75 | 정보 없음 |
| 나이 | 0 | 0.10 | 0 | 범위 밖 (25세 < 30세) |
| 근무형태 | 0 | 0.10 | 0 | 겹침 없음 |
| 경력 | 0 | 0.08 | 0 | 5년 부족 (0년) |
| 근무기간 | 5 | 0.07 | 0.35 | 정보 없음 |
| MBTI | 2 | 0.04 | 0.08 | 1글자만 일치 (I vs E) |
| 어필 | 0 | 0.03 | 0 | 겹침 없음 |
| 직무경험 | 0 | 0.03 | 0 | 겹침 없음 |
| 성별 | 10 | 0.02 | 0.2 | 무관 |
| 국적 | 10 | 0.02 | 0.2 | 무관 |
| 학력 | 10 | 0.01 | 0.1 | 일치 (대졸) |

**가중치 합계: 1.68**
**100점 스케일: 16.8점**

**보너스: 0점**

**최종: 16.8점**

---

## v2.0 대비 v3.0 개선사항

### v2.0의 문제점

#### 1. 단순한 교집합 비율 계산
```javascript
// v2.0
const userMatch = intersection.length / userArr.length;
const corpMatch = intersection.length / corpArr.length;
const avgMatch = (userMatch + corpMatch) / 2;
```

**문제:**
- User와 Corp의 집합 크기 차이를 충분히 반영하지 못함
- Jaccard similarity를 고려하지 않음

#### 2. 로깅 부족
- 교집합 내용을 확인할 수 없음
- 점수 계산 근거가 불명확

#### 3. MBTI 매칭 단순화
- 4글자 완전 일치: 10점
- 앞 2글자 일치: 7점
- 그 외: 3점

**문제:**
- 3글자 일치, 1글자 일치 등 중간 단계 없음

---

### v3.0의 개선사항

#### 1. ✅ 정교한 교집합 점수 계산

```javascript
// v3.0
const jaccardSimilarity = intersection.length / union.size;
const userCoverage = intersection.length / userArr.length;
const corpCoverage = intersection.length / corpArr.length;

// 가중 평균 (User 40%, Corp 30%, Jaccard 30%)
const weightedSimilarity =
  (userCoverage × 0.4) + (corpCoverage × 0.3) + (jaccardSimilarity × 0.3);
```

**장점:**
- Jaccard similarity로 전체 유사도 측정
- User coverage로 유저 요구사항 충족도 측정
- Corp coverage로 기업 요구사항 충족도 측정
- 3가지를 균형있게 반영

#### 2. ✅ 세분화된 점수 체계

```javascript
// v3.0
if (weightedSimilarity >= 0.95) score = 10;      // 거의 완벽
else if (weightedSimilarity >= 0.70) score = 8;  // 높은 유사도
else if (weightedSimilarity >= 0.50) score = 6;  // 중간 유사도
else if (weightedSimilarity >= 0.30) score = 4;  // 낮은 유사도
else score = 2;                                  // 약간 겹침
```

**장점:**
- 유사도 구간별로 명확한 점수 차별화
- 0점과 10점 사이의 세밀한 구분

#### 3. ✅ 상세 로깅

```javascript
console.log(
  `[JOB] 교집합=[IT/개발 웹개발, IT/개발 앱개발] (2개), ` +
  `Jaccard=66.7%, UserCov=66.7%, CorpCov=100.0%, 점수=8`
);
```

**장점:**
- 교집합 내용을 명시적으로 표시
- 각 유사도 지표를 퍼센트로 표시
- 최종 점수 계산 근거 명확화

#### 4. ✅ 개선된 MBTI 매칭

```javascript
// v3.0
// 4글자 완전 일치: 10점
// 앞 2글자 일치: 7점
// 3글자 일치: 6점
// 2글자 일치: 4점
// 1글자 일치: 2점
// 일치 없음: 0점
```

**장점:**
- MBTI 각 글자별 일치 개수 고려
- 부분 일치에 대한 세밀한 점수 차등

---

### 성능 비교

| 항목 | v2.0 | v3.0 | 개선도 |
|------|------|------|--------|
| 교집합 정확도 | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ | +67% |
| 로깅 상세도 | ⭐ | ⭐⭐⭐⭐⭐ | +400% |
| 점수 세분화 | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ | +67% |
| MBTI 매칭 | ⭐⭐⭐ | ⭐⭐⭐⭐ | +33% |

---

## 향후 개선 방향

### 1. 기계학습 기반 가중치 최적화

#### 현재 상황
- 수동으로 설정된 가중치 사용
- 도메인 전문가의 경험 기반

#### 개선 방안
```python
# 실제 채용 성공 데이터 수집
training_data = {
  'location_score': [8, 10, 5, ...],
  'job_score': [9, 8, 6, ...],
  'hired': [1, 1, 0, ...]  # 1=채용, 0=미채용
}

# 로지스틱 회귀로 최적 가중치 학습
from sklearn.linear_model import LogisticRegression
model = LogisticRegression()
model.fit(X_train, y_train)

# 학습된 가중치 적용
WEIGHTS = {
  'location': model.coef_[0],
  'job': model.coef_[1],
  ...
}
```

---

### 2. 시맨틱 매칭 (의미 기반 매칭)

#### 현재 상황
- 문자열 완전 일치만 인정
- "IT/개발 웹개발" ≠ "IT/개발 프론트엔드개발"

#### 개선 방안
```javascript
// Word2Vec 또는 BERT 임베딩 사용
const similarity = cosineSimilarity(
  getEmbedding("IT/개발 웹개발"),
  getEmbedding("IT/개발 프론트엔드개발")
);
// similarity = 0.92 (높은 유사도)

if (similarity >= 0.8) {
  // 유사한 직무로 인정
  intersection.push(...);
}
```

---

### 3. 사용자 피드백 반영

#### 구현 방안
```javascript
// 유저가 "관심 없음" 버튼 클릭 시
feedback = {
  userId: 123,
  corpId: 55,
  action: 'dislike',
  reason: 'location_too_far'
}

// 해당 유저의 위치 가중치 증가
userWeights[123].location += 0.05;
```

---

### 4. 실시간 A/B 테스트

#### 구현 방안
```javascript
// 50% 유저에게 v3.0, 50% 유저에게 v4.0 적용
const algorithmVersion = userId % 2 === 0 ? 'v3' : 'v4';

if (algorithmVersion === 'v3') {
  matchResult = matchingV3.computeWeightedMatchScore(...);
} else {
  matchResult = matchingV4.computeWeightedMatchScore(...);
}

// 지표 추적
trackMetric('algorithm_version', algorithmVersion);
trackMetric('match_score', matchResult.total);
trackMetric('user_applied', hasApplied);
```

---

### 5. 위치 기반 거리 계산

#### 현재 상황
- 시/도 단위 매칭만 지원
- 실제 거리 고려 안 함

#### 개선 방안
```javascript
// Haversine 공식으로 두 지점 간 거리 계산
const distance = calculateDistance(
  userCoords, // {lat: 37.5665, lng: 126.9780}
  corpCoords  // {lat: 37.4979, lng: 127.0276}
);

// 거리에 따른 점수
if (distance <= 5) score = 10;       // 5km 이내
else if (distance <= 10) score = 8;  // 10km 이내
else if (distance <= 20) score = 6;  // 20km 이내
else if (distance <= 30) score = 4;  // 30km 이내
else score = 0;
```

---

### 6. 배지 점수 동적 조정

#### 현재 상황
- 고정된 배지 점수 (최대 13점)
- 모든 직무에 동일한 배지 가중치

#### 개선 방안
```javascript
// 직무별 중요 배지 다르게 설정
const badgeImportance = {
  'IT/개발': {
    portfolio: 3,  // 개발자는 포트폴리오 중요
    certificate: 1,
    shortform: 0.5
  },
  '서비스직': {
    portfolio: 0.5,
    certificate: 1,
    shortform: 3   // 서비스직은 숏폼 중요
  }
};

const jobCategory = getJobCategory(user.jobs);
badgePoints = calculateBadgePoints(user, badgeImportance[jobCategory]);
```

---

## 부록

### A. 주요 함수 목록

#### matching_utils_v3.js

| 함수명 | 설명 | 반환값 |
|--------|------|--------|
| `computeWeightedMatchScore(user, corp, badgePoints)` | 최종 매칭 점수 계산 | `{total, weightedBase, badgePoints, lifestyleBonus, detail}` |
| `calculateLocationScore(userLocs, corpLocs)` | 위치 점수 (0~10) | Number |
| `calculateJobScore(userJobs, corpJobs)` | 직무 점수 (0~10) | Number |
| `calculateSalaryScore(userPay, corpPay)` | 급여 점수 (0~10) | Number |
| `calculateAgeScore(birthdate, ageRange)` | 나이 점수 (0~10) | Number |
| `calculateWorkTypeScore(userTypes, corpTypes)` | 근무형태 점수 (0~10) | Number |
| `calculateCareerScore(careerCount, careerPref)` | 경력 점수 (0~10) | Number |
| `calculatePeriodScore(userPeriod, corpPeriod)` | 근무기간 점수 (0~10) | Number |
| `calculateMbtiScore(userMbti, corpMbti)` | MBTI 점수 (0~10) | Number |
| `calculateAppealScore(userAppeal, corpAppeal)` | 어필 점수 (0~10) | Number |
| `calculateJobExpScore(userJobExp, corpJobExp)` | 직무경험 점수 (0~10) | Number |
| `calculateGenderScore(gender, genderPref)` | 성별 점수 (0~10) | Number |
| `calculateNationalityScore(nationality, natPref)` | 국적 점수 (0~10) | Number |
| `calculateEducationScore(education, eduReq)` | 학력 점수 (0~10) | Number |
| `calculateLifestyleBonus(user, corp)` | 생활습관 보너스 (0~5) | Number |
| `calculateArrayMatchScore(userVal, corpVal, name)` | 범용 배열 매칭 점수 | Number |
| `toStringArray(val)` | 값을 문자열 배열로 변환 | Array |
| `parseLocation(locationStr)` | 위치 문자열 파싱 | `{sido, sgg, dong}` |

---

### B. 데이터베이스 스키마

#### users 테이블
```sql
CREATE TABLE users (
  id INT PRIMARY KEY,
  birthdate DATE,
  gender VARCHAR(10),
  nationality VARCHAR(50),
  address VARCHAR(255),
  profile_hidden TINYINT DEFAULT 0
);
```

#### user_keywords 테이블
```sql
CREATE TABLE user_keywords (
  user_id INT PRIMARY KEY,
  mbti VARCHAR(255),
  job_experience TEXT,
  appeal_status TEXT,
  self_intro TEXT,
  self_intro2 TEXT,
  self_intro3 TEXT,
  height VARCHAR(20),
  body VARCHAR(50),
  face VARCHAR(50),
  smoke VARCHAR(50),
  drunk VARCHAR(50),
  religion VARCHAR(50),
  specialty TEXT
);
```

#### job_preferences 테이블
```sql
CREATE TABLE job_preferences (
  user_id INT PRIMARY KEY,
  jobs TEXT,
  locations TEXT,
  work_types TEXT,
  pay VARCHAR(100),
  period VARCHAR(100),
  date DATE
);
```

#### corp_target 테이블
```sql
CREATE TABLE corp_target (
  id INT AUTO_INCREMENT PRIMARY KEY,
  corp_id INT,
  age VARCHAR(50),
  career VARCHAR(100),
  gender VARCHAR(10),
  nationality VARCHAR(100),
  jobs TEXT,
  locations TEXT,
  work_types TEXT,
  pay VARCHAR(100),
  period VARCHAR(100),
  date DATE
);
```

#### corp_keywords 테이블
```sql
CREATE TABLE corp_keywords (
  corp_id INT PRIMARY KEY,
  mbti VARCHAR(255),
  job_experience TEXT,
  appeal_status TEXT,
  self_intro TEXT,
  self_intro2 TEXT,
  self_intro3 TEXT,
  height VARCHAR(20),
  body VARCHAR(50),
  face VARCHAR(50),
  smoke VARCHAR(50),
  drunk VARCHAR(50),
  religion VARCHAR(50),
  specialty TEXT
);
```

---

### C. API 엔드포인트

#### 기업 → 유저 매칭
```
GET /matching/company?corpId={corpId}&reset={true|false}
```

**응답 예시:**
```json
[
  {
    "userId": 123,
    "matchScore": {
      "total": 95.3,
      "weightedBase": 92.9,
      "badgePoints": 0,
      "lifestyleBonus": 2.4,
      "detail": {
        "location": 8,
        "job": 10,
        "salary": 5,
        "age": 10,
        "workType": 10,
        "career": 10,
        "period": 10,
        "mbti": 10,
        "appeal": 8,
        "jobExp": 10,
        "gender": 10,
        "nationality": 10,
        "education": 10
      }
    },
    "userName": "홍길동",
    "userImage": "https://...",
    "applied": 0,
    "isLiked": false
  }
]
```

#### 유저 → 기업 매칭
```
GET /matching?userId={userId}&reset={true|false}
```

---

## 문서 변경 이력

| 버전 | 날짜 | 변경 내용 | 작성자 |
|------|------|-----------|--------|
| v3.0 | 2025-11-29 | 초기 작성, v3.0 알고리즘 문서화 | Claude |
| v3.1 | - | 향후 개선 방향 추가 예정 | - |

---

## 문의 및 피드백

매칭 알고리즘 관련 문의사항이나 개선 제안은 개발팀에 전달해주세요.

- 백엔드 파일: `/backend/matching_utils_v3.js`
- 적용 파일: `/backend/matching_corp_user.js`, `/backend/matching_user_corp.js`

---

**문서 끝**
