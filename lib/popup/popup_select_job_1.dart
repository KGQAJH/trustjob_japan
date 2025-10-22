import 'package:flutter/material.dart';

class JobSelectWrap extends StatefulWidget {
  final List<String> selectedJobs;
  final Function(List<String>) onChanged;

  const JobSelectWrap({
    Key? key,
    required this.selectedJobs,
    required this.onChanged,
  }) : super(key: key);

  @override
  State<JobSelectWrap> createState() => _JobSelectWrapState();
}

class _JobSelectWrapState extends State<JobSelectWrap> {
  // 직군별로 분류된 직종 리스트
  final Map<String, List<String>> _jobCategories = {
    "🍽️ 외식/요리": [
      "서빙", "주방장/조리사", "주방보조/설거지", "찬모/밑반찬", "홀 매니저",
      "양식 셰프", "파스타/피자 조리사", "주방보조", "홀 서빙", "소믈리에",
      "스시맨/롤맨", "중식 셰프(탕수/볶음/면)", "바리스타", "제과/제빵",
      "베이커리/도넛/떡", "아이스크림/디저트", "호프/포차 서빙", "바(Bar)",
      "급식/푸드시스템", "도시락/반찬"
    ],
    "🛒 유통/판매": [
      "매장 관리", "캐셔/카운터", "판촉 도우미", "재고/상품관리", "마트/유통점",
      "도소매/전통시장", "MD/쇼핑몰 운영", "오픈마켓 관리", "CS/고객문의",
      "송장/포장", "배송/택배 준비", "편의점", "의류/잡화/쥬얼리",
      "뷰티/헬스 스토어", "휴대폰/전자기기 매장", "가구/인테리어"
    ],
    "🎪 관광/레저": [
      "놀이공원/테마파크", "호텔/리조트", "여행/캠프/레포츠", "프론트 데스크",
      "객실 관리", "영화관/공연장", "전시/컨벤션/세미나", "이벤트/행사 스텝",
      "무대/음향/조명", "객실 청소/하우스키핑", "컨시어지", "벨맨/도어맨",
      "레스토랑 서빙(호텔)", "바텐더", "투어 가이드", "카지노 딜러",
      "웨딩 플래너", "골프장 캐디", "스키장 리프트 관리"
    ],
    "✂️ 미용/뷰티": [
      "헤어디자이너", "미용보조", "피부관리/마사지", "네일아트", "반려동물미용",
      "메이크업 아티스트", "왁싱/제모", "속눈썹 연장", "반영구 화장", "발 관리",
      "두피 관리", "아로마 테라피", "스파 테라피스트", "태닝 관리", "헤어 컬러리스트"
    ],
    "📋 사무/관리": [
      "사무보조", "문서작성/자료조사", "데이터수집/가공", "비서", "리셉션/안내",
      "회계보조", "경리", "인사/총무", "세무보조", "급여/노무 관리",
      "법무 보조", "번역/통역", "일반 사무", "계약/문서 관리", "구매/자재 관리"
    ],
    "📈 마케팅/영업": [
      "마케팅/광고/홍보", "바이럴/SNS 마케팅", "시장조사/분석", "프로모션 기획",
      "오프라인 영업/판매", "영업관리/지원", "금융/보험영업", "방문영업"
    ],
    "📞 콜센터/고객지원": [
      "콜센터관리/모니터링", "고객상담/인바운드", "텔레마케팅/아웃바운드", "CS관리",
      "챗봇 상담", "이메일 상담", "카카오톡 상담", "클레임 처리", "VIP 고객 관리",
      "카드/통신사 상담", "보험 상담", "쇼핑몰 CS", "배송 문의 응대", "기술 지원 상담"
    ],
    "🏭 제조/물류": [
      "제조/가공/조립", "입출고/창고관리", "상하차/소화물 분류", "물류피킹/포장",
      "포크레인/지게차 운전", "검수/검품/품질관리", "생산직/라인작업", "사출/프레스",
      "CNC/선반 작업", "도장/코팅", "포장/패킹", "재단/재봉", "용접/절단",
      "금형 제작", "자동차 부품 조립", "전자 제품 조립", "식품 가공", "인쇄/출력",
      "재고 실사", "물류 센터 관리"
    ],
    "🔨 건설/기술": [
      "공사/건설현장", "전기/배관/설비", "인테리어/리모델링", "철거/용접", "조선소",
      "타일/미장", "도배/장판", "목공/가구 제작", "방수/방음", "유리 시공",
      "비계/철골", "중장비 운전", "토목/측량", "건축 시공", "페인트/도장",
      "샷시/새시", "외벽/석재", "조경/정원", "냉난방 시공", "승강기 설치/유지보수"
    ],
    "💻 IT/개발": [
      "웹기획/PM", "프론트엔드", "백엔드", "풀스택", "모바일 앱 개발",
      "게임 개발", "서버/시스템 관리", "네트워크 관리", "보안 엔지니어", "QA/테스터"
    ],
    "🎨 디자인/창작": [
      "웹/모바일 디자인", "UI/UX 디자인", "그래픽/영상 편집", "콘텐츠 디자인",
      "제품/산업디자인", "CAD/CAM/인테리어", "패션/잡화디자인", "공예/액세서리"
    ],
    "📺 방송/미디어": [
      "보조출연/방청", "방송스텝/촬영보조", "동영상 촬영/편집", "조명/음향",
      "유튜브/크리에이터", "신문/잡지/출판", "교정/교열", "온라인 에디터/콘텐츠 작성"
    ],
    "🚛 운송/배달": [
      "화물/운송/이사", "택배/배송기사", "중장비/특수차", "버스/셔틀운전",
      "택시/대리/수행기사", "퀵 서비스", "배달대행/음식배달", "도보 배달", "오토바이 배달"
    ],
    "🏥 의료/헬스케어": [
      "간호조무사/간호사", "의료기사", "간병/요양보호사", "원무/코디네이터",
      "실험/연구보조", "임상시험", "생동성 실험", "연구원/RA"
    ],
    "💪 스포츠/피트니스": [
      "요가/필라테스 강사", "피트니스 트레이너", "레저스포츠 강사", "스포츠 코치",
      "방송댄스 강사", "수영 강사", "태권도/유도/검도 사범", "골프 레슨 프로",
      "크로스핏 코치", "재활 트레이너", "그룹 운동 강사", "PT(개인 트레이닝)",
      "클라이밍 강사", "스피닝/사이클 강사", "스쿼시/테니스 코치"
    ],
    "📚 교육/강의": [
      "유아/유치원", "방문/학습지", "보조교사", "자격증/기술학원", "입시학원 강사",
      "영어 강사", "수학 강사", "과학 강사", "논술/토론 강사", "코딩/프로그래밍 강사",
      "음악/피아노 강사", "미술 강사", "체육 강사", "방과후 교사", "온라인 강의 진행",
      "중국어/일본어 강사", "취업/면접 컨설팅", "대학 강사/조교", "평생교육 강사", "직업훈련 강사"
    ]
  };

  late List<String> selected;

  @override
  void initState() {
    super.initState();
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(JobSelectWrap oldWidget) {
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
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? Color.fromARGB(255, 0, 0, 0) : Colors.white,
                      border: Border.all(
                        color: isSelected ? Color.fromARGB(255, 0, 0, 0) : Colors.grey,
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
