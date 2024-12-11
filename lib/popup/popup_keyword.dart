import 'dart:convert';
import 'package:flutter/material.dart';

class PopupKeyWordInput extends StatefulWidget {
  final Map<String, String>? existingCareer;
  

  const PopupKeyWordInput({Key? key, this.existingCareer}) : super(key: key);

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

  // 기본 키워드 리스트
  final List<String> items = [
    '기본 키워드 1',
    '기본 키워드 2',
    '기본 키워드 3',
    '기본 키워드 4',
    '기본 키워드 5',
  ];

  final TextEditingController _textController = TextEditingController();
  final Set<String> selectedItems = {}; // 선택된 항목 저장



  @override
  void initState() {
    super.initState();
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _textController.dispose();
    super.dispose();
  }

  // 팝업 닫기
  void _closePopup() {
    Navigator.pop(context);
  }

  // 키워드 추가 함수
  void _addKeyword(String keyword) {
    if (keyword.isEmpty) return;

    // 서버 요청 부분 주석 처리
    /*
    final url = Uri.parse('http://localhost:8000/check_keyword');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'keyword': keyword}),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['exists'] == true) {
          // 키워드가 이미 존재하는 경우
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('키워드가 이미 존재합니다.')),
          );
        } else {
          // 키워드 추가 성공
          setState(() {
            items.add(keyword);
          });
          _textController.clear(); // 입력 필드 초기화
        }
      } else {
        // 서버 오류 처리
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('서버 요청 실패. 다시 시도해주세요.')),
        );
      }
    } catch (e) {
      // 연결 오류 처리
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('서버에 연결할 수 없습니다.')),
      );
    }
    */

    // 서버 없이 추가 처리
    setState(() {
      if (!items.contains(keyword)) {
        items.add(keyword);
        _textController.clear();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('키워드가 이미 존재합니다.')),
        );
      }
    });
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

  // 키워드 입력 및 추가 버튼
  Widget _buildSearchBtn() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _textController,
              decoration: const InputDecoration(
                hintText: '키워드 입력',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 10,
                ),
              ),
            ),
          ),
           const SizedBox(width: 10),
          ElevatedButton(
            onPressed: () => _addKeyword(_textController.text),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff7851a9),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero), // 사각형 버튼
              minimumSize: const Size(100, 50), // 높이 30으로 지정
            ),
            child: const Text('추가'),
          ),
        ],
      ),
    );
  }

  // 키워드 리스트 UI
  Widget _buildDbListKeyWord() {
    return Expanded(
      child: ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          final isSelected = selectedItems.contains(item);

          return ListTile(
            leading: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: const Color(0xff7851a9), // 보라색 배경
                borderRadius: BorderRadius.circular(20), // 원형
              ),
              alignment: Alignment.center,
              child: Text(
                '${index + 1}', // 넘버 표시
                style: const TextStyle(
                  color: Colors.white, // 흰색 텍스트
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              item,
              style: TextStyle(
              color: isSelected ? const Color(0xff7851a9) : Colors.black, // 선택 시 보라색, 아니면 검은색
              ),
            ),
            trailing: isSelected
                ? const Icon(Icons.check, color: Color(0xff7851a9)) // 선택된 경우 체크 아이콘
                : null,
            onTap: () {
              setState(() {
                if (isSelected) {
                  selectedItems.remove(item); // 선택 해제
                } else {
                  selectedItems.add(item); // 선택 추가
                }
              });
            },
          );
        },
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
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildMainHeader(),
                      const SizedBox(height: 20),
                      _buildSubToolTip(),
                      const SizedBox(height: 10),
                      _buildSearchBtn(),
                      const SizedBox(height: 20),
                      _buildDbListKeyWord(),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context, items),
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
