import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:convert';
import 'components/status_painter.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'package:http/http.dart' as http;
import 'face.dart';
import 'dart:io'; // File
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart'; // ML Kit
import 'package:path_provider/path_provider.dart';
import 'profile_user.dart'; // 프로필 페이지 경로 임포트
import 'package:trustjob/match_card_corp.dart';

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

/// 이미지 다운로드 함수 (face.dart와 동일)
Future<File?> _downloadImage(String imageUrl) async {
  try {
    final response = await http.get(Uri.parse(imageUrl));
    if (response.statusCode == 200) {
      final tempDir = await getTemporaryDirectory();
      final filePath =
          "${tempDir.path}/face_temp_${DateTime.now().millisecondsSinceEpoch}.jpg";
      final file = File(filePath);
      await file.writeAsBytes(response.bodyBytes);
      return file;
    } else {
      debugPrint("[_downloadImage] 다운로드 실패: ${response.statusCode}");
    }
  } catch (e) {
    debugPrint("[_downloadImage] 예외 발생: $e");
  }
  return null;
}

class MatchUserCardCorpInfo extends StatefulWidget {
  final Map<String, dynamic> item;
  final String corpId;

  final List<Map<String, dynamic>> allUsers; // 전체 유저 리스트
  final int currentIndex;

  const MatchUserCardCorpInfo({
    Key? key,
    required this.item,
    required this.corpId,
    required this.allUsers,
    required this.currentIndex,
  }) : super(key: key);

  @override
  _MatchUserCardInfoState createState() => _MatchUserCardInfoState();
}

class _MatchUserCardInfoState extends State<MatchUserCardCorpInfo>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? companyData;
  Map<String, dynamic>? userData;
  bool isLoading = true;
  bool hasFetchedSummary = false;
  bool isLiked = false;

  String summaryText = "AI 요약 로딩 중...";
  bool isRefreshing = false;

  // 애니메이션 컨트롤러 (새로고침 아이콘)
  late AnimationController _controller;
  int? _faceScore; // 최종 관상 점수 (0~100)
  String? _faceComment; // 관상 한줄평

  late int _currentIndex;
  late Map<String, dynamic> _currentItem;

  String userImage = "";

  // ML Kit FaceDetector 생성 (face.dart와 동일)
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: true,
      enableTracking: true,
      enableLandmarks: true,
      enableContours: true,
      minFaceSize: 0.15,
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

