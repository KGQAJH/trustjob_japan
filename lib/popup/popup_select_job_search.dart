import 'package:flutter/material.dart';

class PopupSelectJobSearch extends StatefulWidget {
  final Map<String, String>? existingSelectedJob;

  static const Map<String, Map<String, List<String>>> categorizedItems = {
    "외식, 음료": {
      // 한식/분식, 양식, 중식, 일식을 세분화
      "한식/분식": ["서빙", "주방장/조리사", "주방보조/설거지", "찬모/밑반찬", "홀 매니저"],
      "양식/레스토랑": ["양식 셰프", "파스타/피자 조리사", "주방보조", "홀 서빙", "소믈리에", "홀 매니저"],
      "일식/중식": ["스시맨/롤맨", "중식 셰프(탕수/볶음/면)", "주방보조", "홀 서빙", "홀 매니저"],
      "카페/디저트": ["바리스타", "제과/제빵", "베이커리/도넛/떡", "아이스크림/디저트", "홀 서빙"],
      "주점/급식": ["호프/포차 서빙", "바(Bar)", "급식/푸드시스템", "도시락/반찬", "홀 매니저"],
    },
    "매장 관리, 판매": {
      // 오프라인 판매, 온라인 판매 등을 구분
      "오프라인 판매/유통": [
        "매장 관리",
        "캐셔/카운터",
        "판촉 도우미",
        "재고/상품관리",
        "마트/유통점",
        "도소매/전통시장"
      ],
      "온라인 판매/유통": ["MD/쇼핑몰 운영", "오픈마켓 관리", "CS/고객문의", "송장/포장", "배송/택배 준비"],
      "전문 매장": ["편의점", "의류/잡화/쥬얼리", "뷰티/헬스 스토어", "휴대폰/전자기기 매장", "가구/인테리어"],
    },
    "서비스": {
      "관광/숙박": ["놀이공원/테마파크", "호텔/리조트", "여행/캠프/레포츠", "프론트 데스크", "객실 관리"],
      "공연/이벤트": [
        "영화관/공연장",
        "전시/컨벤션/세미나",
        "이벤트/행사 스텝",
        "무대/음향/조명",
      ],
      "미용/케어": ["헤어디자이너", "미용보조", "피부관리/마사지", "네일아트", "반려동물미용"],
    },
    "사무직": {
      "사무지원": ["사무보조", "문서작성/자료조사", "데이터수집/가공", "비서", "리셉션/안내"],
      "경영/회계": ["회계보조", "경리", "인사/총무", "세무보조"],
      "마케팅": ["마케팅/광고/홍보", "바이럴/SNS 마케팅", "시장조사/분석", "프로모션 기획"],
    },
    "고객상담, 리서치, 영업": {
      "영업": ["오프라인 영업/판매", "영업관리/지원", "금융/보험영업", "방문영업"],
      "고객 상담": ["콜센터관리/모니터링", "고객상담/인바운드", "텔레마케팅/아웃바운드", "CS관리"],
    },
    "생산, 건설, 노무": {
      "제조/물류": ["제조/가공/조립", "입출고/창고관리", "상하차/소화물 분류", "물류피킹/포장", "포크레인/지게차 운전"],
      "건설/현장": ["공사/건설현장", "전기/배관/설비", "인테리어/리모델링", "철거/용접", "조선소"],
    },
    "IT, 기술": {
      "개발/프로그래밍": ["웹기획/PM", "프론트엔드", "백엔드", "풀스택", "모바일 앱 개발", "게임 개발"],
      "네트워크/보안": ["서버/시스템 관리", "네트워크 관리", "보안 엔지니어", "QA/테스터"],
    },
    "디자인": {
      "디지털 디자인": ["웹/모바일 디자인", "UI/UX 디자인", "그래픽/영상 편집", "콘텐츠 디자인"],
      "산업 디자인": ["제품/산업디자인", "CAD/CAM/인테리어", "패션/잡화디자인", "공예/액세서리"],
    },
    "미디어": {
      "방송/촬영": ["보조출연/방청", "방송스텝/촬영보조", "동영상 촬영/편집", "조명/음향", "유튜브/크리에이터"],
      "출판/언론": ["신문/잡지/출판", "교정/교열", "온라인 에디터/콘텐츠 작성"],
    },
    "운전, 배달": {
      "운송/운전": ["화물/운송/이사", "택배/배송기사", "중장비/특수차", "버스/셔틀운전", "택시/대리/수행기사"],
      "배달": ["퀵 서비스", "배달대행/음식배달", "도보 배달", "오토바이 배달"],
    },
    "병원, 간호, 연구": {
      "의료/간호": ["간호조무사/간호사", "의료기사", "간병/요양보호사", "원무/코디네이터"],
      "연구/실험": ["실험/연구보조", "임상시험", "생동성 실험", "연구원/RA"],
    },
    "교육, 강사": {
      "운동/예체능": ["요가/필라테스 강사", "피트니스 트레이너", "레저스포츠 강사", "스포츠 코치", "방송댄스 강사"],
      "학교/학원": ["유아/유치원", "방문/학습지", "보조교사", "자격증/기술학원", "입시학원 강사"],
    }
  };

