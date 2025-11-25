import 'package:flutter/material.dart';

class JobSelectWrap2 extends StatefulWidget {
  final List<String> selectedJobs;
  final Function(List<String>) onChanged;

  const JobSelectWrap2({
    Key? key,
    required this.selectedJobs,
    required this.onChanged,
  }) : super(key: key);

  @override
  State<JobSelectWrap2> createState() => _JobSelectWrapState();
}

class _JobSelectWrapState extends State<JobSelectWrap2> {
  // 직군별로 분류된 직종 리스트
  final Map<String, List<String>> _jobCategories = {
  // 🌾 농업 / 임업 / 어업
    "농업/임업/어업": [
      "농산물 재배",
      "축산업",
      "낙농업",
      "양계업",
      "임업",
      "벌목",
      "어업",
      "양식업",
      "수산물 가공",
      "농업 서비스업",
      "수렵/야생자원 관리"
    ],

    // ⚒️ 광업
    "광업": [
      "석탄 채굴",
      "금속 광물 채굴",
      "비금속 광물 채굴",
      "석유/천연가스 채굴",
      "광물 탐사",
      "광산 개발"
    ],

    // 🏭 제조업
    "제조업": [
      "식품 제조",
      "음료 제조",
      "섬유/의류 제조",
      "목재/가구 제조",
      "화학제품 제조",
      "의약품 제조",
      "고무/플라스틱 제품",
      "비금속 광물제품",
      "금속가공/판금/용접",
      "반도체 제조",
      "기계/전자부품 제조",
      "중공업/플랜트 제조",
      "자동차/운송장비 제조",
      "정밀기기 제조",
      "인쇄/출판 제조"
    ],

    // ⚡ 전기/가스/에너지
    "전기/가스/에너지": [
      "전력 공급",
      "가스 공급",
      "증기/냉난방 공급",
      "에너지 개발",
      "신재생에너지 사업",
      "발전소 운영",
      "송배전 관리"
    ],

    // 🚰 수도 / 폐기물 / 재활용
    "수도/폐기물/재활용": [
      "상하수도 관리",
      "폐기물 수거/처리",
      "재활용 처리",
      "환경 정화",
      "원료 재생",
      "환경 측정/수질 관리"
    ],

    // 🏗️ 건설업
    "건설업": [
      "주거용 건축",
      "비주거용 건축",
      "토목공사",
      "전기공사업",
      "설비공사업",
      "통신공사업",
      "소방시설 공사",
      "인테리어 시공",
      "조경/정원",
      "도로/교량 공사",
      "건축 설계",
      "기술 감리",
      "전문건설업"
    ],

    // 🛒 도매 / 소매업
    "도매/소매업": [
      "유통업",
      "도매업(B2B)",
      "소매점",
      "마트/편의점",
      "온라인 쇼핑몰",
      "전통시장",
      "자동차 판매",
      "생활용품 판매",
      "의류/패션 소매",
      "가전제품 판매",
      "프랜차이즈 본사",
      "중고거래/리셀"
    ],

    // 🚚 운수 / 창고업
    "운수/창고": [
      "택배/운송",
      "물류창고",
      "버스/택시 운송",
      "화물운송",
      "항공운송",
      "해운업",
      "물류 대행",
      "창고 보관",
      "배송 서비스",
      "퀵서비스/라스트마일"
    ],

    // 🏨 숙박 / 음식점업
    "숙박/음식점업": [
      "호텔/리조트",
      "모텔/게스트하우스",
      "식당/음식점",
      "카페/커피숍",
      "패스트푸드",
      "한식/중식/양식",
      "배달전문점",
      "푸드트럭",
      "제과점/베이커리"
    ],

    // 💻 정보통신업
    "정보통신업": [
      "소프트웨어 개발",
      "웹서비스/플랫폼",
      "모바일 앱 개발",
      "게임 개발",
      "통신서비스",
      "데이터센터 운영",
      "IT 컨설팅",
      "정보보안 서비스",
      "AI/데이터 분석",
      "클라우드/인프라",
      "시스템통합(SI)"
    ],

    // 📚 출판 / 영상 / 방송통신업 (*신규 추가 대분류)
    "출판/영상/방송통신": [
      "출판/인쇄",
      "신문/잡지",
      "방송국/케이블방송",
      "영상 제작",
      "OTT/온라인 콘텐츠",
      "라디오/팟캐스트 제작",
      "미디어 편집/제작"
    ],

    // 💰 금융/보험업
    "금융/보험업": [
      "은행",
      "증권",
      "보험",
      "카드/캐피탈",
      "대출/리스",
      "핀테크",
      "자산운용",
      "투자 자문",
      "신용조회",
      "여신/대부업"
    ],

    // 🏠 부동산업
    "부동산업": [
      "부동산 매매",
      "임대업",
      "중개업",
      "분양대행",
      "건물 관리",
      "부동산 컨설팅",
      "상가/오피스 임대",
      "토지 개발",
      "임대관리 대행",
      "공유오피스 운영"
    ],

    // 🧠 전문 · 과학 · 기술 서비스업
    "전문/과학/기술서비스": [
      "엔지니어링",
      "건축설계",
      "연구개발(R&D)",
      "디자인",
      "법률/회계 서비스",
      "광고/마케팅",
      "컨설팅",
      "특허/지식재산",
      "기술검사/시험",
      "시장조사/리서치"
    ],

    // 🏢 사업지원/임대서비스업
    "사업지원/임대서비스": [
      "인력파견",
      "청소/시설관리",
      "보안경비",
      "콜센터 운영",
      "렌털/임대 서비스",
      "사업대행",
      "사무지원",
      "기계장비 임대",
      "아웃소싱 대행"
    ],

    // 🎓 교육서비스업
    "교육서비스업": [
      "유아교육",
      "학교교육",
      "학원",
      "직업훈련",
      "온라인교육",
      "예체능 교육",
      "자격증 교육",
      "교육 컨설팅",
      "방과후 교육",
      "기업 e러닝"
    ],

    // 🏥 보건 / 사회복지
    "보건/사회복지": [
      "병원/의원",
      "치과/한의원",
      "약국",
      "간호/요양",
      "요양병원",
      "사회복지시설",
      "재활센터",
      "심리상담",
      "응급의료",
      "방문간호"
    ],

    // 🎭 예술 / 스포츠 / 여가
    "예술/스포츠/여가": [
      "공연예술",
      "영화/방송",
      "체육시설",
      "스포츠 강습",
      "여행업",
      "이벤트/행사",
      "레저/캠핑",
      "문화센터",
      "콘텐츠 제작",
      "크리에이터/유튜브"
    ],

    // 🕊️ 공공행정 / 국방 / 사회보장 (*신규 추가)
    "공공행정/국방/사회보장": [
      "정부기관",
      "지자체",
      "경찰/소방",
      "공공행정서비스",
      "군부대/국방",
      "공기업/공공기관",
      "사회보장 행정"
    ],

    // 🏛️ 협회 / 단체 / 종교단체 (*신규 추가)
    "협회/단체/종교": [
      "비영리단체(NGO)",
      "사회단체",
      "직능단체/협회",
      "노동조합",
      "종교단체(교회/성당/사찰)",
      "시민단체"
    ],

    // 🔧 개인 / 기타 서비스업
    "개인/기타서비스": [
      "미용/헤어",
      "세탁/수선",
      "수리/A/S",
      "방문수리",
      "사진관",
      "웨딩/행사",
      "장례서비스",
      "반려동물 서비스",
      "청소/가사 서비스",
      "렌탈 관리",
      "자동차 세차/광택"
    ],
  };


