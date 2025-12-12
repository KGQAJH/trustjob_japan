import 'package:flutter/material.dart';

class PopupSelectJob extends StatefulWidget {
  final Map<String, String>? existingSelectedJob;

  static const Map<String, List<String>> categorizedItems = {
    "서비스직": [
      "매장관리/판매",
      "유통/물류",
      "고객서비스/상담",
      "미용/뷰티",
      "음식/조리",
      "바리스타",
      "숙박/여행/관광",
      "레저/스포츠",
      "이벤트/프로모션",
      "주차/발렛",
      "안내/리셉션/매표",
      "반려동물/펫케어",
      "돌봄/요양/간병",
      "배달/라이더",
    ],
    "사무직": [
      "경영/기획/전략",
      "인사/총무/교육",
      "회계/재무/세무",
      "마케팅/광고/홍보",
      "법무/특허/규제",
      "사무보조/문서관리",
      "비서/임원지원",
      "구매/자재관리",
      "공공행정/공공기관",
      "CS/영업관리",
      "ESG/CSR",
    ],
    "생산/기술직": [
      "제조/생산/조립",
      "포장/검수/출고",
      "품질관리/검사(QC)",
      "생산관리/공정관리",
      "설비/보전/정비",
      "전기/전자기술",
      "기계/금속(CNC/밀링/선반)",
      "자동차정비/차량정비",
      "안전관리",
      "환경/폐기물관리",
    ],
    "IT/개발": [
      "웹개발",
      "앱개발",
      "게임개발",
      "프론트엔드/백엔드",
      "데이터/AI/ML",
      "DB/네트워크/보안",
      "클라우드/DevOps",
      "HW/임베디드",
      "QA/테스터",
      "IT기획/PM",
      "IT운영/테크니컬지원",
    ],
    "디자인": [
      "그래픽디자인",
      "웹/모바일디자인",
      "UI/UX디자인",
      "제품/산업디자인",
      "모션그래픽/영상",
      "3D디자인",
      "패션디자인",
      "인테리어디자인",
    ],
    "영업/판매": [
      "영업관리/지원",
      "영업기획/전략",
      "B2B/법인영업",
      "B2C/소매영업",
      "기술영업",
      "해외영업",
      "MD(상품기획)",
      "텔레마케팅/아웃바운드",
    ],
    "건설/건축": [
      "건축설계/감리",
      "토목설계/감리",
      "현장관리/시공",
      "전기/통신/소방설비",
      "건설기술/안전관리",
      "인테리어시공/실내건축",
      "건설장비운전",
    ],
    "의료/보건": [
      "의사",
      "약사",
      "간호/간호조무사",
      "물리치료/작업치료",
      "방사선사/임상병리",
      "치과위생/치기공",
      "보건/위생/검사",
      "의료기기/제약",
      "임상시험/CRA",
    ],
    "교육": [
      "유치원/초등교육",
      "중등교육",
      "고등교육",
      "학원강사",
      "기업교육/강사",
      "직업훈련/자격교육",
      "한국어교육(TESOL/외국인지도)",
      "온라인교육/크리에이터강의",
    ],
    "미디어": [
      "방송/촬영/조명",
      "연예/매니지먼트",
      "출판/편집/교정",
      "광고/카피라이팅",
      "언론/신문/기자",
      "포토그래퍼/영상촬영",
      "크리에이터/유튜버",
    ],
    "전문직": [
      "금융/보험",
      "법률/변호/노무",
      "회계/세무/감사",
      "변리사/특허",
      "번역/통역",
      "컨설팅(경영/전략)",
      "상담/심리/코칭",
    ],
    "기타": [
      "운전/배송",
      "경비/보안",
      "청소/미화",
      "시설관리/주택관리",
      "단순노무",
      "농림어업",
      "퀵서비스/지입",
      "기타",
    ],
  };

  const PopupSelectJob({Key? key, this.existingSelectedJob}) : super(key: key);

  @override
  State<PopupSelectJob> createState() => _PopupSelectJobState();
}

