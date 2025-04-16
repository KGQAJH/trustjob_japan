import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'components/top_navigation_bar_nomal_form.dart';

class MatchUserCardUnified extends StatefulWidget {
  final Map<String, dynamic> item;
  final String userId;
  final List<Map<String, dynamic>> allCorps;
  final int currentIndex;

  const MatchUserCardUnified({
    Key? key,
    required this.item,
    required this.userId,
    required this.allCorps,
    required this.currentIndex,
  }) : super(key: key);

  @override
  _MatchUserCardUnifiedState createState() => _MatchUserCardUnifiedState();
}

class _MatchUserCardUnifiedState extends State<MatchUserCardUnified> {
  Map<String, dynamic>? companyData;
  bool isLoading = true;
  String corpImage1 = "";
  String corpImage2 = "";
  String corpImage3 = "";
  String summaryText = "AI 요약 로딩 중...";
  bool isApplied = false;

  // careerNoPref 값을 신입/경력/상관없음으로 변환하는 함수 추가
  String getCareerLabel(dynamic careerNoPref) {
    switch (careerNoPref) {
      case 0:
        return "신입";
      case 1:
        return "경력";
      case 2:
        return "상관없음";
      default:
        return "-";
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchCompanyDetail();
    checkIfApplied();
  }

  Future<void> _fetchCompanyDetail() async {
    final userId = widget.userId;
    final corpId = widget.item['corpId'].toString();
    final url = Uri.parse(
        "http://43.203.226.194:3000/matching_user_corp?userId=$userId");

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final dataList = jsonDecode(response.body) as List<dynamic>;
        final foundItem = dataList.firstWhere(
          (e) => e['corpId'].toString() == corpId,
          orElse: () => null,
        );

        if (foundItem != null) {
          setState(() {
            // (1) 서버에서 내려준 필드 통째로 할당
            companyData = foundItem;

            // (2) 3개의 이미지 필드가 있다면 다음과 같이
            corpImage1 = foundItem['corpImage1'] ?? "";
            corpImage2 = foundItem['corpImage2'] ?? "";
            corpImage3 = foundItem['corpImage3'] ?? "";

            // 만약 서버에서 하나만 내려준다거나, 이름이 corpImage라면?
            // corpImage1 = foundItem['corpImage'];
            // corpImage2 = "";
            // corpImage3 = "";
          });
          await _fetchSummaryText();
        }
      }
    } catch (e) {
      print("_fetchCompanyDetail 오류: $e");
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _fetchSummaryText() async {
    final corpIntro = companyData?['corpIntro'] ?? "소개 정보 없음";
    final corpDifferent = companyData?['corpDifferent'] ?? "차별점 정보 없음";
    final userIntro = companyData?['userIntro'] ?? "자기소개 정보 없음";

    final userPrompt = """
이 회사에 대한 정보:
기업 소개: $corpIntro
기업 차별점: $corpDifferent
사용자 자기소개: $userIntro

이 내용을 기반으로 기업과 사용자 매칭에 대해 100자 이내로 요약해 주세요.
""";

    try {
      final response = await http.post(
        Uri.parse("https://api.groq.com/openai/v1/chat/completions"),
        headers: {
          'Authorization':
              'Bearer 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',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          "model": "llama-3.3-70b-versatile",
          "messages": [
            {
              "role": "system",
              "content": "You are an AI assistant that summarizes job matches."
            },
            {"role": "user", "content": userPrompt},
          ],
          "max_tokens": 300,
        }),
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(utf8.decode(response.bodyBytes));
        final summary = result['choices'][0]['message']['content'];
        setState(() => summaryText = summary);
      } else {
        setState(() => summaryText = "AI 요약 실패: ${response.statusCode}");
      }
    } catch (e) {
      setState(() => summaryText = "AI 요약 에러: $e");
    }
  }