  late List<String> selected;

  @override
  void initState() {
    super.initState();
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(JobSelectWrap2 oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 초기값이 변경되면 업데이트
    if (widget.selectedJobs != oldWidget.selectedJobs) {
      _updateFromInitialValues();
    }
  }

  void _updateFromInitialValues() {
    selected = [...widget.selectedJobs];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _jobCategories.entries.map((entry) {
        final categoryName = entry.key;
        final jobs = entry.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 카테고리 헤더
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Text(
                categoryName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
            // 해당 카테고리의 직종들
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: jobs.map((jobName) {
                final isSelected = selected.contains(jobName);

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        selected.remove(jobName);
                      } else if (selected.length < 3) {
                        selected.add(jobName);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('최대 3개까지 선택 가능합니다.')),
                        );
                      }
                      widget.onChanged(selected); // 외부에 전달
                    });
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Color.fromARGB(255, 0, 0, 0)
                          : Colors.white,
                      border: Border.all(
                        color: isSelected
                            ? Color.fromARGB(255, 0, 0, 0)
                            : Colors.grey,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      jobName,
                      style: TextStyle(
                          color: isSelected ? Colors.white : Colors.black,
                          fontWeight: FontWeight.w500,
                          fontSize: 12),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      }).toList(),
    );
  }
}