class _PopupSelectJobState extends State<PopupSelectJob>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  List<String> selectedLocations = [];
  bool _isProcessing = false;

  String selectedCategory = ""; // 선택된 상위 항목
  String selectedItem = ""; // 선택된 하위 항목

  final Map<String, List<String>> categorizedItems = {
    "서비스직": [
      "매장관리/판매",
      "유통/물류",
      "고객서비스/상담",
      "미용/뷰티",
      "음식/조리",
      "바리스타",
      "숙박/여행/관광",
      "레저/스포츠",
      "이벤트/프로모션",
      "주차/발렛",
      "안내/리셉션/매표",
      "반려동물/펫케어",
      "돌봄/요양/간병",
      "배달/라이더",
    ],
    "사무직": [
      "경영/기획/전략",
      "인사/총무/교육",
      "회계/재무/세무",
      "마케팅/광고/홍보",
      "법무/특허/규제",
      "사무보조/문서관리",
      "비서/임원지원",
      "구매/자재관리",
      "공공행정/공공기관",
      "CS/영업관리",
      "ESG/CSR",
    ],
    "생산/기술직": [
      "제조/생산/조립",
      "포장/검수/출고",
      "품질관리/검사(QC)",
      "생산관리/공정관리",
      "설비/보전/정비",
      "전기/전자기술",
      "기계/금속(CNC/밀링/선반)",
      "자동차정비/차량정비",
      "안전관리",
      "환경/폐기물관리",
    ],
    "IT/개발": [
      "웹개발",
      "앱개발",
      "게임개발",
      "프론트엔드/백엔드",
      "데이터/AI/ML",
      "DB/네트워크/보안",
      "클라우드/DevOps",
      "HW/임베디드",
      "QA/테스터",
      "IT기획/PM",
      "IT운영/테크니컬지원",
    ],
    "디자인": [
      "그래픽디자인",
      "웹/모바일디자인",
      "UI/UX디자인",
      "제품/산업디자인",
      "모션그래픽/영상",
      "3D디자인",
      "패션디자인",
      "인테리어디자인",
    ],
    "영업/판매": [
      "영업관리/지원",
      "영업기획/전략",
      "B2B/법인영업",
      "B2C/소매영업",
      "기술영업",
      "해외영업",
      "MD(상품기획)",
      "텔레마케팅/아웃바운드",
    ],
    "건설/건축": [
      "건축설계/감리",
      "토목설계/감리",
      "현장관리/시공",
      "전기/통신/소방설비",
      "건설기술/안전관리",
      "인테리어시공/실내건축",
      "건설장비운전",
    ],
    "의료/보건": [
      "의사",
      "약사",
      "간호/간호조무사",
      "물리치료/작업치료",
      "방사선사/임상병리",
      "치과위생/치기공",
      "보건/위생/검사",
      "의료기기/제약",
      "임상시험/CRA",
    ],
    "교육": [
      "유치원/초등교육",
      "중등교육",
      "고등교육",
      "학원강사",
      "기업교육/강사",
      "직업훈련/자격교육",
      "한국어교육(TESOL/외국인지도)",
      "온라인교육/크리에이터강의",
    ],
    "미디어": [
      "방송/촬영/조명",
      "연예/매니지먼트",
      "출판/편집/교정",
      "광고/카피라이팅",
      "언론/신문/기자",
      "포토그래퍼/영상촬영",
      "크리에이터/유튜버",
    ],
    "전문직": [
      "금융/보험",
      "법률/변호/노무",
      "회계/세무/감사",
      "변리사/특허",
      "번역/통역",
      "컨설팅(경영/전략)",
      "상담/심리/코칭",
    ],
    "기타": [
      "운전/배송",
      "경비/보안",
      "청소/미화",
      "시설관리/주택관리",
      "단순노무",
      "농림어업",
      "퀵서비스/지입",
      "기타",
    ],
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
      selectedItem = ""; // 하위 항목 초기화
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
                      '상위 항목',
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
                      '하위 항목',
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
      child: Container(
        height: 450,
        decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
        child: ListView.builder(
          itemCount: categorizedItems.keys.length,
          itemBuilder: (context, index) {
            final category = categorizedItems.keys.elementAt(index);
            final isCategorySelected = category == selectedCategory;
            final items = categorizedItems[category] ?? [];
            
            return Column(
              children: [
                // 상위 항목
                GestureDetector(
                  onTap: () => _onCategorySelected(category),
                  child: Container(
                    height: 50,
                    color: isCategorySelected
                        ? Color.fromARGB(255, 0, 0, 0)
                        : Colors.white,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 20),
                    child: Text(
                      category,
                      style: TextStyle(
                        color: isCategorySelected ? Colors.white : Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                // 하위 항목 프레임 (상위 항목이 선택되었을 때만 표시)
                if (isCategorySelected)
                  Container(
                    width: double.infinity,
                    color: Colors.grey.shade100,
                    child: Column(
                      children: items.map((item) {
                        final isItemSelected = item == selectedItem;
                        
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
                            padding: const EdgeInsets.only(left: 40),
                            decoration: BoxDecoration(
                              color: isItemSelected
                                  ? Colors.black.withOpacity(0.2)
                                  : Colors.transparent,
                            ),
                            child: Text(
                              item,
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
              ],
            );
          },
        ),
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

                    Navigator.pop(context, selectedItem);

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
