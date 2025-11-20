import 'dart:convert';
import 'package:flutter/material.dart';

class PopupKeyWordInput extends StatefulWidget {
  final String dbKey; // dbKey 추가
  final List<String> initialSelectedItems; // 초기 선택 항목 추가

  const PopupKeyWordInput({
    Key? key,
    required this.dbKey,
    required this.initialSelectedItems, // 초기 선택 항목 받기
  }) : super(key: key);

  @override
  State<PopupKeyWordInput> createState() => _PopupKeyWordInputState();
}

class _PopupKeyWordInputState extends State<PopupKeyWordInput>
    with SingleTickerProviderStateMixin {
  // 애니메이션 관련 변수
  late final AnimationController _animationController = AnimationController(
    duration: const Duration(milliseconds: 300),
    vsync: this,
  );

  late final Animation<Offset> _slideAnimation = Tween<Offset>(
    begin: const Offset(0, 1),
    end: Offset.zero,
  ).animate(CurvedAnimation(
    parent: _animationController,
    curve: Curves.easeOut,
  ));
  List<String> filteredItems = [];
  List<String> items = []; // 키워드 리스트
  final TextEditingController _textController = TextEditingController();
  late Set<String> selectedItems; // 선택된 항목 저장

  @override
  void initState() {
    super.initState();
    _animationController.forward();
    _fetchInitialData(); // 초기 데이터 로드
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(PopupKeyWordInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSelectedItems != oldWidget.initialSelectedItems) {
      _updateFromInitialValues();
    }
  }

  void _updateFromInitialValues() {
    selectedItems = widget.initialSelectedItems.toSet(); // 초기 선택 항목 반영
  }

  @override
  void dispose() {
    _animationController.dispose();
    _textController.dispose();
    super.dispose();
  }

  // 초기 데이터 로드
  void _fetchInitialData() {
    setState(() {
      items = _getMockData(widget.dbKey); // dbKey에 따라 데이터 로드
      filteredItems = List.from(items); // 초기 데이터 필터링된 리스트에 복사
    });
  }

  void _closePopup() {
    Navigator.pop(context);
  }

  void _searchKeyword(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredItems = List.from(items); // 검색어가 비어있을 경우 모든 항목 표시
      } else {
        filteredItems = items
            .where((item) => item.toLowerCase().contains(query.toLowerCase()))
            .toList(); // 필터링
      }
    });
  }

  // dbKey에 따른 Mock Data
  List<String> _getMockData(String dbKey) {
    switch (dbKey) {
      case 'jobexp':
        return [
          // IT 관련
          '개발', '데이터 분석', '보안', 'IT 운영', 'AI 연구', '블록체인', '클라우드 엔지니어',

          // 디자인·미디어
          '디자인', 'UX/UI 디자인', '그래픽 디자인', '영상 디자인', '제품 디자인', '일러스트레이터', '웹 디자인',

          // 기획·경영
          '기획', '프로젝트 매니저', '서비스 기획', '사업 기획', '콘텐츠 기획', '전략 기획',
          '경영', '인사(HR)', '컨설팅', '재무', '스타트업', '창업', '공무원',

          // 마케팅·홍보·광고
          '마케팅', '디지털 마케팅', '광고', 'SNS 마케팅', '퍼포먼스 마케팅', '브랜드 관리',
          'PR', '홍보', '이벤트 기획', '시장 조사',

          // 영업·판매·CS
          '영업', 'B2B 영업', 'B2C 영업', '해외 영업', '도매업', '소매업', '유통업', '고객 서비스',
          'CRM', '콜센터', 'CS 매니저',

          // 금융·회계·자산 관리
          '금융', '은행원', '투자', '회계', '세무', '보험', '자산관리', '증권', '핀테크',

          // 법률·정책
          '법률', '변호사', '법무', '판사', '검사', '정치', '행정',

          // 의료·보건
          '의료', '의사', '한의사', '치과의사', '약사', '간호사', '물리치료사', '임상심리사',
          '보건 행정', '의료 기기', '응급 구조',

          // 교육·강의
          '교육', '강사', '교사', '교수', '코딩 강사', '입시 컨설턴트', '유아 교육', '학원 운영',

          // 제조·기술·엔지니어
          '제조', '기계 엔지니어', '전기 엔지니어', '전자 엔지니어', '반도체', '로봇공학',
          '자동차 엔지니어', '드론 기술', '설비 엔지니어', '품질 관리',

          // 건설·부동산·설계
          '건축', '토목', '인테리어 디자인', '공간 기획', '부동산 개발', '부동산 중개', '시공 관리', '조경',

          // 물류·운송
          '물류', '유통', '창고 관리', '택배', '해운', '항공 운송', '배송', '드라이버', '물류 관리',

          // 문화·예술·스포츠
          '예술', '화가', '조각가', '사진작가', '배우', '성우', '작곡가', '음악가', '연출',
          '방송 제작', '미디어', '스포츠', '트레이너', '요가 강사',

          // 요식업·뷰티·서비스
          '요식업', '카페 운영', '레스토랑', '푸드트럭', '베이커리', '바리스타', '쉐프',
          '소매업', '패션', '뷰티', '미용사', '네일아트', '헤어디자이너',
          '서비스업', '호텔리어', '여행 가이드', '항공 승무원', '웨딩 플래너'
        ];

      case 'mbti':
        return [
          'INTJ',
          'INTP',
          'ENTJ',
          'ENTP',
          'INFJ',
          'INFP',
          'ENFJ',
          'ENFP',
          'ISTJ',
          'ISFJ',
          'ESTJ',
          'ESFJ',
          'ISTP',
          'ISFP',
          'ESTP',
          'ESFP'
        ];
      case 'status':
        return [
          // 분석형 (INTJ, INTP, ENTJ, ENTP)
          '전략적', '독립적', '계획적', '논리적', '미래지향적', // INTJ
          '창의적', '호기심 많음', '분석적', '논리적', '유연한 사고', // INTP
          '리더십', '결단력', '추진력', '조직적', '효율적', // ENTJ
          '도전적', '혁신적', '말재주 있음', '창의적', '논쟁 좋아함', // ENTP

          // 외교형 (INFJ, INFP, ENFJ, ENFP)
          '직관적', '통찰력 있음', '공감능력 뛰어남', '이상주의적', // INFJ
          '감성적', '창의적', '가치 중심적', '예술적', // INFP
          '리더십', '사교적', '따뜻한 리더', '타인에게 동기부여', // ENFJ
          '자유로운 영혼', '열정적', '창의적', '즉흥적', // ENFP

          // 관리자형 (ISTJ, ISFJ, ESTJ, ESFJ)
          '성실함', '책임감 강함', '조직적', '현실적', '신뢰감 있음', // ISTJ
          '헌신적', '따뜻함', '친절함', '세심함', '배려심 많음', // ISFJ
          '강한 책임감', '리더십', '조직적', '목표 지향적', // ESTJ
          '사교적', '배려심 많음', '친절함', '팀워크 중시', // ESFJ

          // 탐험가형 (ISTP, ISFP, ESTP, ESFP)
          '논리적', '실용적', '독립적', '문제 해결 능력', // ISTP
          '창의적', '감성적', '예술적', '자유로운 사고', // ISFP
          '에너제틱', '도전적', '현실적', '모험을 즐김', // ESTP
          '사교적', '유머러스함', '긍정적', '즉흥적' // ESFP
        ];

      default:
        return [];
    }
  }

  // 헤더 UI
  Widget _buildMainHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: const [
          Icon(
            Icons.check_circle,
            color: Color.fromARGB(255, 0, 0, 0),
            size: 24,
          ),
          SizedBox(width: 8),
          Text(
            '키워드 설정',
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

  Widget _buildSubToolTip() {
    return Container(
      color: Colors.white,
      child: Container(
        width: double.infinity,
        height: 140,
        color: const Color(0xfff5f5f5),
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
        child: const Text(
          '나와 어울리는 키워드를 선택하여 채용률을 높혀보세요!\n\n* 리스트에 있는 키워드는 동일 업종 내 다른 사람들이 사용중인 키워드입니다! \n (최대 3개까지 선택 가능합니다.)',
          textAlign: TextAlign.left,
          style: TextStyle(
            fontSize: 15,
            color: Color(0xff000000),
            fontFamily: 'NotoSansKR-Bold',
            fontWeight: FontWeight.normal,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }

  // 키워드 리스트 UI
  Widget _buildDbListKeyWord() {
    return Expanded(
      child: ListView.builder(
        itemCount: filteredItems.length,
        itemBuilder: (context, index) {
          final item = filteredItems[index];
          final isSelected = selectedItems.contains(item);

          return ListTile(
            leading: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Color.fromARGB(255, 0, 0, 0),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              item,
              style: TextStyle(
                color: isSelected ? Color.fromARGB(255, 0, 0, 0) : Colors.black,
              ),
            ),
            trailing: isSelected
                ? const Icon(Icons.check, color: Color.fromARGB(255, 0, 0, 0))
                : null,
            onTap: () {
              setState(() {
                if (isSelected) {
                  // 이미 선택된 항목을 클릭한 경우 선택 해제
                  selectedItems.remove(item);
                } else {
                  // 3개 초과 시 가장 오래된 항목 제거
                  if (selectedItems.length >= 3) {
                    selectedItems.remove(selectedItems.first); // 가장 오래된 항목 제거
                  }
                  selectedItems.add(item); // 새 항목 추가
                }
              });
            },
          );
        },
      ),
    );
  }

  // 키워드 검색 필드
  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: TextField(
        controller: _textController,
        onChanged: (value) => _searchKeyword(value), // 입력값 변경 시 필터링
        style: const TextStyle(
          // 텍스트 스타일 추가
          color: Colors.black, // 입력된 텍스트 색상을 검은색으로 설정
          fontSize: 16,
        ),
        decoration: const InputDecoration(
          hintText: '키워드 검색',
          hintStyle: TextStyle(color: Colors.grey), // 힌트 텍스트 색상 설정
          border: OutlineInputBorder(),
          contentPadding: EdgeInsets.symmetric(
            vertical: 10,
            horizontal: 10,
          ),
          prefixIcon: Icon(Icons.search), // 검색 아이콘 추가
        ),
      ),
    );
  }

  // 전체 UI 빌드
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
                  height: 680,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(25),
                      topRight: Radius.circular(25),
                    ),
                  ),
                  child: Column(
                    children: [
                      _buildMainHeader(),
                      const SizedBox(height: 20),
                      _buildSubToolTip(),
                      const SizedBox(height: 10),
                      _buildSearchField(),
                      const SizedBox(height: 20),
                      _buildDbListKeyWord(),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () =>
                            Navigator.pop(context, selectedItems.toList()),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color.fromARGB(255, 0, 0, 0),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.zero),
                          minimumSize: const Size(double.infinity, 50),
                        ),
                        child: const Text(
                          '등록',
                          style: TextStyle(fontSize: 18, color: Colors.white),
                        ),
                      ),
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
}
