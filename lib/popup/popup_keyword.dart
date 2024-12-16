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
        return ['개발', '디자인', '기획', 'aaa'];
      case 'mbti':
        return ['ENFP', 'ISTJ', 'INTP'];
      case 'status':
        return ['성실함', '창의력', '리더십'];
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
            color: Color(0xFF7851A9),
            size: 24,
          ),
          SizedBox(width: 8),
          Text(
            '키워드 설정',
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
                color: const Color(0xff7851a9),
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
                color: isSelected ? const Color(0xff7851a9) : Colors.black,
              ),
            ),
            trailing: isSelected
                ? const Icon(Icons.check, color: Color(0xff7851a9))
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
        style: const TextStyle( // 텍스트 스타일 추가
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
                        onPressed: () => Navigator.pop(context, selectedItems.toList()),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff7851a9),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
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