  Future<void> checkIfApplied() async {
    final userId = widget.userId;
    final corpId = widget.item['corpId'].toString();
    final url = Uri.parse(
        "http://43.203.226.194:3000/user_apply/check?user_id=$userId&corp_id=$corpId");
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          isApplied = data['applied'] ?? false;
        });
      }
    } catch (e) {
      print("지원 여부 확인 에러: $e");
    }
  }

  Future<void> applyToFavorite() async {
    final url = Uri.parse("http://43.203.226.194:3000/user_apply/apply");
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': widget.userId,
        'corp_id': widget.item['corpId'].toString(),
      }),
    );
    if (response.statusCode == 200 || response.statusCode == 409) {
      setState(() => isApplied = true);
    }
  }

  Widget _buildImageSection(String url) => Container(
        height: 200,
        width: double.infinity,
        color: Colors.grey[300],
        child: url.isNotEmpty
            ? Image.network(url, fit: BoxFit.cover)
            : Icon(Icons.image, size: 80, color: Colors.grey),
      );

  Widget _buildTextItem(String label, String? value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("$label: ",
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.black)),
            Expanded(
                child:
                    Text(value ?? "-", style: TextStyle(color: Colors.black))),
          ],
        ),
      );

  Widget _buildRadarChart(Map<String, dynamic> scores) {
    final keys = scores.keys.toList();
    final values = scores.values.map((v) => (v as num).toDouble()).toList();
    return CustomPaint(
      size: Size(300, 300),
      painter: _RadarPainter(keys, values),
    );
  }

  void _goToNext() {
    final nextIndex = widget.currentIndex + 1;
    if (nextIndex < widget.allCorps.length) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MatchUserCardUnified(
            item: widget.allCorps[nextIndex],
            userId: widget.userId,
            allCorps: widget.allCorps,
            currentIndex: nextIndex,
          ),
        ),
      );
    }
  }

  void _goToPrevious() {
    final prevIndex = widget.currentIndex - 1;
    if (prevIndex >= 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MatchUserCardUnified(
            item: widget.allCorps[prevIndex],
            userId: widget.userId,
            allCorps: widget.allCorps,
            currentIndex: prevIndex,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final detailScores = companyData?['matchScore']?['detail'] ?? {};
    final totalScore = companyData?['matchScore']?['total'] ?? 0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: GestureDetector(
        onHorizontalDragEnd: (details) {
          // 좌우 스와이프 이동
        },
        child: Column(
          children: [
            // (1) 최상단 고정 영역
            const FixedBar(),
            // (2) 상단 네비게이션 바
            TopNavigationBarNomalForm(title: "상세보기"),

            // (3) 스크롤 가능한 내용
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildImageSection(corpImage1),
                    const SizedBox(height: 10),
                    Text(
                      "기업 기본 정보",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    _buildTextItem("기업명", companyData?['corpName']),
                    _buildTextItem("직종", companyData?['category']),
                    _buildTextItem("대표 이름", companyData?['representativeName']),
                    _buildTextItem("대표 번호", companyData?['companyPhonenumber']),
                    _buildTextItem("주소", companyData?['corpAdrees']),
                    _buildImageSection(corpImage2),
                    const SizedBox(height: 10),
                    Text(
                      "우리 기업에 필요한 인재!",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    _buildTextItem("희망 나이대", companyData?['workerAge']),
                    _buildTextItem(
                      "경력 무관 여부",
                      getCareerLabel(companyData?['careerNoPref']),
                    ),
                    _buildTextItem(
                      "근무 형태",
                      (companyData?['corpWorkTypes'] as List?)?.join(', '),
                    ),
                    _buildTextItem(
                      "근무 지역",
                      (companyData?['corpLocations'] as List?)?.join(', '),
                    ),
                    _buildTextItem(
                      "모집 직종",
                      (companyData?['corpJobs'] as List?)?.join(', '),
                    ),
                    _buildTextItem("급여", companyData?['workPay']?.toString()),
                    _buildImageSection(corpImage3),
                    const SizedBox(height: 10),
                    Text(
                      "우리 기업은!?",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    _buildTextItem("기업 소개", companyData?['corpIntro']),
                    _buildTextItem("기업 차별점", companyData?['corpDifferent']),
                    const SizedBox(height: 20),
                    Text(
                      "매칭 점수",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    Center(
                      child: _buildRadarChart(
                        Map<String, dynamic>.from(detailScores),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      "요약 평가",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    Text(
                      summaryText,
                      style: TextStyle(fontSize: 14, color: Colors.black),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: ElevatedButton(
                        onPressed: isApplied ? null : applyToFavorite,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple,
                        ),
                        child: Text(
                          isApplied ? "지원 완료" : "지원하기",
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<String> labels;
  final List<double> values;

  _RadarPainter(this.labels, this.values);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 * 0.8;
    final angle = (2 * pi) / labels.length;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.grey;

    for (int i = 0; i < labels.length; i++) {
      final labelAngle = angle * i;
      final textX = center.dx + (radius + 16) * cos(labelAngle);
      final textY = center.dy + (radius + 16) * sin(labelAngle);

      final textPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            color: Colors.black,
            fontSize: 12,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(textX - textPainter.width / 2, textY - textPainter.height / 2),
      );
    }

    for (int level = 1; level <= 5; level++) {
      final r = radius * (level / 5);
      final path = Path();
      for (int i = 0; i < labels.length; i++) {
        final x = center.dx + r * cos(angle * i);
        final y = center.dy + r * sin(angle * i);
        if (i == 0)
          path.moveTo(x, y);
        else
          path.lineTo(x, y);
      }
      path.close();
      canvas.drawPath(path, paint..color = Colors.grey.withOpacity(0.3));
    }

    final dataPath = Path();
    for (int i = 0; i < values.length; i++) {
      final value = (values[i] / 5).clamp(0.0, 1.0);
      final x = center.dx + radius * value * cos(angle * i);
      final y = center.dy + radius * value * sin(angle * i);
      if (i == 0)
        dataPath.moveTo(x, y);
      else
        dataPath.lineTo(x, y);
    }
    dataPath.close();

    final fillPaint = Paint()
      ..color = Colors.purple.withOpacity(0.4)
      ..style = PaintingStyle.fill;
    canvas.drawPath(dataPath, fillPaint);

    final outlinePaint = Paint()
      ..color = Colors.purple
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(dataPath, outlinePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ✔ 상단 고정 바
class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