  const PopupSelectJobSearch({Key? key, this.existingSelectedJob})
      : super(key: key);

  @override
  State<PopupSelectJobSearch> createState() => _PopupSelectJobState();
}

class _PopupSelectJobState extends State<PopupSelectJobSearch>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  List<String> selectedLocations = [];
  bool _isProcessing = false;

  String selectedCategory = ""; // 왼쪽 선택된 카테고리
  String selectedItem = ""; // 오른쪽 선택된 항목

  List<String> selectedSubCategories = []; // 선택된 대분류의 중분류 리스트
  String selectedSubCategory = ""; // 현재 선택된 중분류

  final Map<String, Map<String, List<String>>> categorizedItems = {
    "외식, 음료": {
      // 한식/분식, 양식, 중식, 일식을 세분화
      "한식/분식": ["서빙", "주방장/조리사", "주방보조/설거지", "찬모/밑반찬", "홀 매니저"],
      "양식/레스토랑": ["양식 셰프", "파스타/피자 조리사", "주방보조", "홀 서빙", "소믈리에", "홀 매니저"],
      "일식/중식": ["스시맨/롤맨", "중식 셰프(탕수/볶음/면)", "주방보조", "홀 서빙", "홀 매니저"],
      "카페/디저트": ["바리스타", "제과/제빵", "베이커리/도넛/떡", "아이스크림/디저트", "홀 서빙"],
      "주점/급식": ["호프/포차 서빙", "바(Bar)", "급식/푸드시스템", "도시락/반찬", "홀 매니저"],
    },
    "매장 관리, 판매": {
      // 오프라인 판매, 온라인 판매 등을 구분
      "오프라인 판매/유통": [
        "매장 관리",
        "캐셔/카운터",
        "판촉 도우미",
        "재고/상품관리",
        "마트/유통점",
        "도소매/전통시장"
      ],
      "온라인 판매/유통": ["MD/쇼핑몰 운영", "오픈마켓 관리", "CS/고객문의", "송장/포장", "배송/택배 준비"],
      "전문 매장": ["편의점", "의류/잡화/쥬얼리", "뷰티/헬스 스토어", "휴대폰/전자기기 매장", "가구/인테리어"],
    },
    "서비스": {
      "관광/숙박": ["놀이공원/테마파크", "호텔/리조트", "여행/캠프/레포츠", "프론트 데스크", "객실 관리"],
      "공연/이벤트": [
        "영화관/공연장",
        "전시/컨벤션/세미나",
        "이벤트/행사 스텝",
        "무대/음향/조명",
      ],
      "미용/케어": ["헤어디자이너", "미용보조", "피부관리/마사지", "네일아트", "반려동물미용"],
    },
    "사무직": {
      "사무지원": ["사무보조", "문서작성/자료조사", "데이터수집/가공", "비서", "리셉션/안내"],
      "경영/회계": ["회계보조", "경리", "인사/총무", "세무보조"],
      "마케팅": ["마케팅/광고/홍보", "바이럴/SNS 마케팅", "시장조사/분석", "프로모션 기획"],
    },
    "고객상담, 리서치, 영업": {
      "영업": ["오프라인 영업/판매", "영업관리/지원", "금융/보험영업", "방문영업"],
      "고객 상담": ["콜센터관리/모니터링", "고객상담/인바운드", "텔레마케팅/아웃바운드", "CS관리"],
    },
    "생산, 건설, 노무": {
      "제조/물류": ["제조/가공/조립", "입출고/창고관리", "상하차/소화물 분류", "물류피킹/포장", "포크레인/지게차 운전"],
      "건설/현장": ["공사/건설현장", "전기/배관/설비", "인테리어/리모델링", "철거/용접", "조선소"],
    },
    "IT, 기술": {
      "개발/프로그래밍": ["웹기획/PM", "프론트엔드", "백엔드", "풀스택", "모바일 앱 개발", "게임 개발"],
      "네트워크/보안": ["서버/시스템 관리", "네트워크 관리", "보안 엔지니어", "QA/테스터"],
    },
    "디자인": {
      "디지털 디자인": ["웹/모바일 디자인", "UI/UX 디자인", "그래픽/영상 편집", "콘텐츠 디자인"],
      "산업 디자인": ["제품/산업디자인", "CAD/CAM/인테리어", "패션/잡화디자인", "공예/액세서리"],
    },
    "미디어": {
      "방송/촬영": ["보조출연/방청", "방송스텝/촬영보조", "동영상 촬영/편집", "조명/음향", "유튜브/크리에이터"],
      "출판/언론": ["신문/잡지/출판", "교정/교열", "온라인 에디터/콘텐츠 작성"],
    },
    "운전, 배달": {
      "운송/운전": ["화물/운송/이사", "택배/배송기사", "중장비/특수차", "버스/셔틀운전", "택시/대리/수행기사"],
      "배달": ["퀵 서비스", "배달대행/음식배달", "도보 배달", "오토바이 배달"],
    },
    "병원, 간호, 연구": {
      "의료/간호": ["간호조무사/간호사", "의료기사", "간병/요양보호사", "원무/코디네이터"],
      "연구/실험": ["실험/연구보조", "임상시험", "생동성 실험", "연구원/RA"],
    },
    "교육, 강사": {
      "운동/예체능": ["요가/필라테스 강사", "피트니스 트레이너", "레저스포츠 강사", "스포츠 코치", "방송댄스 강사"],
      "학교/학원": ["유아/유치원", "방문/학습지", "보조교사", "자격증/기술학원", "입시학원 강사"],
    }
  };

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _animationController.forward();
  }

  void addLocation(String location) {
    if (!mounted) return; // 위젯이 dispose된 상태인지 확인
    setState(() {
      if (selectedLocations.contains(location)) return;
      if (selectedLocations.length >= 3) selectedLocations.removeAt(0);
      selectedLocations.add(location);
    });
  }

  void _onCategorySelected(String category) {
    setState(() {
      selectedCategory = category;
      selectedSubCategories = categorizedItems[category]?.keys.toList() ?? [];
      selectedSubCategory = ""; // 중분류 초기화
      selectedItem = ""; // 소분류 초기화
    });
  }

  void _onSubCategorySelected(String subCategory) {
    setState(() {
      selectedSubCategory = subCategory;
      selectedItem = ""; // 소분류 초기화
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _closePopup() {
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;

    return GestureDetector(
      onTap: _closePopup,
      child: Scaffold(
        backgroundColor: Colors.black54,
        body: GestureDetector(
          onTap: () {},
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: _slideAnimation,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: screenWidth,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(25),
                      topRight: Radius.circular(25),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildMainHeader(),
                      _buildSubHeader(),
                      _buildContent(),
                      _buildFooter(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle,
            color: Color.fromARGB(255, 0, 0, 0),
            size: 24,
          ),
          const SizedBox(width: 8),
          const Text(
            '업직종 선택',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color.fromARGB(255, 0, 0, 0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubHeader() {
    return Container(
      width: double.infinity, // 화면의 전체 너비를 사용
      color: const Color(0xFFF5F5F5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 10),
            height: 35,
            decoration: BoxDecoration(
              color: Colors.white,
              border:
                  Border.all(color: Color.fromARGB(255, 0, 0, 0), width: 0.5),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Row(
              children: [
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    '구직을 원하시는 업직종을 검색해주세요.',
                    style: TextStyle(
                      color: Color(0xFFC2C2C2),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                const Icon(Icons.search, color: Color.fromARGB(255, 0, 0, 0)),
                const SizedBox(width: 9),
              ],
            ),
          ),
          // Location Chips
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 15),
            child: Row(
              children: [
                const SizedBox(width: 25),
                ...selectedLocations.map((location) => Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: _buildChip(location, const Color(0x4C7851A9),
                          const Color(0x662F2043)),
                    )),
              ],
            ),
          ),
          SizedBox(height: 10),
          // 시/도와 시/군/구 버튼 추가
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 0),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 35,
                    decoration: BoxDecoration(
                      border:
                          Border.all(color: const Color(0xFFC2C2C2), width: 1),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '대분류',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 35,
                    decoration: BoxDecoration(
                      border:
                          Border.all(color: const Color(0xFFC2C2C2), width: 1),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '중분류',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 35,
                    decoration: BoxDecoration(
                      border:
                          Border.all(color: const Color(0xFFC2C2C2), width: 1),
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(5),
                        bottomRight: Radius.circular(5),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '소분류',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String text, Color backgroundColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Row(
        children: [
          // 1. 왼쪽: 대분류 리스트
          Expanded(
            flex: 1,
            child: Container(
              height: 450,
              decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
              child: ListView.builder(
                itemCount: categorizedItems.keys.length,
                itemBuilder: (context, index) {
                  final category = categorizedItems.keys.elementAt(index);
                  final isSelected = category == selectedCategory;

                  return GestureDetector(
                    onTap: () => _onCategorySelected(category),
                    child: Container(
                      height: 50,
                      color: isSelected
                          ? Color.fromARGB(255, 0, 0, 0)
                          : Colors.white,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 20),
                      child: Text(
                        category,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // 2. 가운데: 중분류 리스트
          Expanded(
            flex: 1,
            child: Container(
              height: 450,
              decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
              child: ListView.builder(
                itemCount: selectedSubCategories.length,
                itemBuilder: (context, index) {
                  final subCategory = selectedSubCategories[index];
                  final isSelected = subCategory == selectedSubCategory;

                  return GestureDetector(
                    onTap: () => _onSubCategorySelected(subCategory),
                    child: Container(
                      height: 50,
                      color: isSelected ? Colors.black : Colors.white,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 20),
                      child: Text(
                        subCategory,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // 3. 오른쪽: 소분류 리스트
          Expanded(
            flex: 1,
            child: Container(
              height: 450,
              decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
              child: ListView.builder(
                itemCount: (selectedSubCategory.isNotEmpty &&
                        categorizedItems.containsKey(selectedCategory) &&
                        categorizedItems[selectedCategory]!
                            .containsKey(selectedSubCategory))
                    ? categorizedItems[selectedCategory]![selectedSubCategory]!
                        .length
                    : 0,
                itemBuilder: (context, index) {
                  final item = categorizedItems[selectedCategory]
                          ?[selectedSubCategory]?[index] ??
                      "";
                  final isSelected = item == selectedItem;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedItem = item;
                      });
                      addLocation(item);
                    },
                    child: Container(
                      height: 50,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 20),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.black.withOpacity(0.2)
                            : Colors.white,
                      ),
                      child: Text(
                        item,
                        style: TextStyle(
                          color: isSelected ? Colors.black : Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ElevatedButton(
            onPressed: () {
              if (Navigator.canPop(context)) {
                // Navigator가 Pop 가능한지 확인
                Navigator.pop(context); // 팝업 닫기
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 255, 255, 255),
              minimumSize: const Size(150, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            child: const Text(
              '닫기',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color.fromARGB(255, 0, 0, 0),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: selectedItem.isNotEmpty
                ? () async {
                    if (_isProcessing) return; // 이미 처리 중이면 무시
                    _isProcessing = true;

                    Navigator.pop(context, {
                      'category': selectedCategory,
                      'sub': selectedSubCategory,
                      'item': selectedItem,
                    });

                    _isProcessing = false; // 처리 완료 후 해제
                  }
                : null, // 오른쪽 아이템을 고르지 않은 경우 버튼 비활성화
            style: ElevatedButton.styleFrom(
              backgroundColor: selectedItem.isNotEmpty
                  ? Color.fromARGB(255, 0, 0, 0) // 활성화된 상태의 배경색
                  : Color.fromARGB(255, 0, 0, 0), // 비활성화된 상태의 배경색
              minimumSize: const Size(150, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            child: const Text(
              '확인',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
