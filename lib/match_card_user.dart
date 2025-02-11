import 'package:flutter/material.dart';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'components/status_painter.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'package:flutter/foundation.dart'; // compute 사용을 위해 필요

class MatchUserCardInfo extends StatefulWidget {
  final Map<String, dynamic> item; // { corpId, corpName, matchScore, ... }
  final String userId; // 실제 로그인된 유저 ID

  const MatchUserCardInfo({
    Key? key,
    required this.item,
    required this.userId,
  }) : super(key: key);

  @override
  _MatchUserCardInfoState createState() => _MatchUserCardInfoState();
}

class _MatchUserCardInfoState extends State<MatchUserCardInfo>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? companyData; // 서버에서 가져온 회사 상세 정보 (매칭 점수 포함)
  Map<String, dynamic>? userInfo; // 필요 시 사용자 정보도 저장

  bool isLoading = true;
  bool hasFetchedSummary = false; // 요약 API 호출 여부

  String summaryText = "AI 요약 로딩 중..."; // AI API 결과 저장
  bool isRefreshing = false; // 새로고침 애니메이션 상태
  bool isHeartSelected = false; // 초기 상태: 선택 안됨

  late AnimationController _controller; // 회전 애니메이션 컨트롤러

  @override
  void initState() {
    super.initState();

    // [추가] 페이지 진입 시 userId, corpId 출력
    print("[DEBUG] Entering MatchUserCardInfo Page");
    print("[DEBUG] userId = ${widget.userId}");
    print("[DEBUG] corpId = ${widget.item['corpId']}");

    // 2) AI 요약 최초 1회 호출
    _fetchSummaryTextOnce();
    // 3) 서버에서 회사 상세 정보(매칭 점수 포함) 가져오기
    fetchCompanyDetail();

    // 4) 애니메이션 컨트롤러 초기화
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );

    // 3초 뒤 새로고침 버튼 보이기
    Future.delayed(const Duration(seconds: 3), () {
      if (summaryText == "AI 요약 로딩 중...") {
        setState(() {
          isRefreshing = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // -----------------------------------------------------
  // 1) matching_user_corp.js 사용하여 회사 데이터 가져오기
  // -----------------------------------------------------
  Future<void> fetchCompanyDetail() async {
    // 예시: userId=1 (실제로는 로그인된 유저 ID 사용)
    final userId = 1; // <-- 아직 하드코딩 상태라면, 실제 userId로 교체 가능
    final url = Uri.parse(
        "http://43.203.226.194:3000/match_card_detail_user?userId=$userId");

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        // 서버에서 [ { corpId, corpName, corpAdrees, corpImage, matchScore }, ... ] 형태 배열
        final List<dynamic> dataList = jsonDecode(response.body);

        // 현재 페이지에서 보고자 하는 corpId
        final targetCorpId = widget.item['corpId'];

        // 해당 corpId에 맞는 기업 정보만 찾아서 저장
        final foundItem = dataList.firstWhere(
          (element) => element['corpId'] == targetCorpId,
          orElse: () => null,
        );

        if (foundItem != null) {
          setState(() {
            companyData = foundItem as Map<String, dynamic>;
            isLoading = false;
          });
        } else {
          setState(() {
            isLoading = false;
            summaryText = "회사 정보를 찾을 수 없습니다.";
          });
        }

        // 회사 정보를 가져온 뒤 AI 요약도 다시 호출(필요하다면)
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

  // ---------------------------
  // 2) AI 요약 로직
  // ---------------------------
  // (1) 한 번만 호출
  void _fetchSummaryTextOnce() {
    if (!hasFetchedSummary) {
      _fetchSummaryText();
      hasFetchedSummary = true;
    }
  }

  // (2) 요약 API 호출
  Future<void> _fetchSummaryText() async {
    setState(() {
      summaryText = "AI 요약 로딩 중...";
    });

    try {
      // matchScore 우선순위: companyData → widget.item → 0
      final matchScore =
          companyData?['matchScore'] ?? widget.item['matchScore'] ?? 0;
      final corpName = companyData?['corpName'] ?? "정보 없음";
      final corpAddr = companyData?['corpAdrees'] ?? "정보 없음";

      final corpJobs = companyData?['corpJobs'] ?? "정보 없음";
      final corpWorkTypes = companyData?['corpWorkTypes'] ?? "정보 없음";
      final workDate = companyData?['workDate'] ?? "내규";
      final workPay = companyData?['workPay'] ?? "내규";
      final workPeriod = companyData?['workPeriod'] ?? "내규";
      final corpAppeal = companyData?['corpAppeal'] ?? "없음";
      final corpExp = companyData?['corpExp'] ?? "없음";
      final corpMbti = companyData?['corpMbti'] ?? "미설정";

      String userInput = '''
회사명: $corpName
주소: $corpAddr
직무: $corpJobs
근무형태: $corpWorkTypes
근무시작일: $workDate
급여: $workPay
근무기간: $workPeriod
회사 어필 키워드: $corpAppeal
회사 요구 경력 키워드: $corpExp
회사 MBTI: $corpMbti

매칭점수: $matchScore

질문: 매칭 점수를 기반으로 유저-기업간의 매칭 적합도는 어떤가?
''';

      final result = await _fetchSummaryInBackground(
        "https://api.groq.com/openai/v1/chat/completions",
        userInput,
      );

      if (result.containsKey("choices") && result["choices"].isNotEmpty) {
        final content = result["choices"][0]["message"]["content"] ?? "데이터 없음";
        setState(() {
          summaryText = (content.length > 100)
              ? content.substring(0, 100) + "..."
              : content;
        });
      } else {
        setState(() {
          summaryText = "API 응답 오류 발생";
        });
      }
    } catch (e) {
      setState(() {
        summaryText = "요약 데이터를 불러오지 못했습니다. error: $e";
      });
    }
  }

  // (3) 실제 GroqCloud API 호출 함수
  Future<Map<String, dynamic>> _fetchSummaryInBackground(
      String url, String userInput) async {
    const String apiKey =
        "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";

    final response = await http.post(
      Uri.parse(url),
      headers: {
        "Authorization": "Bearer $apiKey",
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "model": "llama-3.3-70b-versatile",
        "messages": [
          {
            "role": "system",
            "content": "사용자가 제공한 기업 정보를 아래 양식에 따라 요약하세요:\n"
                "회사명:\n"
                "주소:\n"
                "직무:\n"
                "근무형태:\n"
                "근무시작일:\n"
                "급여:\n"
                "근무기간:\n"
                "회사 어필 키워드:\n"
                "회사 요구 경력 키워드:\n"
                "회사 MBTI:\n"
                "매칭점수:\n"
                "\n"
                "위 정보를 바탕으로 사용자의 질문에 답변해 주세요."
          },
          {
            "role": "user",
            "content": userInput,
          },
        ],
        "temperature": 1,
        "max_tokens": 512,
        "top_p": 1,
        "stream": false,
        "stop": null,
      }),
    );

    if (response.statusCode == 200) {
      final utf8DecodedBody = utf8.decode(response.bodyBytes);
      print("✅ API 응답 원본: $utf8DecodedBody");
      return jsonDecode(utf8DecodedBody);
    } else {
      print("❌ API 요청 실패: ${response.statusCode}, 응답: ${response.body}");
      throw Exception(
          "GroqCloud AI 요청 실패: ${response.statusCode}, ${response.body}");
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  const FixedBar(),
                  const TopNavigationBarNomalForm(title: "매칭 회사 카드"),
                  _buildUserImage(screenWidth, screenHeight),
                  SizedBox(height: 20),
                  _buildSummaryText(screenWidth), // AI 요약
                  SizedBox(height: screenHeight * 0.02),
                  _buildStatusBar(screenWidth, screenHeight),
                  _buildBottomButtons(screenWidth),
                  SizedBox(height: 30),
                ],
              ),
            ),
    );
  }

  /// --------------------- UI 부분 ---------------------
  Widget _buildUserImage(double screenWidth, double screenHeight) {
    final corpName = companyData?['corpName'] ?? "이름 없음";
    final corpImage = companyData?['corpImage'];

    return Stack(
      children: [
        Container(
          width: screenWidth,
          height: screenHeight * 0.4,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
          ),
          child: (corpImage != null)
              ? Image.network(corpImage, fit: BoxFit.cover)
              : Icon(
                  Icons.person,
                  size: screenWidth * 0.4,
                  color: Colors.grey[700],
                ),
        ),
        Positioned(
          top: 12,
          left: 10,
          child: Text(
            corpName,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        // ... (하트, 메시지 아이콘 등)
        // 아래쪽: 매칭점수 영역
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _buildUserScores(screenWidth),
        ),
      ],
    );
  }

  Widget _buildUserScores(double screenWidth) {
    final serverMatchScore = widget.item['matchScore'];
    int matchScoreInt = 0;

    if (serverMatchScore is Map<String, dynamic>) {
      // 매칭 점수가 객체( { total, detail } ) 형태라면
      matchScoreInt = serverMatchScore['total'] ?? 0;
    } else if (serverMatchScore is int) {
      // 매칭 점수가 바로 정수
      matchScoreInt = serverMatchScore;
    } else {
      // 그 외: companyData에 없으면 widget.item에서 가져옴
      final itemScore = widget.item['matchScore'];
      if (itemScore is int) {
        matchScoreInt = itemScore;
      } else {
        matchScoreInt = 0; // 기본값
      }
    }

    return Container(
      height: 100,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple.withOpacity(0.6), Colors.transparent],
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildScoreColumn("매칭점수", "$matchScoreInt점"),
          _buildScoreColumn("적합률", "50% 이하"),
          _buildScoreColumn("최종멘트", "최고의 회사!"),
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

  Widget _buildSummaryText(double screenWidth) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: screenWidth * 0.8,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.purple.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            summaryText,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ),
        GestureDetector(
          onTap: () {
            setState(() {
              summaryText = "AI 요약 로딩 중...";
              _controller.reset();
              _controller.forward();
            });
            _fetchSummaryText();
            _fetchSummaryTextOnce();
          },
          child: RotationTransition(
            turns: _controller,
            child: const Icon(Icons.refresh, color: Colors.purple),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBar(double screenWidth, double screenHeight) {
    // companyData['matchScore'] = { total: number, detail: {...} }
    final matchScoreObj = companyData?['matchScore'];
    if (matchScoreObj == null || matchScoreObj is! Map<String, dynamic>) {
      // matchScoreObj가 없거나 Map이 아니면, 기본값
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 20),
        width: screenWidth * 0.9,
        height: screenHeight * 0.4,
        child: const Center(child: Text("상세 점수 없음")),
      );
    }

    // detailScores = matchScoreObj['detail']
    final detailScores = matchScoreObj['detail'] as Map<String, dynamic>?;

    if (detailScores == null) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 20),
        width: screenWidth * 0.9,
        height: screenHeight * 0.4,
        child: const Center(child: Text("상세 점수 없음")),
      );
    }

    // 실제 점수들 (예: 최대 10점이면 0~10 사이)
    final loc = detailScores['location'] ?? 0;
    final job = detailScores['job'] ?? 0;
    final startDate = detailScores['startDate'] ?? 0;
    final career = detailScores['career'] ?? 0;
    final workType = detailScores['workType'] ?? 0;

    // ① 로그로 각 항목별 점수 확인
    print(
        "[DEBUG] detailScores - location: $loc, job: $job, startDate: $startDate, career: $career, workType: $workType");

    // 레이더 차트가 0.0~2.0 범위를 사용한다면, 0~10 점수를 0~2로 스케일링
    final locNormalized = (loc as int) / 5.0;
    final careerNormalized = (career as int) / 5.0;
    final workTypeNormalized = (workType as int) / 5.0;
    final jobNormalized = (job as int) / 5.0;
    final startDateNormalized = (startDate as int) / 5.0;

    print(
        "[DEBUG] normalized - location: $locNormalized, job: $jobNormalized, startDate: $startDateNormalized, career: $careerNormalized, workType: $workTypeNormalized");

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      width: screenWidth * 0.9,
      height: screenHeight * 0.4,
      child: CustomPaint(
        painter: StatusPainter({
          '위치': locNormalized,
          '경력': careerNormalized,
          '근무형태': workTypeNormalized,
          '직무': jobNormalized,
          '근무 시작': startDateNormalized,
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
          _buildButton("이전", Colors.purple.shade300),
          _buildButton("다음", Colors.purple.shade600),
        ],
      ),
    );
  }

  Widget _buildButton(String text, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10),
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(
          text,
          style: const TextStyle(
              fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 상단 여백용 (status bar)
    return Container(height: 30, color: Colors.white);
  }
}
