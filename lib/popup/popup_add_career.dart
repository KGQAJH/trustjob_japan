import 'package:flutter/material.dart';



class PopupAddCareer extends StatefulWidget {
  const PopupAddCareer({Key? key}) : super(key: key);

  @override
  State<PopupAddCareer> createState() => _PopupAddCareerState();
}

class _PopupAddCareerState extends State<PopupAddCareer>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1), // 화면 아래에서 시작
      end: Offset.zero, // 화면 위치로 이동
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _animationController.forward(); // 애니메이션 실행
  }

  @override
  void dispose() {
    _animationController.dispose(); // 컨트롤러 해제
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    return Align(
      alignment: Alignment.bottomCenter, // 하단 정렬
      child: SlideTransition(
        position: _slideAnimation,
        child: Container(
          width: screenWidth, // 화면 전체 너비
          height: screenHeight * 0.9, // 화면 높이의 90%
          decoration: BoxDecoration(
            color: Colors.white, // 팝업 배경 흰색
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(25),
              topRight: Radius.circular(25),
            ),
          ),
          child: Column(
            children: [
              _buildHeader(),
              Expanded(child: _buildContent()),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: const Text(
        '경력사항',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

Widget _buildContent() {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start, // 상단 정렬
          children: [
            const Text(
              '회사명',
              style: TextStyle(
                fontSize: 16,
                color: Colors.black, // 검은색 폰트
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 2), // 텍스트와 아이콘 사이 여백
            Baseline(
              baseline: 12, // 텍스트 상단 기준 배치
              baselineType: TextBaseline.alphabetic,
              child: Icon(
                Icons.fiber_manual_record,
                color: Colors.red, // 강조 아이콘 색상
                size: 8, // 아이콘 크기
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          decoration: InputDecoration(
            hintText: '회사명을 입력해주세요',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            filled: true,
            fillColor: const Color(0xfff9f9f9),
          ),
        ),
      ],
    ),
  );
}



  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ElevatedButton(
        onPressed: () {
          Navigator.pop(context); // 팝업 닫기
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xff7851a9),
          minimumSize: const Size(double.infinity, 50), // 버튼 너비를 전체로 설정
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: const Text('등록'),
      ),
    );
  }
}

