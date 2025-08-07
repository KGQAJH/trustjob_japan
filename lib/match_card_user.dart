//유저 로그인 > 기업 카드
import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'components/top_navigation_bar_nomal_form.dart';
import 'package:flutter_svg/flutter_svg.dart'; // ⬅️ 배지 SVG 렌더링용
import 'chat_detail_page.dart'; // ✅ 채팅 상세 페이지 import (경로 맞게 조정)
import 'package:trustjob/utils/summary_cache.dart'; // ⬅️ 추가

class MatchUserCardUnified extends StatefulWidget {
  final Map<String, dynamic> item;
  final String userId;
  final List<Map<String, dynamic>> allCorps;
  final int currentIndex;
  final dynamic corpId; // 기존 유지
  final void Function(String corpId, bool applied)? onApplyChanged; // ✅ 추가
  final String adType; // 'A'~'F'

  const MatchUserCardUnified({
    Key? key,
    required this.item,
    required this.userId,
    required this.allCorps,
    required this.currentIndex,
    this.corpId, // ✅ 선택적 파라미터로 변경
    this.onApplyChanged, // ✅ 생성자에도 포함
    required this.adType,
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
  String corpImage4 = "";
  String corpImage5 = "";
  String summaryText = "AI 요약 로딩 중...";
  bool isApplied = false;
  List<String> badgeAssets = [];
  Map<String, dynamic> _corp = {}; // ✅ 여기에 추가
  Map<String, dynamic> _score = {};
  bool isCorpLikedMe = false; // ✅ 기업이 나를 찜했는지
  bool isMutualChatReady = false; // ✅ 쌍방 매칭 여부(지원 + 기업찜)
  late final String _cacheKey;
  bool _summaryRequested = false;

  @override
  void initState() {
    super.initState();
    debugPrint('[MATCH-PAGE] adType=${widget.adType} '
        'userId=${widget.userId} corpId=${widget.corpId}');

// ① corpId 우선순위: widget.corpId → widget.item['corpId']
    final corpIdKey =
        (widget.corpId ?? widget.item['corpId'])?.toString() ?? '';
    _cacheKey = "user:${widget.userId}:corp:$corpIdKey";

    /* 캐시 키 계산 … */

    // ── 캐시 HIT → 즉시 표시 ──
    final cached = SummaryCache().fetch(_cacheKey);
    debugPrint('[CACHE-GET] key=$_cacheKey hit=${cached != null}');
    if (cached != null && cached.isNotEmpty) {
      summaryText = cached; // HIT
      _summaryRequested = true; // ★ 더 이상 요약 호출 금지
    }

    // ── 상세 정보는 항상 필요 ──
    if (widget.item.containsKey('corpName')) {
      _corp = widget.item;
      _score = widget.item['matchScore'] ?? {};
      isLoading = false; // ✔ 스피너 즉시 해제 (변경)
      _fetchCorpInfo(); // 위치·찜 여부 최신화
      _fetchCompanyDetail(); // 회사 소개·이미지 등
      checkIfApplied();
      _checkCorpLikedMe();
    } else {
      _fetchCorpInfo(); // 데이터 없는 경우
    }

    // 요약이 없을 때만 호출
    if (cached == null || cached.isEmpty) {
      _fetchSummaryText();
    } // ← cached MISS 블록 끝
  } // ← 반드시 initState 닫힘!  ⚠️ 이 중괄호가 빠지면 "_fetchCorpInfo local variable" 오류

  String formatDynamicList(dynamic value) {
    if (value == null) return "-";
    // 1) 이미 List 인 경우
    if (value is List) return value.join(', ');
    // 2) 문자열인데 JSON 배열 형태
    if (value is String && value.trim().startsWith('[')) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is List) return decoded.join(', ');
      } catch (_) {}
    }
    // 3) 일반 콤마 구분 문자열
    if (value is String) return value;
    return value.toString();
  }

  Future<void> _fetchCorpInfo() async {
    final corpId = widget.item['corpId']?.toString() ??
        widget.item['corp_id']?.toString() ??
        '';
    if (corpId.isEmpty) return;

    final url = Uri.parse(
        "http://15.165.253.125:3000/matching_user_corp?corpId=$corpId&userId=${widget.userId}");

    final res = await http.get(url);

    if (res.statusCode == 200) {
      final List<dynamic> list = jsonDecode(res.body);
      final found = list.firstWhere(
        (e) => e['corpId'].toString() == corpId,
        orElse: () => {},
      );

      setState(() {
        _corp = found;
        _score = found['matchScore'] ?? {};
        isLoading = false; // ✔ 스피너 해제 (변경)
      });

      // ✅ fetch 후 이후 함수들 호출
      _fetchCompanyDetail();
      checkIfApplied();
    }
  }

  Future<void> _fetchCompanyDetail() async {
    final userId = widget.userId;
    final corpId = widget.item['corpId'].toString();
    final url = Uri.parse(
        "http://15.165.253.125:3000/matching_user_corp?userId=$userId");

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
            corpImage4 = foundItem['corpImage4'] ?? "";
            corpImage5 = foundItem['corpImage5'] ?? "";

            // 만약 서버에서 하나만 내려준다거나, 이름이 corpImage라면?
            // corpImage1 = foundItem['corpImage'];
            // corpImage2 = "";
            // corpImage3 = "";
          });
          debugPrint('[AI-REQ] key=$_cacheKey');
          await _fetchSummaryText();
          if (!_summaryRequested) {
            await _fetchSummaryText();
          }
        }
      }
    } catch (e) {
      print("_fetchCompanyDetail 오류: $e");
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> applyToFavorite() async {
    final url = Uri.parse("http://15.165.253.125:3000/user_apply/apply");
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': widget.userId,
        'corp_id': widget.item['corpId'].toString(),
        'message': "눈 여겨보던 [${widget.userId}]님이 채용 지원했습니다.👏",
        'extraMessage': "궁금한게 있다면 터치하여 대화를 시작해주세요!"
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 409) {
      setState(() {
        isApplied = true;
        isMutualChatReady = isApplied && isCorpLikedMe;
      });
      // 지원 직후 기업 찜 여부를 한번 더 확인(실시간 반영)
      await _checkCorpLikedMe();
      widget.onApplyChanged?.call(widget.item['corpId'].toString(), true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('지원이 완료되었습니다.')),
      );
    } else {
      print('❌ 지원 실패: ${response.statusCode} - ${response.body}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('지원에 실패했습니다. 다시 시도해주세요.')),
      );
    }
  }

  /// (프로필 페이지와 동일) – careerCount / hasGrad / hasCert / hasPort 키 사용
  List<String> _determineBadges(Map<String, dynamic> b) {
    final int cnt = (b['careerCount'] ?? 0) as int;
    final careerBadge = [
      'assets/badges/newbi.svg', // 0
      'assets/badges/career1.svg', // 1
      'assets/badges/career2.svg', // 2
      'assets/badges/career3.svg', // 3+
    ][cnt.clamp(0, 3)];

    final List<String> result = [careerBadge];
    if (b['hasGrad'] == true) result.add('assets/badges/tax.svg');
    if (b['hasCert'] == true) result.add('assets/badges/certificate.svg');
    if (b['hasPort'] == true) result.add('assets/badges/portfolio.svg');
    return result.take(8).toList();
  }

  Widget _buildBadge(String path) => path.toLowerCase().endsWith('.svg')
      ? SvgPicture.asset(path, width: 48)
      : Image.asset(path, width: 48);

  Future<void> _fetchSummaryText() async {
    if (_summaryRequested) return; // ❷ 중복 방지
    _summaryRequested = true;
    final corpIntro = companyData?['corpIntro'] ?? "소개 정보 없음";
    final corpDifferent = companyData?['corpDifferent'] ?? "차별점 정보 없음";
    final userIntro = companyData?['userIntro'] ?? "자기소개 정보 없음";

    try {
      // ✅ OpenAI로 전환 + 모델 폴백
      final response = await http.post(
        Uri.parse(
            "http://15.165.253.125:3000/ai/summarize_corp"), // ex) https://api.need4u.co.kr/ai/summarize
        headers: {'Content-Type': 'application/json' /* + (권장) 인증 토큰 */},
        body: jsonEncode({
          "corpIntro": corpIntro,
          "corpDifferent": corpDifferent,
          "userIntro": userIntro,
          "corpLocation": companyData?['worklocation'] ?? "",
          "corpExp": companyData?['corpExp'] ?? "",
          "corpMbti": companyData?['corpMbti'] ?? "",
          "corpSelfIntro": companyData?['corpSelfIntro'] ?? "",
          "corpSelfIntro2": companyData?['corpSelfIntro2'] ?? "",
          "corpSelfIntro3": companyData?['corpSelfIntro3'] ?? "",
          "corpSpecialty": companyData?['corpSepcialty'] ?? "",
          "careerNoPref": companyData?['careerNoPref'] ?? "",
          "corpJobs": (companyData?['corpJobs'] is List)
              ? (companyData!['corpJobs'] as List).join(', ')
              : companyData?['corpJobs']?.toString() ?? "",
        }),
      );
      if (!mounted) return; // 🔐 가드
      if (response.statusCode != 200) {
        final bodyStr = utf8.decode(response.bodyBytes);
        setState(() => summaryText = "AI 오류: $bodyStr");
        return;
      }

      final summary =
          jsonDecode(utf8.decode(response.bodyBytes))['summary']?.toString() ??
              "";
      if (!mounted) return;
      setState(() => summaryText = summary);
      // ③ corpIdKey 보정: 만약 최초 키에 corpId 가 비어 있었다면 교체
      final corpIdKey =
          (widget.corpId ?? widget.item['corpId'])?.toString() ?? '';
      final finalKey = "user:${widget.userId}:corp:$corpIdKey";
      debugPrint('[AI-RES] $_cacheKey status=${response.statusCode}');
      debugPrint('[CACHE-SET] key=$_cacheKey len=${summary.length}');
      if (!mounted) return;
      setState(() => summaryText = summary);
      SummaryCache().set(finalKey, summary);
    } catch (e) {
      debugPrint('[AI-ERR] $_cacheKey msg=$e');
      if (mounted) setState(() => summaryText = "AI 요약 에러: $e");
    }
  }

  /// 기업이 이 유저(widget.userId)를 찜했는지 확인
  Future<void> _checkCorpLikedMe() async {
    try {
      final corpId = widget.item['corpId']?.toString() ??
          widget.item['corp_id']?.toString() ??
          '';
      if (corpId.isEmpty) return;

      final url = Uri.parse(
          "http://15.165.253.125:3000/favorites_corp/corp?corp_id=$corpId");
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        final list = (data['favorites_corp'] as List?) ?? [];
        final liked = list.any((e) =>
            (e['user_id']?.toString() ?? e['userId']?.toString()) ==
            widget.userId);
        setState(() {
          isCorpLikedMe = liked;
          isMutualChatReady = liked && isApplied;
        });
      }
    } catch (e) {
      debugPrint("기업 찜 여부 조회 에러: $e");
    }
  }

  void _openChat() {
    final corpId = widget.item['corpId']?.toString() ??
        widget.item['corp_id']?.toString() ??
        '';
    if (corpId.isEmpty) return;
    debugPrint(
        '[CHAT NAV] open from USER -> corpId=$corpId / userId=${widget.userId}');
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatDetailPage(
          userId: widget.userId.toString(),
          corpId: corpId,
          currentUserType: 'user', // ✅ 유저 관점
        ),
      ),
    );
  }

  Future<void> checkIfApplied() async {
    final userId = widget.userId;
    final corpId = widget.item['corpId'].toString();
    final url = Uri.parse(
        "http://15.165.253.125:3000/user_apply/check?user_id=$userId&corp_id=$corpId");
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          isApplied = data['applied'] ?? false;
          isMutualChatReady = isApplied && isCorpLikedMe;
        });
      }
    } catch (e) {
      print("지원 여부 확인 에러: $e");
    }
  }

  Widget _buildImageSection(String url) => Container(
        height: 400,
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
            adType: '',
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
            adType: '',
          ),
        ),
      );
    }
  }

  Future<void> cancelApply() async {
    final url = Uri.parse("http://15.165.253.125:3000/user_apply/apply");
    final response = await http.delete(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': widget.userId,
        'corp_id': widget.item['corpId'].toString(),
      }),
    );

    if (response.statusCode == 200) {
      setState(() {
        isApplied = false;
        isMutualChatReady = false;
      });
      widget.onApplyChanged?.call(widget.item['corpId'].toString(), false);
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
    final corpId = widget.item['corpId'] ?? widget.item['id'];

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
                    if (badgeAssets.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: SizedBox(
                          height: 52,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: badgeAssets.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, idx) =>
                                _buildBadge(badgeAssets[idx]),
                          ),
                        ),
                      ),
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
                    _buildTextItem(
                        "희망 나이대", formatDynamicList(companyData?['workerAge'])),
                    _buildTextItem("희망 성별",
                        formatDynamicList(companyData?['genderNoPref'])),
                    _buildTextItem("희망 국적",
                        formatDynamicList(companyData?['nationalityNoPref'])),
                    _buildTextItem(
                      "경력 무관 여부",
                      companyData?['careerNoPref'],
                    ),
                    _buildTextItem("근무 형태",
                        formatDynamicList(companyData?['corpWorkTypes'])),
                    _buildTextItem("근무 위치",
                        formatDynamicList(companyData?['corpLocations'])),
                    _buildTextItem(
                        "모집 직종", formatDynamicList(companyData?['corpJobs'])),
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
                    _buildTextItem("기업 인원", companyData?['employee']),
                    _buildTextItem("기업의 작년 매출", companyData?['sales']),
                    _buildTextItem("본사 위치",
                        formatDynamicList(companyData?['corpLocations'])),
                    _buildTextItem(
                        "근무 요일", formatDynamicList(companyData?['workday'])),
                    _buildTextItem(
                        "근무 시간", formatDynamicList(companyData?['worktime'])),
                    _buildTextItem("근무 휴무일",
                        formatDynamicList(companyData?['workholiday'])),
                    _buildTextItem("기업 복지",
                        formatDynamicList(companyData?['workbenefits'])),
                    _buildTextItem("기업 소개", companyData?['corpIntro']),
                    _buildTextItem("기업 차별점", companyData?['corpDifferent']),
                    const SizedBox(height: 10),
                    _buildImageSection(corpImage4),
                    Text(
                      "지원자 추가 인적사항은!?",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildTextItem("지원자 키", companyData?['corpHeight']),
                    _buildTextItem("지원자 몸매", companyData?['corpBody']),
                    _buildTextItem("지원자 얼굴", companyData?['corpFace']),
                    _buildTextItem("흡연여부", companyData?['corpSmoke']),
                    _buildTextItem("음주여부", companyData?['corpDrunk']),
                    _buildTextItem("지원자 종교", companyData?['corpReligion']),
                    const SizedBox(height: 10),
                    _buildImageSection(corpImage5),
                    const SizedBox(height: 15),
                    Center(
                      child: SizedBox(
                        height: 70,
                        width: 56 * 6,
                        child: ElevatedButton(
                          onPressed: isMutualChatReady ? _openChat : null,
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20), // 둥근 모서리
                            ),
                            backgroundColor: Colors.green,
                            disabledBackgroundColor: Colors.grey,
                            foregroundColor: Colors.black,
                            elevation: 2,
                          ),
                          child: Text(
                            isMutualChatReady
                                ? '채팅 연결 바로하기'
                                : '해당 기업이 "찜"하지 않았어요!', // 비활성 시 "test"s
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.black,
                                fontSize: 18),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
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
                      child: Column(
                        children: [
                          ElevatedButton(
                            onPressed:
                                isApplied ? cancelApply : applyToFavorite,
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  isApplied ? Colors.red : Colors.black,
                            ),
                            child: Text(
                              isApplied ? "지원 취소" : "지원하기",
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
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
      ..color = Colors.black.withOpacity(0.4)
      ..style = PaintingStyle.fill;
    canvas.drawPath(dataPath, fillPaint);

    final outlinePaint = Paint()
      ..color = Colors.black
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
