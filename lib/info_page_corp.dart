import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form.dart';

class InfoPageCorp extends StatefulWidget {
  @override
  _InfoPageCorpState createState() => _InfoPageCorpState();
}

class _InfoPageCorpState extends State<InfoPageCorp> {
  Map<String, dynamic> corpInfo = {
    'corp_name': 'ABC 게임즈',
    'industry': '게임 개발',
    'location': '서울특별시 강남구',
    'established_year': '2010년',
  };

  String summaryText = "회사 요약 정보가 여기에 표시됩니다.";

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
            const TopNavigationBarNomalForm(title: "회사 정보"),
            _buildCorpImage(screenWidth, screenHeight),
            SizedBox(height: 20),
            _buildSummaryText(screenWidth),
            SizedBox(height: screenHeight * 0.02),
            _buildBottomButtons(screenWidth),
            SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildCorpImage(double screenWidth, double screenHeight) {
    return Container(
      width: screenWidth,
      height: screenHeight * 0.4,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Icon(Icons.business, size: screenWidth * 0.4, color: Colors.grey[700]),
    );
  }

  Widget _buildSummaryText(double screenWidth) {
    return Container(
      width: screenWidth * 0.8,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        summaryText,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
      ),
    );
  }

  Widget _buildBottomButtons(double screenWidth) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildButton("수정하기", Colors.blue.shade300, () {}),
        _buildButton("지원하기", Colors.green.shade600, () {}),
      ],
    );
  }

  Widget _buildButton(String text, Color color, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(backgroundColor: color),
      child: Text(text, style: TextStyle(color: Colors.white)),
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
