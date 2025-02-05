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
  Future<Map<String, dynamic>> _fetchSummaryInBackground(String url, String userInput) async {
    const String apiKey = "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";  // GroqCloud API 키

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
          "content": "사용자가 제공한 정보를 아래 양식에 따라 요약하세요:\n"
                     "나이: \n성별: \nMBTI: \n자기소개(10글자): "
        },
        {
          "role": "user",
          "content": userInput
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
    저는 김덕수입니다. 나이는 32세이며 바리스타 경력이 6년 정도 있습니다. 
    최고의 커피 경험을 제공하기 위해 항상 새로운 원두를 연구하고, 다양한 추출 방법을 익히며 고객과의 소통을 중요하게 생각합니다. 
    특히 핸드드립과 라떼 아트에 강점이 있으며, 전국 바리스타 대회에서 3위에 입상한 경험이 있습니다. 
    저는 세심하고 창의적인 성향을 가진 ISFP 유형이며, 커피 한 잔을 통해 사람들에게 따뜻한 순간을 선물하는 것을 좋아합니다.
    ''';

    final result = await _fetchSummaryInBackground(
      "https://api.groq.com/openai/v1/chat/completions", userInput
    );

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
          child: Icon(Icons.person, size: screenWidth * 0.4, color: Colors.grey[700]),
        ),
        // 하트 아이콘 (클릭 시 색상 변경)
        Positioned(
          top: 12,
          left: 10,
          child: Text(
            "홍길동",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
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
            child: Icon(Icons.message, size: screenWidth * 0.05, color: Colors.white),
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
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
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
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 5),
        Text(label, style: const TextStyle(fontSize: 14, color: Colors.white70)),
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
