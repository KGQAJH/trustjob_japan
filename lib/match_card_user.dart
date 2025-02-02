import 'package:flutter/material.dart';
import 'dart:math';
import 'components/top_navigation_bar_nomal_form.dart';

class MatchCorpCardInfo extends StatefulWidget {
  @override
  _MatchCorpCardInfoState createState() => _MatchCorpCardInfoState();
}

class _MatchCorpCardInfoState extends State<MatchCorpCardInfo> {
  Map<String, dynamic>? userInfo;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeDummyData(); // 더미 데이터 초기화
  }

  // 임의 데이터 초기화
  void _initializeDummyData() async {
    await Future.delayed(const Duration(seconds: 1)); // 로딩 시뮬레이션
    setState(() {
      isLoading = false;
      userInfo = {
        'address': 4, // 0~5 사이 값
        'age': 3, // 0~5 사이 값
        'career': 5, // 0~5 사이 값
        'salary': 2, // 0~5 사이 값
        'gender': 1, // 0~5 사이 값
      };
    });
  }

  void _refreshUserData() {
    setState(() {
      isLoading = true;
      userInfo = null;
    });
    _initializeDummyData(); // 더미 데이터를 다시 로드
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : GestureDetector(
              onHorizontalDragEnd: (details) {
                if (details.primaryVelocity! > 0) {
                  _refreshUserData();
                }
              },
              child: Column(
                children: [
                  const FixedBar(),
                  const TopNavigationBarNomalForm(title: "지원자 카드"),
                  Expanded(
                    child: userInfo == null
                        ? Center(child: CircularProgressIndicator())
                        : Column(
                            children: [
                              _buildUserImage(),
                              _buildStatusBar(),
                              _buildBottomButtons(),
                            ],
                          ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildUserImage() {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          height: 450, // 아이콘 프레임의 높이
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(Icons.person, size: 500, color: Colors.grey[700]),
        ),
        Positioned(
          top: 10,
          right: 70,
          child: CircleAvatar(
            radius: 20,
            backgroundColor: Colors.purple,
            child: Icon(Icons.favorite, size: 20, color: Colors.white),
          ),
        ),
        Positioned(
          top: 10,
          right: 20,
          child: CircleAvatar(
            radius: 20,
            backgroundColor: Colors.purple,
            child: Icon(Icons.message, size: 20, color: Colors.white),
          ),
        ),
        Positioned(
          bottom: 0, // 아이콘 프레임의 하단과 정확히 일치
          left: 0,
          right: 0,
          child: _buildUserScores(), // 점수 UI
        ),
      ],
    );
  }

  Widget _buildUserScores() {
    return Container(
      height: 100, // 점수 UI의 높이
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple.withOpacity(0.6), Colors.transparent],
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(0),
          bottomRight: Radius.circular(0),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildScoreColumn("매칭점수", "3점"),
          _buildScoreColumn("적합률", "50% 이하"),
          _buildScoreColumn("최종멘트", "필요한 인재!"),
        ],
      ),
    );
  }

  Widget _buildScoreColumn(String label, String value) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBar() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      width: 300,
      height: 300,
      child: CustomPaint(
        painter: StatusPainter({
          '위치': 1.5,
          '나이': 2.0,
          '주소': 1.0,
          '업직종': 1.8,
          '최소 근무': 0.8,
          '근무조건': 1.2,
        }),
      ),
    );
  }

  Widget _buildBottomButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 30),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildButton("이전", const Color.fromARGB(255, 170, 128, 177)),
          _buildButton("다음", const Color.fromARGB(255, 154, 81, 163)),
        ],
      ),
    );
  }

  Widget _buildButton(String text, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 5),
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class StatusPainter extends CustomPainter {
  final Map<String, double> categoryScores;

  StatusPainter(this.categoryScores);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 3;
    final angleStep = 2 * pi / categoryScores.length;

    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.blue.withOpacity(0.3)
      ..strokeWidth = 1;

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = const Color.fromARGB(255, 134, 0, 134).withOpacity(0.5);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color.fromARGB(255, 145, 3, 150)
      ..strokeWidth = 2;

    // Draw concentric grid
    for (int i = 1; i <= 4; i++) {
      final currentRadius = radius * (i / 4);
      final points = List.generate(categoryScores.length, (index) {
        final angle = angleStep * index - pi / 2;
        return Offset(
          center.dx + currentRadius * cos(angle),
          center.dy + currentRadius * sin(angle),
        );
      });
      final path = Path()..addPolygon(points, true);
      canvas.drawPath(path, gridPaint);
    }

    // Draw category polygon
    final categoryPoints = List.generate(categoryScores.length, (index) {
      final angle = angleStep * index - pi / 2;
      final value = categoryScores.values.elementAt(index) / 2; // Normalize to 0~1
      return Offset(
        center.dx + radius * value * cos(angle),
        center.dy + radius * value * sin(angle),
      );
    });
    final categoryPath = Path()..addPolygon(categoryPoints, true);
    canvas.drawPath(categoryPath, fillPaint);
    canvas.drawPath(categoryPath, borderPaint);

    // Draw category labels
    categoryScores.keys.toList().asMap().forEach((index, label) {
      final angle = angleStep * index - pi / 2;
      final labelRadius = radius + 20;
      final dx = center.dx + labelRadius * cos(angle);
      final dy = center.dy + labelRadius * sin(angle);
      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.black,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(dx - textPainter.width / 2, dy - textPainter.height / 2));
    });
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      color: Colors.white,
    );
  }
}
