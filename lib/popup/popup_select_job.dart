import 'package:flutter/material.dart';

class PopupSelectJob extends StatefulWidget {
  final Map<String, String>? existingSelectedJob;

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


  String selectedCategory = ""; // 왼쪽 선택된 카테고리
  String selectedItem = ""; // 오른쪽 선택된 항목

  final List<String> categories = [
    "외식, 음료",
    "매장 관리,판매",
    "서비스",
    "사무직",
    "고객상담, 리서치, 영업",
    "생산, 건설, 노무",
    "IT, 기술",
    "디자인",
    "미디어",
    "운전, 배달",
    "병원, 간호, 연구",
    "교육, 강사",
  ];


  final Map<String, List<String>> items = {
    "외식, 음료": ["서빙","주방장/조리사","주방보조/설거지","바리스타","제과제빵사","일반음식점","레스토랑","패밀리 레스토랑","패스트푸드점","치킨/피자 전문점","커피 전문점","아이스크림/디저트","베이커리/도넛/떡","호프/일반 주점","바(Bar)","급식/푸드 시스템","도시락/반찬"],
    "매장 관리,판매": ["매장 관리/판매","캐셔/카운터","판촉 도우미","MD/쇼핑몰 운영","백화점/쇼핑몰","유통점/마트","도소매/전통시장","편의점","의류/잡화/쥬얼리 매장","뷰티/헬스 스토어","휴대폰/전자기기 매장","가구/침구/인테리어","생활용품샵","서점/문구/팬시","약국","농수산/청과/축산","화훼/꽃집","스터디룸/독서실/고시원","PC방","노래방","볼링/당구장","스크린 골프/야구","DVD/멀티방/만화카페","오락실/게임장","이색테마카페","키즈카페","찜질방/사우나/스파","피트니스/스포츠","고속도로 휴게소","매장관리/판매/기타"],
    "서비스": ["놀이공원/테마파크","호텔/리조트/숙박","여행/캠프/레포츠","영화관/공연장","전시/컨벤션/세미나","안내데스크/리셉션","주차유도/안내","보안/경비/경호","주유/세차","렌터카/차량관리","전단지 배포","청소/미화","렌탈관리/A/S","골프캐디","헤어/미용/네일샵","피부관리/마사지","반려동물케어","베이비시터/가사도우미","결혼/연회/장례도우미","이벤트/행사스텝","나레이터 모델","피팅 모델","공인중개","서비스/기타"],
    "사무직": ["사부보조","문서작성/자료조사","데이터수집/가공","비서","정리/회계보조","인사/총무","마케팅/광고/홍보","바이럴/SNS 마케팅","번역/통역","복사/출력/제본","편집/교정/교열","공공기관/공기업/협회","학교/도서관/교육기관"],
    "고객상담, 리서치, 영업": ["오프라인 영업/판매","설문조사/리서치","콜센터관리/모니터링","영업관리/지원","고객상담/인바운드","텔레마케팅/아웃바운드","쇼핑몰인바운드","금융/보험영업"],
    "생산, 건설, 노무": ["제조/가공/조립","입출고/창고관리","상하차/소화물 분류","물류피킹/포장/전산","지게차 운전","금형/사출/프레스/사상","반도체/전자부품생산","기계조작/오퍼레이터","정비/수리/설치/A/S","전기/시설물관리","운반/설치/철거","공사/건설현장","전기/칸막이/배관공사","인테리어/보수/공사","조선소","재단/재봉","생산/건설/노무/기타"],
    "IT, 기술": ["웹/콘텐츠/기획","사이트관리/기술지원","프로그래머","HTML코딩","QA/테스터/검증","시스템/네트워크/보안","PC/디지털기기 설치관리"],
    "디자인": ["웹/모바일디자인","그래픽/영상/편집디자인","제품/산업디자인","CAD/CAM/인테리어","패션/잡화디자인","기타"],
    "미디어": ["보조출연/방청","방송스텝/촬영보조","동영상 촬영/편집","사진 촬영/편집","조명/음향","방송사/프로덕션","신문/잡지/출판","기타"],
    "운전, 배달": ["화물/운송/이사","택배/배송기사","납품기사","중장비/특수차","발렛파킹","택시/대리/수행기사","버스/셔틀운전","퀵 서비스","배달대행/음식배달","도보 배달"],
    "병원, 간호, 연구": ["간호조무사/간호사","의료기사","간병/요양 보호사","원무/코디네이터","외래보조/병동보조","수의테크니션/동물보건사","실험/연구보조","생동성/임상 실험"],
    "교육, 강사": ["요가/필라테스 강사","피트니스 트레이너","레져스포츠 강사","예체능 강사","유아/유치원","등하원/승하차 도우미","방문/학습지","보조교사","자격증/기술학원","국비교육기관","교재/교육콘텐츠 제작","기타"] 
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
            color: Color(0xFF7851A9),
            size: 24,
          ),
          const SizedBox(width: 8),
          const Text(
            '업직종 선택',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF7851A9),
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
            border: Border.all(color: const Color(0xFF7851A9), width: 0.5),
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
              const Icon(Icons.search, color: Color(0xFF7851A9)),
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
                    child: _buildChip(location, const Color(0x4C7851A9), const Color(0x662F2043)),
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
                    border: Border.all(color: const Color(0xFFC2C2C2), width: 1),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    '직종',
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
                    border: Border.all(color: const Color(0xFFC2C2C2), width: 1),
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(5),
                      bottomRight: Radius.circular(5),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    '세부',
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
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 1,
              child: Container(
                height: 450, // 스크롤 가능 영역의 높이
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                ),
                child: ListView.builder(
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final isSelected = category == selectedCategory;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedCategory = category;
                          selectedItem = ""; // 오른쪽 선택 초기화
                        });
                      },
                      child: Container(
                        height: 50,
                        color: isSelected
                            ? const Color(0xFF7851A9)
                            : Colors.white,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.only(left: 20), // 좌측 간격 5
                        child: Text(
                          category,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFFC2C2C2),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ), // 좌우 리스트 간격
            Expanded(
              flex: 1,
              child: Container(
                height: 450, // 스크롤 가능 영역의 높이
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                ),
                child: ListView.builder(
                  itemCount: selectedCategory.isNotEmpty
                      ? items[selectedCategory]?.length ?? 0
                      : 0,
                  itemBuilder: (context, index) {
                    final item = items[selectedCategory]![index];
                    final isSelected = item == selectedItem;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedItem = item;
                        });
                        addLocation(item); // 선택된 항목 추가
                      },
                      child: Container(
                        height: 50,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.only(left: 20), // 좌측 간격 5
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF9747FF).withOpacity(0.2)
                              : Colors.white,
                        ),
                        child: Text(
                          item,
                          style: TextStyle(
                            color: isSelected
                                ? const Color(0xFF7851A9)
                                : const Color(0xFFC2C2C2),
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
        const SizedBox(height: 20), // 상단 리스트와 다른 컴포넌트 간 간격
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
              if (Navigator.canPop(context)) { // Navigator가 Pop 가능한지 확인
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

                    Navigator.pop(context, selectedItem); // 선택된 값 반환

                    _isProcessing = false; // 처리 완료 후 해제
                  }
                : null, // 오른쪽 아이템을 고르지 않은 경우 버튼 비활성화
            style: ElevatedButton.styleFrom(
              backgroundColor: selectedItem.isNotEmpty
                  ? const Color(0xFF7851A9) // 활성화된 상태의 배경색
                  : const Color(0xFF7851A9), // 비활성화된 상태의 배경색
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
