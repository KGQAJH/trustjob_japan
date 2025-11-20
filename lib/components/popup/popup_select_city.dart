import 'package:flutter/material.dart';

class PopupSelectCity extends StatefulWidget {
  final Map<String, String>? existingSelectedCity;

  const PopupSelectCity({Key? key, this.existingSelectedCity})
      : super(key: key);

  @override
  State<PopupSelectCity> createState() => _PopupSelectCityState();
}

class _PopupSelectCityState extends State<PopupSelectCity>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  List<String> selectedLocations = [];
  bool _isProcessing = false;

  String selectedCategory = ""; // 왼쪽 선택된 카테고리
  String selectedItem = ""; // 오른쪽 선택된 항목

  final List<String> categories = [
    "서울시",
    "경기도",
    "인천시",
    "강원도",
    "대전시",
    "세종시",
    "충남시",
    "충북시",
    "부산시",
    "울산시",
    "경남시",
    "경북시",
    "대구시",
    "광주시",
    "전남시",
    "전북시",
    "제주도",
    "상관없음"
  ];

  final Map<String, List<String>> items = {
    "서울시": [
      "서울 전체",
      "강남구",
      "강동구",
      "강북구",
      "강서구",
      "관악구",
      "광진구",
      "구로구",
      "금천구",
      "노원구",
      "도봉구",
      "동대문구",
      "마포구",
      "서대문구",
      "서초구",
      "성동구",
      "성북구",
      "송파구",
      "양천구",
      "영등포구",
      "용산구",
      "은평구",
      "종로구",
      "중구",
      "중랑구",
    ],
    "경기도": [
      "경기 전체",
      "가평군",
      "고양시 덕양구",
      "고양시 일산동구",
      "고양시 일산서구",
      "과천시",
      "광명시",
      "광주시",
      "구리시",
      "군포시",
      "김포시",
      "남양주시",
      "동두천시",
      "부천시",
      "성남시 분당구",
      "성남시 수정구",
      "성남시 중원구",
      "수원시 영통구",
      "수원시 장안구",
      "수원시 팔달구",
      "시흥시",
      "안산시 단원구",
      "안산시 상록구",
      "안성시",
      "안양시 동안구",
      "안양시 만안구",
      "양주시",
      "양평군",
      "여주시",
      "연천군",
      "오산시",
      "용인시 기흥구",
      "용인시 수지구",
      "용인시 처인구",
      "의왕시",
      "의정부시",
      "이천시",
      "파주시",
      "평택시",
      "포천시",
      "하남시",
      "화성시",
    ],
    "인천시": [
      "인천 전체",
      "강화군",
      "계양구",
      "남동구",
      "동구",
      "미추홀구",
      "부평구",
      "서구",
      "연수구",
      "옹진군",
      "중구",
    ],
    "강원도": [
      "강원 전체",
      "강릉시",
      "고성군",
      "동해시",
      "삼척시",
      "속초시",
      "양구군",
      "양양군",
      "영월군",
      "원주시",
      "인제군",
      "정선군",
      "철원군",
      "춘천시",
      "태백시",
      "평창군",
      "홍천군",
      "화천군",
      "횡성군"
    ],
    "대전시": ["대전 전체", "대덕구", "동구", "서구", "유성구", "중구"],
    "세종시": ["세종 전체", "세종시"],
    "충남시": [
      "충남 전체",
      "계롱시",
      "공주시",
      "금산군",
      "논산시",
      "당진시",
      "보령시",
      "부여군",
      "서산시",
      "서천군",
      "아산시",
      "예산군",
      "천안시 동남구",
      "천안시 서북구",
      "청양군",
      "태안군",
      "홍성군"
    ],
    "충북시": [
      "충북 전체",
      "괴산군",
      "단양군",
      "보은군",
      "영동군",
      "옥천군",
      "음성군",
      "제천시",
      "증평군",
      "청주시 상당구",
      "청주시 서원구",
      "청주시 청권구",
      "청주시 흥덕구",
      "충주시"
    ],
    "부산시": [
      "부산 전체",
      "강서구",
      "금정구",
      "기장군",
      "남구",
      "동구",
      "동래구",
      "부산진구",
      "북구",
      "사상구",
      "사하구",
      "서구",
      "수영구",
      "연제구",
      "영도구",
      "중구",
      "해운대구"
    ],
    "울산시": ["울산 전체", "남구", "동구", "북구", "울주군", "중구"],
    "경남시": [
      "경남 전체",
      "거제시",
      "거창군",
      "고성군",
      "김해시",
      "남해군",
      "밀양시",
      "사천시",
      "산청군",
      "양산시",
      "의령군",
      "진주시",
      "창녕군",
      "창원시 마산합포구",
      "창원시 마산회원구",
      "창원시 성산구",
      "창원시 의창구",
      "창원시 진해구",
      "통영시",
      "하동군",
      "함안군",
      "함양군",
      "합천군"
    ],
    "경북시": [
      "경북 전체",
      "경산시",
      "경주시",
      "공령군",
      "구미시",
      "김천시",
      "문경시",
      "봉화군",
      "상주시",
      "성주군",
      "안동시",
      "영덕군",
      "영양군",
      "영주시",
      "영천시",
      "예천군",
      "울릉군",
      "울진군",
      "의성군",
      "청도군",
      "청송군",
      "칠곡군",
      "포항시 남구",
      "포항시 북구"
    ],
    "대구시": ["대구 전체", "군위군", "남구", "달서구", "달성군", "동구", "북구", "서구", "수성구", "중구"],
    "광주시": ["광주 전체", "광산구", "남구", "동구", "북구", "서구"],
    "전남시": [
      "전남 전체",
      "강진군",
      "고흥군",
      "곡성군",
      "광양시",
      "구례군",
      "나주시",
      "담양군",
      "목포시",
      "무안군",
      "보성군",
      "순천시",
      "신안군",
      "여수시",
      "영광군",
      "영암군",
      "완도군",
      "장성군",
      "장흥군",
      "진도군",
      "함평군",
      "해남군",
      "화순군"
    ],
    "전북시": [
      "전북 전체",
      "고창군",
      "군산시",
      "김제시",
      "남원시",
      "무주군",
      "부안군",
      "순창군",
      "완주군",
      "익산시",
      "임실군",
      "장수군",
      "전주시 덕진구",
      "전주시 완산구",
      "정읍시",
      "진안군"
    ],
    "제주도": ["제주 전체", "서귀포시", "제주시"],
    "상관없음": ["지역 전체"],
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
            color: Color.fromARGB(255, 0, 0, 0),
            size: 24,
          ),
          const SizedBox(width: 8),
          const Text(
            '근무 지역',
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
                    '시/도 또는 시/군/구로 검색해주세요.',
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
                _buildChip('현재 위치', Color.fromARGB(255, 0, 0, 0), Colors.white),
                const SizedBox(width: 10),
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
                      '시/도',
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
                      '시/군/구',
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
                              ? Color.fromARGB(255, 0, 0, 0)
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
                                  ? Color.fromARGB(255, 0, 0, 0)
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

                    Navigator.pop(context, selectedItem); // 선택된 값 반환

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
