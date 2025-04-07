import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:convert';
import 'package:http/http.dart' as http;
// ignore: unused_import
import 'components/top_navigation_bar_nomal_form.dart';
import './profile_corp.dart';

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

/// (1) 레이더 차트 Painter - “0~5점” 범위를 중심(0)~최외곽(5)으로 표시
class StatusPainter extends CustomPainter {
  final Map<String, double> data;
  // 예: { "location": 3.0, "mbti": 5.0, "career": 2.0, ... } (0~5 범위)

  StatusPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height / 2);
    // 레이더 차트의 최대 반경
    final radius = min(size.width, size.height) * 0.3;

    final int itemCount = data.length;
    if (itemCount == 0) return; // 데이터 없으면 그리지 않음

    final labels = data.keys.toList(); // ["location","mbti","career",...]
    final values = data.values.toList(); // 예: [3.0,5.0,2.0,...]

    // (A) 각 항목별 방사선 (중심→바깥)
    for (int i = 0; i < itemCount; i++) {
      final angle = (2 * pi * i) / itemCount;
      final xMax = center.dx + radius * cos(angle);
      final yMax = center.dy + radius * sin(angle);
      canvas.drawLine(
        center,
        Offset(xMax, yMax),
        paint..color = Colors.grey,
      );
    }

    // (B) 그리드(0~5단계): level=0 → 중심, level=5 → 바깥
    const int maxScore = 5;
    for (int level = 0; level <= maxScore; level++) {
      final double ratio = level / maxScore; // 0..1
      final currentR = ratio * radius;

      final path = Path();
      for (int i = 0; i < itemCount; i++) {
        final angle = (2 * pi * i) / itemCount;
        final x = center.dx + currentR * cos(angle);
        final y = center.dy + currentR * sin(angle);

        if (i == 0)
          path.moveTo(x, y);
        else
          path.lineTo(x, y);
      }
      path.close();
      // 반투명 폴리곤
      canvas.drawPath(path, paint..color = Colors.grey.withOpacity(0.3));
    }

    // (C) 레이더 영역(실제 데이터): 0→0%, 5→100%
    final dataPath = Path();
    for (int i = 0; i < itemCount; i++) {
      final angle = (2 * pi * i) / itemCount;
      final rawValue = values[i]; // 0~5
      // 0-> ratio=0, 5-> ratio=1
      final ratio = (rawValue / 5.0).clamp(0.0, 1.0);
      final scaledR = ratio * radius;

      final x = center.dx + scaledR * cos(angle);
      final y = center.dy + scaledR * sin(angle);
      if (i == 0)
        dataPath.moveTo(x, y);
      else
        dataPath.lineTo(x, y);
    }
    dataPath.close();

    // 내부 채우기 (보라색)
    final fillPaint = Paint()
      ..color = Colors.purple.withOpacity(0.4)
      ..style = PaintingStyle.fill;
    canvas.drawPath(dataPath, fillPaint);

    // 외곽선(보라색)
    final outlinePaint = Paint()
      ..color = Colors.purple
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(dataPath, outlinePaint);

    // (D) 항목 라벨을 원 밖에 표시
    for (int i = 0; i < itemCount; i++) {
      final angle = (2 * pi * i) / itemCount;
      final xLabel = center.dx + (radius + 20) * cos(angle);
      final yLabel = center.dy + (radius + 20) * sin(angle);

      final textSpan = TextSpan(
        text: labels[i],
        style: const TextStyle(color: Colors.black, fontSize: 12),
      );
      final tp = TextPainter(
        text: textSpan,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      final offset = Offset(
        xLabel - tp.width / 2,
        yLabel - tp.height / 2,
      );
      tp.paint(canvas, offset);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class MatchUserCardInfo extends StatefulWidget {
  final Map<String, dynamic> item;
  final String userId;

  final List<Map<String, dynamic>> allCorps; // 전체 유저 리스트
  final int currentIndex;

  const MatchUserCardInfo({
    Key? key,
    required this.item,
    required this.userId,
    required this.allCorps,
    required this.currentIndex,
  }) : super(key: key);

  @override
  _MatchUserCardInfoState createState() => _MatchUserCardInfoState();
}

class _MatchUserCardInfoState extends State<MatchUserCardInfo>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? companyData;
  bool isLoading = true;
  bool hasFetchedSummary = false;
  String summaryText = "AI 요약 로딩 중...";
  bool isRefreshing = false;
  // 지원 상태를 저장할 변수 (기본 false)
  bool isApplied = false;

  // 애니메이션 컨트롤러 (새로고침 아이콘)
  late AnimationController _controller;

  late int _currentIndex;
  late Map<String, dynamic> _currentItem;
  String corpImage = "";

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.currentIndex;
    _currentItem = widget.item;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    checkIfApplied(); // 서버에서 이미 지원되었는지 확인
    _checkCacheFirst();

    // 3초 뒤 새로고침 버튼 표시
    Future.delayed(const Duration(seconds: 3), () {
      if (summaryText == "AI 요약 로딩 중...") {
        setState(() {
          isRefreshing = true;
        });
      }
    });
  }

  /// (A) 캐시 조회 -> 있으면 그대로 UI 적용, 없으면 fetch+analyze 후 캐시 저장
  Future<void> _checkCacheFirst() async {
    final userId = widget.userId;
    final corpId = widget.item['corpId'].toString();

    final url = Uri.parse(
        "http://43.203.226.194:3000/match_cache_user?userId=$userId&corpId=$corpId");
    try {
      final resp = await http.get(url);
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data['found'] == true) {
          // 캐시 발견
          final content = data['content'];
          print("[_checkCacheFirst] 캐시 발견 => $content");

          setState(() {
            // 필요한 필드만 할당
            companyData = content['companyData'];
            summaryText = content['summaryText'] ?? "저장된 요약이 없습니다";
            isApplied = content['isApplied'] ?? false; // 지원 여부
            corpImage = content['corpImage'] ?? widget.item['corpImage'] ?? "";

            isLoading = false;
            hasFetchedSummary = true; // 요약 이미 있음
          });
        } else {
          // 캐시 없음 => 원래 로직 실행
          print("[_checkCacheFirst] 캐시 없음 => fetch and analyze");
          _fetchCompanyAndSummary();
        }
      } else {
        print("[_checkCacheFirst] 캐시 조회 실패 code=${resp.statusCode}");
        _fetchCompanyAndSummary();
      }
    } catch (e) {
      print("[_checkCacheFirst] 예외: $e");
      _fetchCompanyAndSummary();
    }
  }

  /// (B) 회사정보 + AI 요약
  Future<void> _fetchCompanyAndSummary() async {
    await _fetchCompanyDetail();

    // AI 요약
    if (!hasFetchedSummary) {
      await _fetchSummaryText(); // 이 함수가 return될 때는 요약 텍스트가 이미 완성
      hasFetchedSummary = true;
    }

    // 이제 최종 요약이 summaryText에 들어있는 상태
    setState(() => isLoading = false);

    // 🔹 여기서야 캐시 저장
    await _saveCacheData();
    print("[_fetchAndAnalyze] 예외: $e");
    setState(() => isLoading = false);
  }

  /// (C) 캐시 저장 -> DB에 summaryText, companyData 등 전부 보냄
  Future<void> _saveCacheData() async {
    final corpId = widget.item['corpId'].toString();
    final userId = widget.userId;

    final cacheObject = {
      "companyData": companyData ?? {},
      "summaryText": summaryText,
      "isApplied": isApplied,
      "corpImage": widget.item['corpImage'] ?? companyData?['corpImage'] ?? ""
      // 필요 시 다른 필드도
    };

    final url = Uri.parse("http://43.203.226.194:3000/match_cache_user");
    try {
      final resp = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "userId": userId,
          "corpId": corpId,
          "content": cacheObject,
        }),
      );
      if (resp.statusCode == 200) {
        print("[_saveCacheData] 캐시 저장 성공");
      } else {
        print("[_saveCacheData] 캐시 저장 실패 code=${resp.statusCode}");
      }
    } catch (e) {
      print("[_saveCacheData] 예외 발생: $e");
    }
  }

  // (D) 회사 상세 정보 (매칭 점수) 가져오기 - 예시
  Future<void> _fetchCompanyDetail() async {
    // 실제 서버 로직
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
            companyData = foundItem;
          });
        } else {
          setState(() {
            summaryText = "회사 정보 없음";
          });
        }
      } else {
        setState(() {
          summaryText = "회사 정보를 불러오지 못했습니다. code=${response.statusCode}";
        });
      }
    } catch (e) {
      setState(() => summaryText = "서버 오류: $e");
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// AI 요약 섹션 - "AI 요약" 제목 포함
  Widget _buildAISummarySection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "AI 요약",
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.purple),
          ),
          SizedBox(height: 5),
          Text(
            summaryText,
            style: TextStyle(fontSize: 14, color: Colors.black),
            softWrap: true,
            overflow: TextOverflow.visible,
          ),
        ],
      ),
    );
  }

  // 1) 회사 상세 정보 (matchScore 포함) 가져오기
  Future<void> fetchCompanyDetail() async {
    final userId = widget.userId;
    final url = Uri.parse(
        "http://43.203.226.194:3000/matching_user_corp?userId=$userId");
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final dataList = jsonDecode(response.body) as List<dynamic>;
        final corpId = widget.item['corpId'];
        final foundItem = dataList.firstWhere(
          (e) => e['corpId'] == corpId,
          orElse: () => null,
        );
        if (foundItem != null) {
          setState(() {
            companyData = foundItem as Map<String, dynamic>;
            isLoading = false;
          });
          // 서버에서 받아온 값들을 로그로 출력 (UI에는 표시하지 않음)
          debugPrint("[DEBUG] userIntro: ${companyData?['userIntro']}");
          debugPrint("[DEBUG] corpIntro: ${companyData?['corpIntro']}");
          debugPrint("[DEBUG] corpDifferent: ${companyData?['corpDifferent']}");
        } else {
          setState(() {
            isLoading = false;
            summaryText = "회사 정보를 찾을 수 없습니다.";
          });
        }
        // 회사 정보 받은 뒤 AI 요약도 다시 실행 가능
        _fetchSummaryTextOnce();
      } else {
        setState(() {
          isLoading = false;
          summaryText = "회사 정보를 불러오지 못했습니다. code=${response.statusCode}";
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        summaryText = "서버 오류 발생: $e";
      });
    }
  }

  // 2) AI 요약 로직
  void _fetchSummaryTextOnce() {
    if (!hasFetchedSummary) {
      _fetchSummaryText();
      hasFetchedSummary = true;
    }
  }

  Future<void> _fetchSummaryText() async {
    // GroqCloud API 키
    const String apiKey =
        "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";
    setState(() {
      summaryText = "AI 요약 로딩 중...";
    });

    try {
      // 1) 요약에 필요한 정보(예: detailScores, totalScore)를 문자열로 구성
      final matchScoreObj =
          companyData?['matchScore'] ?? widget.item['matchScore'];
      int totalScore = 0;
      Map<String, dynamic> detailScores = {};
      if (matchScoreObj is Map<String, dynamic>) {
        totalScore = matchScoreObj['total'] ?? 0;
        detailScores = (matchScoreObj['detail'] as Map?)
                ?.map((k, v) => MapEntry(k, v ?? 0)) ??
            {};
      }
      // 기업 소개 및 차별점, 사용자 자기소개 값을 각각 정의
      final corpIntro =
          companyData?['corpIntro'] ?? widget.item['corpIntro'] ?? "소개 정보 없음";
      final corpDifferent = companyData?['corpDifferent'] ??
          widget.item['corpDifferent'] ??
          "차별점 정보 없음";
      final userIntro =
          companyData?['userIntro'] ?? widget.item['userIntro'] ?? "자기소개 정보 없음";

      // 로그로 확인 (콘솔에는 표시되지만 UI에는 노출되지 않습니다)
      debugPrint(
          "========== [LOG] _fetchSummaryText()에서 corpIntro: $corpIntro");
      debugPrint(
          "========== [LOG] _fetchSummaryText()에서 corpDifferent: $corpDifferent");
      debugPrint(
          "========== [LOG] _fetchSummaryText()에서 userIntro: $userIntro");

      // AI 프롬프트 구성
      final userPrompt = """
이 회사의 세부 점수는 다음과 같습니다:
$detailScores

총점은 $totalScore 점입니다.

기업 소개: 
$corpIntro

기업 차별점:
$corpDifferent

사용자 자기소개:
$userIntro

이 정보를 바탕으로 기업과 사용자 간의 매칭 요약을 하고 기업과 유저외의 적합도를 평가하여 200~300자 이내로 작성해 주세요.
답변은 한국어로 해주세요.
""";

      // GroqCloud Chat Completion API 호출
      final url = Uri.parse("https://api.groq.com/openai/v1/chat/completions");
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          "model": "llama-3.3-70b-versatile",
          "messages": [
            {
              "role": "system",
              "content":
                  "You are an AI assistant that provides concise Korean summaries about company matching."
            },
            {
              "role": "user",
              "content": userPrompt,
            }
          ],
          "temperature": 1,
          "max_tokens": 512,
          "top_p": 1,
          "stream": false,
          "stop": null
        }),
      );

      if (response.statusCode == 200) {
        final utf8DecodedBody = utf8.decode(response.bodyBytes);
        final Map<String, dynamic> data = jsonDecode(utf8DecodedBody);
        final String text = data["choices"][0]["message"]["content"];
        setState(() {
          summaryText = text.trim();
        });
      } else {
        final utf8DecodedError = utf8.decode(response.bodyBytes);
        setState(() {
          summaryText =
              "GroqCloud API 오류: ${response.statusCode}\n${response.body}";
        });
      }
    } catch (e) {
      setState(() {
        summaryText = "GroqCloud API 호출 중 예외 발생: $e";
      });
    }
  }

  Future<bool> applyToFavorite(String userId, String corpId) async {
    final url = Uri.parse("http://43.203.226.194:3000/user_apply/apply");
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId, 'corp_id': corpId}),
      );

      if (response.statusCode == 200) {
        print("[applyToFavorite] success: ${response.body}");

        // 1) DB에 저장 성공 시 알람 전송
        await sendAlarmToCorp(userId, corpId);

        return true;
      } else if (response.statusCode == 409) {
        print("[applyToFavorite] 이미 지원된 상태");
        // 이미 지원 → 그래도 알람 보낼지 여부는 정책에 따라
        // 여기서는 안 보낸다고 가정
        return true;
      } else {
        print(
            "[applyToFavorite] Error: ${response.statusCode} / ${response.body}");
        return false;
      }
    } catch (e) {
      print("[applyToFavorite] Exception: $e");
      return false;
    }
  }

  /// 🔹 알람 전송 함수
  Future<void> sendAlarmToCorp(String userId, String corpId) async {
    final alarmUrl = Uri.parse("http://43.203.226.194:3000/alarm/notify");
    try {
      final response = await http.post(
        alarmUrl,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId, 'corp_id': corpId}),
      );
      if (response.statusCode == 200) {
        print("[sendAlarmToCorp] 알람 전송 성공: ${response.body}");
      } else {
        print("[sendAlarmToCorp] 알람 전송 실패: ${response.statusCode}");
      }
    } catch (e) {
      print("[sendAlarmToCorp] 예외 발생: $e");
    }
  }

  Future<bool> removeFavorite(String userId, String corpId) async {
    final url = Uri.parse("http://43.203.226.194:3000/user_apply/apply");
    try {
      final response = await http.delete(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId, 'corp_id': corpId}),
      );

      if (response.statusCode == 200) {
        print("[removeFavorite] success: ${response.body}");
        return true;
      } else if (response.statusCode == 404) {
        print("[removeFavorite] 이미 없는 상태");
        return true; // 이미 없으면 그냥 true
      } else {
        print(
            "[removeFavorite] Error: ${response.statusCode} / ${response.body}");
        return false;
      }
    } catch (e) {
      print("[removeFavorite] Exception: $e");
      return false;
    }
  }

  Future<void> checkIfApplied() async {
    final userId = widget.userId; // or item['userId']
    final corpId = widget.item['corpId'].toString();

    final url = Uri.parse(
        "http://43.203.226.194:3000/user_apply/check?user_id=$userId&corp_id=$corpId");
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['applied'] == true) {
          // 이미 지원됨
          setState(() {
            isApplied = true;
          });
        } else {
          // 아직 지원 안됨
          setState(() {
            isApplied = false;
          });
        }
      } else {
        print("[checkIfApplied] Error: ${response.statusCode}");
      }
    } catch (e) {
      print("[checkIfApplied] Exception: $e");
    }
  }

  // 다음 유저 확인(스와이프)
  void _openNextCorpPage() {
    final all = widget.allCorps;
    final nextIndex = _currentIndex + 1;
    if (nextIndex >= all.length) {
      print("마지막 유저입니다. 더 이상 없음");
      return;
    }

    final nextItem = all[nextIndex];

    // 새 페이지 열기 (pushReplacement or push)
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => MatchUserCardInfo(
          item: nextItem,
          userId: widget.userId,
          allCorps: all, // 전체 리스트 그대로
          currentIndex: nextIndex,
        ),
      ),
    );
  }

  // 이전 유저 확인(스와이프)
  void _goToPrevCorp() {
    final all = widget.allCorps;
    final prevIndex = _currentIndex - 1;
    if (prevIndex < 0) {
      print("첫 번째 유저 => 이전 없음");
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => MatchUserCardInfo(
          item: all[prevIndex],
          userId: widget.userId,
          allCorps: all,
          currentIndex: prevIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // 2) GestureDetector로 감싸기
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        if (details.primaryVelocity != null && details.primaryVelocity! < 0) {
          // 오른쪽 스와이프 => 다음 유저
          _openNextCorpPage();
        } else if (details.primaryVelocity != null &&
            details.primaryVelocity! > 0) {
          _goToPrevCorp();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SingleChildScrollView(
          child: Column(
            children: [
              const FixedBar(),
              const TopNavigationBarNomalForm(title: "매칭 상세정보!"),
              // 상단: 기업 이미지만
              _buildTopSection(),
              // 중간: 회사명, 항목별 점수, 토탈 점수
              _buildMiddleScores(),
              // 하단: 레이더 차트 + AI 종합 의견
              _buildRadarAndSummary(),
            ],
          ),
        ),
      ),
    );
  }

  /// 상단: 기업 이미지만 (코드 유지)
  Widget _buildTopSection() {
    final String? corpImage =
        companyData?['corpImage'] ?? widget.item['corpImage'];
    return Container(
      height: 200,
      color: Colors.grey[300],
      child: (corpImage != null)
          ? Image.network(corpImage, fit: BoxFit.cover)
          : Icon(Icons.image, size: 80, color: Colors.grey),
    );
  }

  /// 중간: 회사명 + 항목별 점수 + 토탈 점수
  Widget _buildMiddleScores() {
    final corpName =
        companyData?['corpName'] ?? widget.item['corpName'] ?? "이름 없음";
    final matchScoreObj =
        companyData?['matchScore'] ?? widget.item['matchScore'];

    int totalScore = 0;
    Map<String, dynamic> detailScores = {};

    if (matchScoreObj is Map<String, dynamic>) {
      totalScore = matchScoreObj['total'] ?? 0;
      detailScores = (matchScoreObj['detail'] as Map?)
              ?.map((k, v) => MapEntry(k, v ?? 0)) ??
          {};
    } else if (matchScoreObj is int) {
      totalScore = matchScoreObj;
    }

    final locationScore = detailScores['location'] ?? 0;
    final mbtiScore = detailScores['mbti'] ?? 0;
    final careerScore = detailScores['career'] ?? 0;
    final jobScore = detailScores['job'] ?? 0;
    final workTypeScore = detailScores['workType'] ?? 0;
    final appealScore = detailScores['appeal'] ?? 0;
    final jobExpScore = detailScores['jobExp'] ?? 0;
    final startDateScore = detailScores['startDate'] ?? 0;
    final payScore = detailScores['pay'] ?? 0;
    final periodScore = detailScores['period'] ?? 0;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("$corpName",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text("토탈 점수: $totalScore",
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.purple)),
          Divider(),
          Wrap(
            spacing: 20,
            runSpacing: 10,
            children: [
              _buildScoreItem("지역", locationScore),
              _buildScoreItem("MBTI", mbtiScore),
              _buildScoreItem("경력", careerScore),
              _buildScoreItem("직업", jobScore),
              _buildScoreItem("workType", workTypeScore),
              _buildScoreItem("appeal", appealScore),
              _buildScoreItem("jobExp", jobExpScore),
              _buildScoreItem("startDate", startDateScore),
              _buildScoreItem("pay", payScore),
              _buildScoreItem("period", periodScore),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScoreItem(String label, int score) {
    return SizedBox(
      width: 110,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[800])),
          Text("$score",
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueAccent)),
        ],
      ),
    );
  }

  /// 별점 섹션 위젯
  Widget _buildStarSection(int totalScore) {
    // 50점 만점 -> 별 5개
    // 별 하나당 10점이므로, 총점 / 10 후 0~5로 제한
    final starCount = (totalScore ~/ 10).clamp(0, 5);

    // 채워진 별이 몇 개인지에 따라 다른 문구를 표시
    String recommendation;
    if (starCount < 2) {
      recommendation = "해당 기업을 추천하지 않습니다.";
    } else if (starCount <= 3) {
      recommendation = "해당 기업에서 도전해 보세요.";
    } else {
      recommendation = "해당 기업과 너무 잘 어울립니다.";
    }

    return Column(
      children: [
        // 1) 별 위에 "AI 추천 점수" 라벨
        Text(
          "AI 추천 점수",
          style: TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold, color: Colors.purple),
        ),
        SizedBox(height: 8),

        // 2) 별 5개 표시
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (index) {
            if (index < starCount) {
              // 채워진 별
              return const Icon(Icons.star, color: Colors.yellow);
            } else {
              // 빈 별
              return const Icon(Icons.star_border, color: Colors.yellow);
            }
          }),
        ),

        SizedBox(height: 8),

        // 3) 조건부 문구
        Text(
          recommendation,
          style: TextStyle(fontSize: 14, color: Colors.black),
        ),
      ],
    );
  }

  /// 별점 표시 위젯
  Widget _buildStarRating(int totalScore) {
    // 별 한 개당 10점, 최대 5개
    final starCount = (totalScore ~/ 10).clamp(0, 5);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        if (index < starCount) {
          // 채워진 별
          return const Icon(Icons.star, color: Colors.orange);
        } else {
          // 빈 별(테두리)
          return const Icon(Icons.star_border, color: Colors.orange);
        }
      }),
    );
  }

  /// 최종 결론 섹션 - "최종 결론" 제목 포함
  Widget _buildFinalConclusion(int totalScore, String aiSummary,
      String corpIntro, String corpDifferent) {
    String finalDecision = "결과를 분석 중입니다..."; // 기본 메시지

    // AI 요약, 기업 소개, 기업 차별점에서 부정적인 표현 포함 여부 확인
    bool hasNegativeWords = aiSummary.contains("추천하지 않음") ||
        aiSummary.contains("부적합") ||
        aiSummary.contains("낮은 점수") ||
        corpIntro.contains("단점") ||
        corpDifferent.contains("부정적");

    bool hasPositiveWords = aiSummary.contains("추천") ||
        aiSummary.contains("적합") ||
        aiSummary.contains("잘 맞음") ||
        corpIntro.contains("장점") ||
        corpDifferent.contains("강점");

    // 점수 & AI 분석 기반 추천 여부 판단
    if (hasNegativeWords || totalScore < 20) {
      finalDecision = "❌ 해당 기업을 추천하지 않습니다.";
    } else if (totalScore < 40) {
      finalDecision = "⚡ 도전해 볼 만한 기업입니다.";
    } else if (hasPositiveWords) {
      finalDecision = "✅ 매우 추천하는 기업입니다.";
    } else {
      finalDecision = "🤔 추천 여부를 판단하기 어렵습니다.";
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "최종 결론",
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.purple),
          ),
          SizedBox(height: 5),
          Text(
            finalDecision,
            style: TextStyle(fontSize: 14, color: Colors.black),
            softWrap: true,
            overflow: TextOverflow.visible, // 텍스트가 넘쳐도 보이게 설정
          ),
        ],
      ),
    );
  }

  /// AI 요약 + 최종 결론 섹션 포함
  Widget _buildRadarAndSummary() {
    final matchScoreObj =
        companyData?['matchScore'] ?? widget.item['matchScore'];

    // (1) 총점/세부 점수 파싱
    Map<String, dynamic> detailScores = {};
    int totalScore = 0;
    if (matchScoreObj is Map<String, dynamic>) {
      totalScore = matchScoreObj['total'] ?? 0;
      detailScores = (matchScoreObj['detail'] as Map?)
              ?.map((k, v) => MapEntry(k, v ?? 0)) ??
          {};
    } else if (matchScoreObj is int) {
      totalScore = matchScoreObj;
    }

    // (2) 기업 소개 및 차별점 가져오기 (UI 표기 X, 최종 결론에만 반영)
    final corpIntro = companyData?['corpIntro'] ?? "소개 정보 없음";
    final corpDifferent = companyData?['corpDifferent'] ?? "차별점 정보 없음";
    final userIntro = companyData?['userIntro'] ?? "정보 없음";

    return Container(
      color: Colors.grey[100],
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // (A) 레이더 차트
          SizedBox(
            width: MediaQuery.of(context).size.width,
            height: 300,
            child: CustomPaint(
              painter: StatusPainter(
                  detailScores.map((k, v) => MapEntry(k, v.toDouble()))),
            ),
          ),
          SizedBox(height: 20),

          // (B) 별점 섹션
          _buildStarSection(totalScore),

          SizedBox(height: 20),

          // (C) AI 요약 섹션 (제목 포함)
          _buildAISummarySection(),

          SizedBox(height: 10),

          // (D) 최종 결론 섹션 (제목 포함)
          _buildFinalConclusion(
              totalScore, summaryText, corpIntro, corpDifferent),

          SizedBox(height: 10),

          // 🔹 버튼 2개를 Row로 배치
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // (1) "지원하기" 버튼
              ElevatedButton(
                onPressed: () async {
                  final userId = widget.userId;
                  final corpId = widget.item['corpId'].toString();

                  bool success = await applyToFavorite(userId, corpId);
                  if (success) {
                    setState(() {
                      isApplied = true;
                    });
                    Navigator.pop(context, true); // <-- 성공 시 true 반환
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isApplied ? Colors.red : Colors.purple,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: Text(
                  isApplied ? "지원 완료" : "지원하기",
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),

              const SizedBox(width: 10),

              // (2) "상세 보기" 버튼
              ElevatedButton(
                onPressed: () {
                  // corpId를 추출하여 문자열 변환
                  final corpIdStr = widget.item['corpId'].toString();
                  // "상세 보기" 클릭 시 profile_corp.dart 페이지로 이동
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CorpProfile(corpId: corpIdStr),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueGrey, // 버튼 색상 예시
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text(
                  "상세 보기",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
