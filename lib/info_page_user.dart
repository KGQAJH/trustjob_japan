import 'package:flutter/material.dart';
import 'dart:math';
import 'components/status_painter.dart';
import 'components/top_navigation_bar_nomal_form.dart';

class InfoPageUser extends StatefulWidget {
  @override
  _InfoPageUserState createState() => _InfoPageUserState();
}

class _InfoPageUserState extends State<InfoPageUser>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic> userInfo = {
    'name': '홍길동',
    'age': '30세',
    'career': '5년',
    'mbti': 'INFJ',
    'location': '서울특별시 강남구',
  };

  String summaryText = "사용자 요약 정보가 여기에 표시됩니다.";
  bool isHeartSelected = false;
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            const FixedBar(),
            const TopNavigationBarNomalForm(title: "내 정보"),
            _buildUserImage(screenWidth, screenHeight),
            SizedBox(height: 20),
            _buildSummaryText(screenWidth),
            SizedBox(height: screenHeight * 0.02),
            _buildStatusBar(screenWidth, screenHeight),
            _buildBottomButtons(screenWidth),
            SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildUserImage(double screenWidth, double screenHeight) {
    return Stack(
      children: [
        Container(
          width: screenWidth,
          height: screenHeight * 0.4,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
          ),
          child: Icon(Icons.person, size: screenWidth * 0.4, color: Colors.grey[700]),
        ),
        Positioned(
          top: 12,
          left: 10,
          child: Text(
            userInfo['name'],
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
        Positioned(
          top: screenHeight * 0.02,
          right: screenWidth * 0.15,
          child: GestureDetector(
            onTap: () {
              setState(() {
                isHeartSelected = !isHeartSelected;
              });
            },
            child: CircleAvatar(
              radius: screenWidth * 0.04,
              backgroundColor: Colors.purple,
              child: Icon(
                Icons.favorite,
                size: screenWidth * 0.05,
                color: isHeartSelected ? Colors.red : Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryText(double screenWidth) {
    return Container(
      width: screenWidth * 0.8,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.purple.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        summaryText,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
      ),
    );
  }

  Widget _buildStatusBar(double screenWidth, double screenHeight) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      width: screenWidth * 0.9,
      height: screenHeight * 0.4,
      child: CustomPaint(
        painter: StatusPainter({
          '위치': 1.5,
          '나이': 2.0,
          '경력': 1.8,
          'MBTI': 1.0,
        }),
      ),
    );
  }

  Widget _buildBottomButtons(double screenWidth) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildButton("수정하기", Colors.purple.shade300, () {}),
          _buildButton("지원 요청", Colors.blue.shade600, () {}),
        ],
      ),
    );
  }

  Widget _buildButton(String text, Color color, VoidCallback onPressed) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10),
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
        child: Text(text, style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
