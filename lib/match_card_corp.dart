import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:convert';
import 'package:http/http.dart' as http;

class MatchUserCardFromCorp extends StatefulWidget {
  final Map<String, dynamic> userData;
  final Map<String, dynamic> matchScore;
  final String corpId;
  final VoidCallback onLike;
  final bool isLiked;
  final String summaryText;
  final Map<String, dynamic> item;

  const MatchUserCardFromCorp({
    Key? key,
    required this.userData,
    required this.matchScore,
    required this.corpId,
    required this.onLike,
    this.isLiked = false,
    required this.summaryText,
    required this.item,
  }) : super(key: key);

  @override
  State<MatchUserCardFromCorp> createState() => _MatchUserCardFromCorpState();
}

class _MatchUserCardFromCorpState extends State<MatchUserCardFromCorp> {
  String summaryText = "AI 요약 로딩 중...";
  bool isLiked = false;

  @override
  void initState() {
    super.initState();
    summaryText = widget.summaryText;
    isLiked = widget.isLiked;
    _fetchSummaryText();
  }

  Future<void> _fetchSummaryText() async {
    final userIntro = widget.userData['userIntro'] ?? "";
    final userExp = (widget.userData['userExp'] is List)
        ? (widget.userData['userExp'] as List).join(', ')
        : widget.userData['userExp']?.toString() ?? "";
    final userMbti = widget.userData['mbti'] ?? "";
    final userAppeal = (widget.userData['userAppeal'] is List)
        ? (widget.userData['userAppeal'] as List).join(', ')
        : widget.userData['userAppeal']?.toString() ?? "";

    final userPrompt = """
유저 정보:
- 직무 경험: $userExp
- MBTI: $userMbti
- 어필: $userAppeal
- 자기소개: $userIntro

이 유저에 대해 기업 입장에서 요약 평가해 주세요 (200자 이내)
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
              "content": "You are an HR expert summarizing applicants."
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

  Future<void> _toggleLike() async {
    final userId = widget.userData['userId']?.toString();
    final corpId = widget.corpId;
    if (userId == null || userId.isEmpty) return;

    final url = Uri.parse("http://43.203.226.194:3000/favorites_corp");

    try {
      final response = await (isLiked
          ? http.delete(url,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'user_id': userId, 'corp_id': corpId}))
          : http.post(url,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'user_id': userId, 'corp_id': corpId})));

      if (response.statusCode == 200) {
        setState(() => isLiked = !isLiked);
      } else {
        print('찜 ${isLiked ? '취소' : '등록'} 실패: ${response.body}');
      }
    } catch (e) {
      print('찜 요청 에러: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailScores = widget.matchScore['detail'] ?? {};
    final totalScore = widget.matchScore['total'] ?? 0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImage(widget.userData['userImage1']),
            const SizedBox(height: 10),
            Text("유저 기본 정보",
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black)),
            _buildTextItem("이름", widget.userData['userName']),
            _buildTextItem("성별", widget.userData['gender']),
            _buildTextItem("나이", widget.userData['age']?.toString()),
            _buildTextItem("거주지", widget.userData['address']),
            const SizedBox(height: 10),
            _buildImage(widget.userData['userImage2']),
            const SizedBox(height: 10),
            Text("유저 성향",
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black)),
            _buildTextItem(
                "직무경험",
                (widget.userData['userExp'] is List)
                    ? (widget.userData['userExp'] as List).join(', ')
                    : widget.userData['userExp']),
            _buildTextItem(
              "MBTI",
              (widget.userData['userMbti'] is List)
                  ? (widget.userData['userMbti'] as List).join(', ')
                  : widget.userData['userMbti']?.toString(),
            ),
            _buildTextItem(
              "어필",
              (widget.userData['userAppeal'] is List)
                  ? (widget.userData['userAppeal'] as List).join(', ')
                  : widget.userData['userAppeal']?.toString(),
            ),
            const SizedBox(height: 10),
            _buildImage(widget.userData['userImage3']),
            const SizedBox(height: 10),
            if (widget.userData['userIntro'] != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("자기소개",
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black)),
                  _buildTextItem("", widget.userData['userIntro']),
                  const SizedBox(height: 10),
                ],
              ),
            Text("매칭 점수",
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black)),
            Center(
              child: SizedBox(
                width: 300,
                height: 300,
                child: CustomPaint(
                  painter: _RadarPainter(
                    detailScores.keys.toList(),
                    detailScores.values.map<double>((v) {
                      if (v is num) return v.toDouble();
                      return 0.0;
                    }).toList(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text("AI 요약",
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black)),
            Text(summaryText,
                style: const TextStyle(fontSize: 14, color: Colors.black)),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton(
                onPressed: _toggleLike,
                style: ElevatedButton.styleFrom(
                    backgroundColor: isLiked ? Colors.grey : Colors.purple),
                child: Text(isLiked ? "찜 취소" : "찜하기",
                    style: const TextStyle(color: Colors.white)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildImage(String? imageUrl) => Container(
        width: double.infinity,
        height: 200,
        margin: const EdgeInsets.only(bottom: 10),
        color: Colors.grey[300],
        child: imageUrl != null && imageUrl.isNotEmpty
            ? Image.network(imageUrl, fit: BoxFit.cover)
            : const Icon(Icons.image, size: 80, color: Colors.grey),
      );

  Widget _buildTextItem(String label, String? value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label.isNotEmpty)
              Text("$label: ",
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.black)),
            Expanded(
                child: Text(value ?? "-",
                    style: const TextStyle(color: Colors.black))),
          ],
        ),
      );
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
      final x = center.dx + radius * cos(angle * i);
      final y = center.dy + radius * sin(angle * i);
      canvas.drawLine(center, Offset(x, y), paint);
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

    for (int i = 0; i < labels.length; i++) {
      final labelAngle = angle * i;
      final textX = center.dx + (radius + 16) * cos(labelAngle);
      final textY = center.dy + (radius + 16) * sin(labelAngle);

      final textPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(color: Colors.black, fontSize: 12),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(textX - textPainter.width / 2, textY - textPainter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
