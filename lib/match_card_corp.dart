import 'package:flutter/material.dart';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'components/status_painter.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'package:flutter/foundation.dart'; // compute 사용을 위해 필요

class MatchCorpCardInfo extends StatefulWidget {
  @override
  _MatchCorpCardInfoState createState() => _MatchCorpCardInfoState();
}

class _MatchCorpCardInfoState extends State<MatchCorpCardInfo>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? userInfo;
  bool isLoading = true;
  String summaryText = "AI 요약 로딩 중..."; // AI API 결과 저장
  bool hasFetchedSummary = false; // API 호출 상태 확인
  late AnimationController _controller; // 애니메이션 컨트롤러
  bool isRefreshing = false; // 새로고침 애니메이션 상태
  bool isHeartSelected = false; // 초기 상태: 선택 안됨

  @override
  void initState() {
    super.initState();
    _initializeDummyData();
    _fetchSummaryTextOnce();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    ); // 애니메이션 초기화

    // ✅ "AI 요약 중..." 상태가 3초 이상 지속되면 새로고침 버튼 표시
    Future.delayed(Duration(seconds: 3), () {
      if (summaryText == "AI 요약 로딩 중...") {
        setState(() {
          isRefreshing = true; // 3초 후 새로고침 버튼 표시
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // 요약 API를 한 번만 호출
  void _fetchSummaryTextOnce() {
    if (!hasFetchedSummary) {
      _fetchSummaryText();
      hasFetchedSummary = true;
    }
  }

  // 백그라운드에서 실행할 함수
  Future<Map<String, dynamic>> _fetchSummaryInBackground(
      String url, String userInput) async {
    const String apiKey =
        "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"; // GroqCloud API 키

    final response = await http.post(
      Uri.parse(url),
      headers: {
        "Authorization": "Bearer $apiKey", // API 인증
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "model": "llama-3.3-70b-versatile",
        "messages": [
          {
            "role": "system",
            "content":
                "각 정보들을 받았을때 우리회사와 가장 어울리는 지원자가 누군지 골라주고, mbti, 거주지, 경력을 자유롭게 이어서 추천하는 이유를 30자~50자 이내로 설명해줘\n\n우리 업소는 식당이고, 아무나 공고 중이야. "
          },
          {"role": "user", "content": userInput}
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
      print("✅ API 응답 원본: $utf8DecodedBody");
      return jsonDecode(utf8DecodedBody);
    } else {
      print("❌ API 요청 실패: ${response.statusCode}, 응답: ${response.body}");
      throw Exception("GroqCloud AI 요청 실패: ${response.statusCode}");
    }
  }

// 기존 함수 수정
  Future<void> _fetchSummaryText() async {
    setState(() {
      summaryText = "AI 요약 로딩 중...";
    });

    try {
      String userInput = '''
    1. 김도윤 (카페 바리스타, ENFP, 서울 마포구 거주)
    안녕하세요! 커피를 사랑하는 바리스타 김도윤입니다.
    현재 서울 마포구에서 거주하며, 바리스타로 3년째 일하고 있습니다.

    원래 커피를 마시는 것을 좋아하다가, 우연히 아르바이트로 시작한 카페 일이 저의 천직이 되었습니다. 이후 전문적으로 배워보고 싶어 바리스타 자격증을 취득했고, 현재는 마포구의 한 감성 카페에서 바리스타로 근무하고 있습니다.

    제 MBTI는 ENFP로, 사람들과 대화하는 것을 좋아하고 새로운 메뉴를 개발하는 데 관심이 많습니다. 특히, 고객들에게 맞춤형 커피를 추천해 줄 때 가장 큰 보람을 느낍니다. 최근에는 핸드드립 커피와 라떼 아트에도 도전하며 실력을 쌓아가고 있습니다.

    일 외적으로는 로스팅을 배우고 싶어 관련 공부를 하고 있으며, 언젠가는 저만의 개성이 담긴 카페를 운영하는 것이 꿈입니다.
    커피 한 잔이 사람들에게 따뜻한 위로가 될 수 있도록, 늘 최선을 다하는 바리스타가 되겠습니다!

    2. 이서현 (패밀리 레스토랑 서버, ISTJ, 부산 해운대구 거주)
    안녕하세요! 서비스 정신을 갖춘 레스토랑 서버 이서현입니다.
    현재 부산 해운대구에 거주하며, 패밀리 레스토랑에서 2년째 근무 중입니다.

    저는 MBTI가 ISTJ로, 체계적인 업무 처리와 꼼꼼한 서비스 제공을 중요하게 생각하는 타입입니다. 대학 졸업 후 외식업에 관심이 생겨 패밀리 레스토랑에서 아르바이트를 시작했고, 고객 서비스의 매력에 빠져 지금까지 이 일을 해오고 있습니다.

    현재는 서빙뿐만 아니라, 신입 교육과 고객 응대 매뉴얼을 담당하며 보다 나은 서비스 환경을 만드는 데 기여하고 있습니다. 특히, 고객의 작은 요청에도 세심하게 대응하려 노력하며, 항상 최상의 서비스를 제공하는 것이 목표입니다.

    평소에는 맛집 탐방과 요리하는 것을 좋아하며, 새로운 메뉴 개발에도 관심이 많습니다. 앞으로는 매장 관리 및 운영까지 경험을 쌓아 레스토랑 매니저로 성장하는 것이 저의 목표입니다!

    3. 박지후 (베이커리 점원, INFP, 제주 서귀포시 거주)
    안녕하세요! 따뜻한 빵 냄새 속에서 행복을 찾는 베이커리 점원 박지후입니다.
    현재 제주 서귀포시에서 거주하며, 로컬 베이커리에서 1년째 근무하고 있습니다.

    어릴 때부터 빵을 좋아했고, 특히 따뜻한 공간에서 사람들에게 맛있는 빵을 추천해 주는 일이 너무 좋아 베이커리에서 일하기 시작했습니다. 지금은 카운터 업무와 음료 제조를 담당하면서, 제빵 보조까지 배우고 있습니다.

    제 MBTI는 INFP로, 감성적이고 따뜻한 분위기를 좋아하는 편입니다. 손님들과 소소한 이야기를 나누는 것이 즐겁고, 단골 손님들이 다시 찾아와 주실 때 가장 큰 보람을 느낍니다. 요즘은 빵의 재료와 레시피에 대해 공부하며, 언젠가는 직접 만든 빵을 손님들에게 선보이는 것이 꿈입니다.

    업무 외 시간에는 베이킹을 배우고 있으며, 제주 곳곳의 작은 카페들을 찾아다니는 것이 취미입니다.
    언젠가는 저만의 작은 베이커리를 운영하며, 제주에서 편안한 공간을 만들어가는 것이 목표입니다.
    ''';

      final result = await _fetchSummaryInBackground(
          "https://api.groq.com/openai/v1/chat/completions", userInput);

      if (result.containsKey("choices") && result["choices"].isNotEmpty) {
        print("✅ API 응답 성공: ${result["choices"][0]}");

        setState(() {
          summaryText = result["choices"][0]["message"]["content"] ?? "데이터 없음";
        });
      } else {
        print("❌ API 응답 데이터가 예상과 다릅니다: $result");
        setState(() {
          summaryText = "API 응답 오류 발생";
        });
      }
    } catch (e) {
      print("❌ API 호출 실패: $e"); // 오류 로그 출력
      setState(() {
        summaryText = "요약 데이터를 불러오지 못했습니다.";
      });
    }
  }

  // 더미 데이터 초기화
  void _initializeDummyData() {
    setState(() {
      isLoading = false;
      userInfo = {
        'address': 4,
        'age': 3,
        'career': 5,
        'salary': 2,
        'gender': 1,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  const FixedBar(),
                  const TopNavigationBarNomalForm(title: "지원자 카드"),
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
          child: Icon(Icons.person,
              size: screenWidth * 0.4, color: Colors.grey[700]),
        ),
        // 하트 아이콘 (클릭 시 색상 변경)
        Positioned(
          top: 12,
          left: 10,
          child: Text(
            "홍길동",
            style: TextStyle(
                fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
        Positioned(
          top: screenHeight * 0.02,
          right: screenWidth * 0.15,
          child: GestureDetector(
            onTap: () {
              setState(() {
                isHeartSelected = !isHeartSelected; // 하트 상태 토글
              });
            },
            child: CircleAvatar(
              radius: screenWidth * 0.04,
              backgroundColor: Colors.purple,
              child: Icon(
                Icons.favorite,
                size: screenWidth * 0.05,
                color: isHeartSelected ? Colors.red : Colors.white, // 색상 변경
              ),
            ),
          ),
        ),
        // 메시지 아이콘
        Positioned(
          top: screenHeight * 0.02,
          right: screenWidth * 0.04,
          child: CircleAvatar(
            radius: screenWidth * 0.04,
            backgroundColor: Colors.purple,
            child: Icon(Icons.message,
                size: screenWidth * 0.05, color: Colors.white),
          ),
        ),
        // 사용자 점수 표시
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
          _buildScoreColumn("매칭점수", "3점"),
          _buildScoreColumn("적합률", "50% 이하"),
          _buildScoreColumn("최종멘트", "필요한 인재!"),
        ],
      ),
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
                color: Colors.black87),
          ),
        ),
        GestureDetector(
          onTap: () {
            setState(() {
              summaryText = "AI 요약 로딩 중...";
              _controller.reset();
              _controller.forward();
              _fetchSummaryText(); // API 재호출출
            });
            _fetchSummaryTextOnce();
          },
          child: RotationTransition(
            turns: _controller,
            child: Icon(Icons.refresh, color: Colors.purple),
          ),
        ),
      ],
    );
  }

  Widget _buildScoreColumn(String label, String value) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(value,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white)),
        const SizedBox(height: 5),
        Text(label,
            style: const TextStyle(fontSize: 14, color: Colors.white70)),
      ],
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
          '주소': 1.0,
          '업직종': 1.8,
          '최소 근무': 0.8,
          '근무조건': 1.2,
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
        decoration:
            BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
        child: Text(text,
            style: const TextStyle(
                fontSize: 16,
                color: Colors.white,
                fontWeight: FontWeight.bold)),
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