// 수정: initState() 내에서 두 함수를 모두 호출하도록 변경
  @override
  void initState() {
    super.initState();
    _currentIndex = widget.currentIndex;
    _currentItem = widget.item;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );

    // 1) 캐시 조회 -> 없으면 기존 로직 fetch
    _checkCacheFirst();

    // 회사 및 유저 정보를 가져온 후, 얼굴 이미지 분석 호출
    Future.wait([fetchCompanyDetail(), fetchUserDetail()]).then((_) {
      _fetchSummaryTextOnce();
      checkFavoriteStatus();
    });

    Future.delayed(const Duration(seconds: 3), () {
      if (summaryText == "AI 요약 로딩 중...") {
        setState(() {
          isRefreshing = true;
        });
      }
    });
  }

  //// [1] 캐시 조회 -> 있다면 그대로 사용, 없으면 [2] _fetchAndAnalyze()
  Future<void> _checkCacheFirst() async {
    final userId = widget.item['userId'].toString();
    final corpId = widget.corpId;

    final url = Uri.parse(
        "http://43.203.226.194:3000/match_cache_corp?userId=$userId&corpId=$corpId");

    try {
      final resp = await http.get(url);
      if (resp.statusCode == 200) {
        final jsonData = jsonDecode(resp.body);
        final bool found = jsonData['found'];
        if (found == true) {
          // (1) 캐시가 있으면, DB에 저장된 내용 사용
          final content = jsonData['content'];
          print("[_checkCacheFirst] 캐시 발견 => $content");

          setState(() {
            companyData = content['companyData'];
            userData = content['userData'];
            _faceScore = content['faceScore'];
            _faceComment = content['faceComment'];
            summaryText = content['summaryText'] ?? "캐시 요약 없음";
            isLiked = content['isLiked'] ?? false;
            userImage = content['userImage'] ?? widget.item['userImage'] ?? "";
            isLoading = false;
            // 이미 요약이 있으니 다시 호출할 필요 없음
            hasFetchedSummary = true;
          });

          // 필요하다면 찜 상태 체크(API)만 따로 하고 싶으면
          // checkFavoriteStatus();
          return;
        } else {
          // (2) 캐시가 없으면 => 원래 로직 실행
          print("[_checkCacheFirst] 캐시 없음 => _fetchAndAnalyze()");
          _fetchAndAnalyze();
        }
      } else {
        print("[_checkCacheFirst] 캐시 조회 실패 code=${resp.statusCode}");
        // 에러 시에도 fallback으로 fetch
        _fetchAndAnalyze();
      }
    } catch (e) {
      print("[_checkCacheFirst] 예외 발생: $e");
      // 예외 시에도 fallback
      _fetchAndAnalyze();
    }
  }

  /// [2] 기존 로직(데이터 fetch + 관상 분석 + AI 요약) 후 캐시에 저장
  Future<void> _fetchAndAnalyze() async {
    try {
      // 2-1) 회사 정보, 유저 정보
      await Future.wait([
        fetchCompanyDetail(),
        fetchUserDetail(),
      ]);

      // 2-2) 얼굴 분석
      await _analyzeFace();

      // 2-3) AI 요약
      if (!hasFetchedSummary) {
        await _fetchSummaryText();
        hasFetchedSummary = true;
      }

      // 2-4) 찜 여부 체크
      await checkFavoriteStatus();

      // (로딩 종료)
      setState(() => isLoading = false);

      // 2-5) 캐시에 저장
      await _saveCacheData();
    } catch (e) {
      print("[_fetchAndAnalyze] 예외: $e");
      setState(() => isLoading = false);
    }
  }

  /// 캐시에 최종 데이터 저장 (AI 요약, 관상평 등 모두)
  Future<void> _saveCacheData() async {
    final userId = widget.item['userId'].toString();
    final corpId = widget.corpId;

    final cacheObject = {
      "companyData": companyData ?? {},
      "userData": userData ?? {},
      "faceScore": _faceScore,
      "faceComment": _faceComment,
      "summaryText": summaryText,
      "isLiked": isLiked,
      "userImage": widget.item['userImage'] ?? companyData?['userImage'] ?? ""
    };

    final url = Uri.parse("http://43.203.226.194:3000/match_cache_corp");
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
      print("[_saveCacheData] 캐시 저장 실패: ${resp.statusCode}, ${resp.body}");
    }
  }

  // ML Kit 얼굴 감지 함수 (face.dart와 동일)
  Future<List<Face>> _detectFacesFromFile(File file) async {
    try {
      final inputImage = InputImage.fromFile(file);
      return await _faceDetector.processImage(inputImage);
    } catch (e) {
      debugPrint("[_detectFacesFromFile] 실패: $e");
      return [];
    }
  }

  Future<void> _analyzeFace() async {
    try {
      // **추가: hasApplied 여부 체크**
      final bool hasApplied =
          companyData?['hasApplied'] ?? widget.item['hasApplied'] ?? false;

      // 만약 지원하지 않았다면, 얼굴 분석도 패스할 수 있음 (원하는 정책에 따라)
      if (!hasApplied) {
        debugPrint("[_analyzeFace] hasApplied=false → 분석 스킵");
        return;
      }

      final imageUrl = companyData?['userImage'] ?? widget.item['userImage'];
      if (imageUrl == null || imageUrl.toString().trim().isEmpty) {
        debugPrint("[_analyzeFaceMultipleTimes] 이미지가 없습니다.");
        return;
      }

      // 1) 이미지 다운로드 (1회)
      File? localFile = await _downloadImage(imageUrl);
      if (localFile == null) return;

      // 2) N회 반복
      int times = 10;
      List<int> scores = [];
      for (int i = 0; i < times; i++) {
        final faces = await _detectFacesFromFile(localFile);
        if (faces.isEmpty) {
          debugPrint("[_analyzeFaceMultipleTimes] 얼굴 인식 실패 (i=$i)");
          continue; // 다음 반복으로
        }

        final face = faces.first;
        final result = calculateFortuneScore(face); // face.dart 로직
        final int score = result['totalScore'] as int;
        scores.add(score);
      }

      if (scores.isEmpty) {
        debugPrint("[_analyzeFaceMultipleTimes] 10회 모두 인식 실패");
        return;
      }

      // 3) 평균 계산
      final sum = scores.reduce((a, b) => a + b);
      final double avg = sum / scores.length;
      final int avgScore = avg.round();

      // 4) 한줄평
      // face.dart 내 _getPersonalityMessageByTotal 함수를 이용
      final comment = getPersonalityMessageByTotal(avgScore);

      // 5) setState로 UI 반영
      setState(() {
        _faceScore = avgScore;
        _faceComment = comment;
      });
    } catch (e) {
      debugPrint("[_analyzeFaceMultipleTimes] 예외 발생: $e");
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

// 추가: 유저 정보를 가져오는 함수
  Future<void> fetchUserDetail() async {
    final userId = widget.item['userId'];
    // 실제 사용 가능한 엔드포인트로 수정하세요.
    final url = Uri.parse(
        "http://43.203.226.194:3000/matching_corp_user?userId=$userId");
    try {
      final response = await http.get(url);
      debugPrint("fetchUserDetail() - Raw response: ${response.body}");
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        debugPrint("fetchUserDetail() - Parsed userData: $data");
        setState(() {
          userData = data;
        });
      } else {
        debugPrint(
            "fetchUserDetail() - Error: status code ${response.statusCode}");
        setState(() {
          userData = {"userIntro": "개인 소개 없음", "userName": "이름 없음"};
        });
      }
    } catch (e) {
      debugPrint("fetchUserDetail() - Exception: $e");
      setState(() {
        userData = {"userIntro": "개인 소개 없음", "userName": "이름 없음"};
      });
    }
  }

  // 회사 상세 정보 가져오기 (기업→유저 매칭 API)
  Future<void> fetchCompanyDetail() async {
    final corpId = widget.corpId;
    final url = Uri.parse(
        "http://43.203.226.194:3000/matching_corp_user/company?corpId=$corpId");
    try {
      final response = await http.get(url);
      debugPrint("fetchCompanyDetail() - Raw response: ${response.body}");
      if (response.statusCode == 200) {
        final dataList = jsonDecode(response.body) as List<dynamic>;
        debugPrint("fetchCompanyDetail() - Parsed dataList: $dataList");
        final userId = widget.item['userId'];
        Map<String, dynamic>? foundItem;
        if (userId != null) {
          foundItem = dataList.firstWhere(
            (e) => e['userId'] == userId,
            orElse: () => null,
          );
        }
        if (foundItem == null && dataList.isNotEmpty) {
          foundItem = dataList[0] as Map<String, dynamic>;
        }
        if (foundItem != null) {
          setState(() {
            companyData = foundItem;
            isLoading = false;
          });
          debugPrint("fetchCompanyDetail() - companyData: $companyData");

          // ✅ 여기서 _analyzeFace() 호출
          _analyzeFace();
        } else {
          setState(() {
            isLoading = false;
            summaryText = "매칭 유저 정보를 찾을 수 없습니다.";
          });
        }
      } else {
        setState(() {
          isLoading = false;
          summaryText = "정보를 불러오지 못했습니다. code=${response.statusCode}";
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        summaryText = "서버 오류 발생: $e";
      });
      debugPrint("fetchCompanyDetail() - Exception: $e");
    }
    await _analyzeFace();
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
      // 기업 소개 및 차별점 가져오기 (UI에 표기 X)
      final corpIntro = companyData?['corpIntro'] ?? "소개 정보 없음";
      final corpDifferent = companyData?['corpDifferent'] ?? "차별점 정보 없음";
      final userIntro = companyData?['userIntro'] ?? "개인 소개 없음";
      debugPrint(
          "========== [LOG] _fetchSummaryText()에서 corpIntro: $corpIntro");
      debugPrint(
          "========== [LOG] _fetchSummaryText()에서 corpDifferent: $corpDifferent");
      debugPrint("========== [LOG] _fetchSummaryText()의 userData: $userIntro");

      // (추가) hasApplied 여부를 체크해서 '상세 정보' 버튼을 노출할지 결정
      final bool hasApplied =
          companyData?['hasApplied'] ?? widget.item['hasApplied'] ?? false;

      // 프롬프트 예시
      final userPrompt = """
이 회사의 세부 점수는 다음과 같습니다:
$detailScores

총점은 $totalScore 점입니다.

기업 소개: 
$corpIntro

기업 차별점:
$corpDifferent

유저 소개:
$userIntro

이 정보를 바탕으로 기업과 사용자 간의 매칭 요약을 하고 기업과 유저외의 적합도를 평가하여 200~300자 이내로 작성해 주세요.
답변은 한국어로 해주세요.
""";

      // 2) GroqCloud Chat Completion 엔드포인트
      final url = Uri.parse("https://api.groq.com/openai/v1/chat/completions");

      // 3) POST 요청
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

      // 4) 응답 처리
      if (response.statusCode == 200) {
        final utf8DecodedBody = utf8.decode(response.bodyBytes);

        final Map<String, dynamic> data = jsonDecode(
            utf8DecodedBody); // OpenAI 호환 구조: data["choices"][0]["message"]["content"] 에 응답이 있음
        final String text = data["choices"][0]["message"]["content"];
        setState(() {
          summaryText = text.trim();
        });

        // 5) 화면에 표시된 내용 그대로 DB에 저장
        await _saveCacheData();
      } else {
        final code = response.statusCode;
        final body = response.body;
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

  // 다음 유저 확인(스와이프)
  void _openNextUserPage() {
    final all = widget.allUsers;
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
        builder: (context) => MatchUserCardCorpInfo(
          item: nextItem,
          corpId: widget.corpId,
          allUsers: all, // 전체 리스트 그대로
          currentIndex: nextIndex,
        ),
      ),
    );
  }

  // 이전 유저 확인(스와이프)
  void _goToPrevUser() {
    final all = widget.allUsers;
    final prevIndex = _currentIndex - 1;
    if (prevIndex < 0) {
      print("첫 번째 유저 => 이전 없음");
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => MatchUserCardCorpInfo(
          item: all[prevIndex],
          corpId: widget.corpId,
          allUsers: all,
          currentIndex: prevIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 1) 먼저 로딩 상태 확인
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
          _openNextUserPage();
        } else if (details.primaryVelocity != null &&
            details.primaryVelocity! > 0) {
          _goToPrevUser();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SingleChildScrollView(
          child: Column(
            children: [
              const FixedBar(),
              const TopNavigationBarNomalForm(title: "매칭 상세정보!"),
              // 상단
              _buildTopSection(),
              // 중간
              _buildMiddleScores(),
              // 하단
              _buildRadarAndSummary(),
            ],
          ),
        ),
      ),
    );
  }

// _buildTopSection() 내 IconButton 수정 예시
  Widget _buildTopSection() {
    final String? corpImage =
        companyData?['userImage'] ?? widget.item['userImage'];
    final corpName =
        companyData?['userName'] ?? widget.item['userName'] ?? "이름 없음";
    final corplocation = companyData?['address'] ?? "지역 정보 없음";
    final birthdate = companyData?['birthdate'] ?? widget.item['birthdate'];

    // 생년월일 → 나이 계산
    int age = 0;
    if (birthdate != null) {
      final parsedDate = DateTime.tryParse(birthdate);
      if (parsedDate != null) {
        final now = DateTime.now();
        age = now.year - parsedDate.year;
        // 생일이 지나지 않았으면 -1
        if (now.month < parsedDate.month ||
            (now.month == parsedDate.month && now.day < parsedDate.day)) {
          age--;
        }
      }
    }

    // **추가: hasApplied 여부 → 지원한 경우에만 실제 이미지 노출**
    final bool hasApplied =
        companyData?['hasApplied'] ?? widget.item['hasApplied'] ?? false;

    return Container(
      // 전체 배경을 회색으로
      color: Colors.grey[300],
      height: 200,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 왼쪽: 200×200 사이즈 박스
          SizedBox(
            width: 200,
            height: 200,
            child: hasApplied
                ? Image.network(
                    corpImage ?? "https://example.com/default_profile.png",
                    fit: BoxFit.scaleDown,
                  )
                : Image.network(
                    // 지원하지 않은 경우, 기본 이미지
                    "https://example.com/default_profile.png",
                    fit: BoxFit.scaleDown,
                  ),
          ),
          const SizedBox(width: 16),

          Expanded(
            child: Column(
              // Column의 세로축(주축) 정렬을 가운데(Center)나 끝(End)으로 변경하면
              // 텍스트들이 아래쪽으로 이동
              mainAxisAlignment: MainAxisAlignment.center, // 또는 .end
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "이름: $corpName",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "나이: $age",
                  style: const TextStyle(fontSize: 16, color: Colors.black),
                ),
                const SizedBox(height: 8),
                Text(
                  "거주지: $corplocation",
                  style: const TextStyle(fontSize: 16, color: Colors.black),
                ),
              ],
            ),
          ),

          // 오른쪽 끝: 하트 아이콘
          IconButton(
            icon: Icon(
              isLiked ? Icons.favorite : Icons.favorite_border,
              color: Colors.red,
              size: 30,
            ),
            onPressed: () async {
              setState(() {
                isLiked = !isLiked;
              });
              final String userId = widget.item['userId'].toString();
              final String corpId = widget.corpId;
              if (isLiked) {
                await addFavorite(userId, corpId);
              } else {
                await removeFavorite(userId, corpId);
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> addFavorite(String userId, String corpId) async {
    final url = Uri.parse("http://43.203.226.194:3000/favorites_corp");
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'user_id': userId, 'corp_id': corpId}),
    );

    if (response.statusCode == 200) {
      print("찜 저장 성공: ${response.body}");
    } else {
      print("찜 저장 실패: ${response.statusCode}");
    }
  }

// 예시: 찜하기 취소 API 호출
  Future<void> removeFavorite(String userId, String corpId) async {
    final url = Uri.parse("http://43.203.226.194:3000/favorites_corp");
    final response = await http.delete(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'user_id': userId, 'corp_id': corpId}),
    );

    if (response.statusCode == 200) {
      print("찜 삭제 성공: ${response.body}");
    } else {
      print("찜 삭제 실패: ${response.statusCode}");
    }
  }

  Future<void> checkFavoriteStatus() async {
    final String userId = widget.item['userId'].toString();
    final String corpId = widget.corpId;
    final url =
        Uri.parse("http://43.203.226.194:3000/favorites_corp?user_id=$userId");

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // favorites가 배열로 반환된다고 가정
        final favorites_corp = data['favorites_corp'] as List<dynamic>;
        bool exists = favorites_corp.any((fav) {
          // DB에 저장된 corp_id가 int일 수도 있으므로 toString()으로 비교
          return fav['corp_id'].toString() == corpId;
        });
        setState(() {
          isLiked = exists;
        });
        print("[checkFavoriteStatus] corpId $corpId isLiked: $exists");
      } else {
        print("[checkFavoriteStatus] 서버 응답 오류: ${response.statusCode}");
      }
    } catch (e) {
      print("[checkFavoriteStatus] 예외 발생: $e");
    }
  }

  /// 중간: 회사명 + 항목별 점수 + 토탈 점수
  Widget _buildMiddleScores() {
    final corpName =
        companyData?['userName'] ?? widget.item['userName'] ?? "이름 없음";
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
          Text(
            "관상평",
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.purple),
          ),
          SizedBox(height: 5),

          // (예시) 한줄평 표시
          if (_faceComment == null) ...[
            // 얼굴 분석 결과가 없으면 → 안내 문구
            Text(
              "지원자가 기업에 지원하였을 때에만 관상평을 확인 할 수 있습니다",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[700],
                fontWeight: FontWeight.w600,
              ),
            ),
            const Divider(),
          ] else ...[
            SizedBox(height: 5),
            if (_faceComment != null)
              Text(
                "한줄평: $_faceComment",
                style: TextStyle(
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                  color: Colors.black,
                ),
              ),
            const Divider(),
          ],

          SizedBox(height: 8),
          Text("매칭 점수: $totalScore",
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.purple)),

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
      recommendation = "해당 유저를 추천하지 않습니다.";
    } else if (starCount <= 3) {
      recommendation = "해당 유저에게 기회를 주세요.";
    } else {
      recommendation = "해당 유저와 너무 잘 어울립니다.";
    }

    return Column(
      children: [
        // 1) 별 위에 "AI 추천 점수" 라벨
        Text(
          "AI 추천 점수",
          style: TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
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
      finalDecision = "❌ 해당 유저를 추천하지 않습니다.";
    } else if (totalScore < 40) {
      finalDecision = "⚡ 도전해 볼 만한 유저입니다.";
    } else if (hasPositiveWords) {
      finalDecision = "✅ 매우 추천하는 유저입니다.";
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
    // (A) 먼저 hasApplied 선언
    final bool hasApplied =
        companyData?['hasApplied'] ?? widget.item['hasApplied'] ?? false;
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
    final userIntro = userData?['userIntro'] ?? "개인 소개 없음";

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

          // (E) "상세 정보" 버튼: 지원자인 경우(hasApplied==true)에만 노출
          if (hasApplied)
            ElevatedButton(
              onPressed: () {
                // 클릭 시 profile_user.dart로 이동
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => UserProfile(
                      // 필요하다면 userId 등 파라미터를 넘길 수 있음
                      userId: widget.item['userId'].toString(),
                    ),
                  ),
                );
              },
              child: Text("상세 정보"),
            ),

          SizedBox(height: 10),
        ],
      ),
    );
  }
}
