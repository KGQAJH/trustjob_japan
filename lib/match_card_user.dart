//유저 로그인 > 기업 카드
import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'components/top_navigation_bar_nomal_form.dart';
import 'package:flutter_svg/flutter_svg.dart'; // ⬅️ 배지 SVG 렌더링용
import 'components/watermarked_image.dart';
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
  final Map<String, dynamic>? matchScore; // ✅ 추가

  const MatchUserCardUnified({
    Key? key,
    required this.item,
    required this.userId,
    required this.allCorps,
    required this.currentIndex,
    this.corpId, // ✅ 선택적 파라미터로 변경
    this.onApplyChanged, // ✅ 생성자에도 포함
    required this.adType,
    this.matchScore,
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
  // ✅ 기업 프로필 조회(유저가 기업 카드 열 때) 중복/레이스 방지용
  String? _viewLoggedForCorpId; // 성공적으로 기록된 corpId
  String? _inFlightForCorpId; // 네트워크 진행 중 corpId (레이스 방지)

  @override
  void initState() {
    super.initState();
    debugPrint('[MATCH-PAGE] adType=${widget.adType} '
        'userId=${widget.userId} corpId=${widget.corpId}');

// ① corpId 우선순위: widget.corpId → widget.item['corpId']
    final corpIdKey =
        (widget.corpId ?? widget.item['corpId'])?.toString() ?? '';
    _cacheKey = "user:${widget.userId}:corp:$corpIdKey";
    _logProfileViewOnce(); // ✅ 최초 진입 시 1회 증가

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

  @override
  void didUpdateWidget(covariant MatchUserCardUnified oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.corpId != widget.corpId) {
      _inFlightForCorpId = null; // 다른 기업으로 전환 시 재시도 허용
      _logProfileViewOnce(); // 변경된 기업에 대해 1회 증가
    }
  }

  Future<void> _logProfileViewOnce() async {
    // ✅ corpId 우선순위: 위젯에 직접 전달된 값 → 카드 아이템 내 값
    final cid = (widget.corpId ?? widget.item['corpId'])?.toString() ?? '';
    if (cid.isEmpty) return; // corpId 없으면 스킵

    // 1) 이미 성공적으로 기록된 기업이면 스킵
    if (_viewLoggedForCorpId == cid) return;
    // 2) 네트워크 진행 중이면 스킵(레이스 방지)
    if (_inFlightForCorpId == cid) return;

    // 3) 진행 중 락 선적용
    _inFlightForCorpId = cid;
    try {
      final res = await http.post(
        Uri.parse('https://api.itlab.io.kr/InquireCorp/view'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'corp_id': cid}), // ✅ 정확한 corp_id 전송
      );
      debugPrint(
          '[VIEW][CORP] corp=$cid status=${res.statusCode} body=${res.body}');
      if (res.statusCode == 200) {
        _viewLoggedForCorpId = cid; // 성공 후에만 영구 가드
      } else {
        _inFlightForCorpId = null; // 실패 시 재시도 가능
      }
    } catch (e) {
      debugPrint('[VIEW][CORP][ERR] $e');
      _inFlightForCorpId = null; // 예외 시 재시도 가능
    }
  }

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
        "https://api.itlab.io.kr/matching_user_corp?corpId=$corpId&userId=${widget.userId}");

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
    final url =
        Uri.parse("https://api.itlab.io.kr/matching_user_corp?userId=$userId");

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
    final url = Uri.parse("https://api.itlab.io.kr/user_apply/apply");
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
            "https://api.itlab.io.kr/ai/summarize_corp"), // ex) https://api.need4u.co.kr/ai/summarize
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
          "https://api.itlab.io.kr/favorites_corp/corp?corp_id=$corpId");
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
        "https://api.itlab.io.kr/user_apply/check?user_id=$userId&corp_id=$corpId");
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

  Widget _buildImageSection(String? imageUrl) => SizedBox(
        width: double.infinity, // 가로 꽉 채우기
        height: 400,
        child: imageUrl != null && imageUrl.isNotEmpty
            ? WatermarkedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                errorWidget: Container(
                  color: Colors.grey[300],
                  alignment: Alignment.center,
                  child: const Icon(Icons.image, size: 80, color: Colors.grey),
                ),
              )
            : Container(
                color: Colors.grey[300],
                alignment: Alignment.center,
                child: const Icon(Icons.image, size: 80, color: Colors.grey),
              ),
      );

  Widget _buildTextItem(String label, String? value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label.isNotEmpty)
              Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.black)),
            if (label.isNotEmpty) const SizedBox(height: 6),
            Text(value ?? "-",
                softWrap: true,
                style: TextStyle(
                    color: Colors.black, fontFamily: 'NotoSansKR')),
          ],
        ),
      );

  Widget _buildRadarChart(Map<String, dynamic> scores) {
    final keys = scores.keys.toList();
    final values = scores.values.map((v) => (v as num).toDouble()).toList();
    final koreanLabels = keys.map((k) => _prettyKey(k)).toList();
    return CustomPaint(
      size: Size(300, 300),
      painter: _RadarPainter(koreanLabels, values,
          seriesColor: const Color.fromARGB(255, 35, 147, 245)),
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
    final url = Uri.parse("https://api.itlab.io.kr/user_apply/apply");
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
            TopNavigationBarNomalForm(title: "상세보기"),

            // (3) 스크롤 가능한 내용
            Expanded(
              child: SingleChildScrollView(
                // ⬇︎ 좌우 여백 제거, 세로만 유지
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (corpImage1 != null && corpImage1.isNotEmpty)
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
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "🏢기업 기본 정보",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTextItem("🏢 기업명", companyData?['corpName']),
                          _buildTextItem("💼 직종", companyData?['category']),
                          _buildTextItem(
                              "👤 대표 이름", companyData?['representativeName']),
                          _buildTextItem(
                              "📞 대표 번호", companyData?['companyPhonenumber']),
                          _buildTextItem("📍 주소", companyData?['corpAdrees']),
                        ],
                      ),
                    ),
                    if (corpImage2 != null && corpImage2.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _buildImageSection(corpImage2),
                      const SizedBox(height: 10),
                    ],
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "💁🏻모집 집종",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTextItem("💼 모집 직종",
                              formatDynamicList(companyData?['corpJobs'])),
                          _buildTextItem("🧭 근무 형태",
                              formatDynamicList(companyData?['corpWorkTypes'])),
                          _buildTextItem("📍 근무 위치",
                              formatDynamicList(companyData?['corpLocations'])),
                          _buildTextItem(
                              "💰 급여", companyData?['workPay']?.toString()),
                          _buildTextItem(
                            "💼 경력 무관 여부",
                            companyData?['careerNoPref'],
                          ),
                          _buildTextItem("👥 희망 나이대",
                              formatDynamicList(companyData?['workerAge'])),
                          _buildTextItem("⚧️ 희망 성별",
                              formatDynamicList(companyData?['genderNoPref'])),
                          _buildTextItem(
                              "🌍 희망 국적",
                              formatDynamicList(
                                  companyData?['nationalityNoPref'])),
                        ],
                      ),
                    ),
                    if (corpImage3 != null && corpImage3.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _buildImageSection(corpImage3),
                      const SizedBox(height: 10),
                    ],
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "👍🏻우리 회사 자랑!",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTextItem("👥 기업 인원", companyData?['employee']),
                          _buildTextItem("💰 기업의 작년 매출", companyData?['sales']),
                          _buildTextItem("📍 본사 위치",
                              formatDynamicList(companyData?['corpLocations'])),
                          _buildTextItem("📅 근무 요일",
                              formatDynamicList(companyData?['workday'])),
                          _buildTextItem("🕒 근무 시간",
                              formatDynamicList(companyData?['worktime'])),
                          _buildTextItem("🌴 근무 휴무일",
                              formatDynamicList(companyData?['workholiday'])),
                          _buildTextItem("🎁 기업 복지",
                              formatDynamicList(companyData?['workbenefits'])),
                          _buildTextItem("📝 기업 소개", companyData?['corpIntro']),
                        ],
                      ),
                    ),
                    if (corpImage4 != null && corpImage4.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _buildImageSection(corpImage4),
                      const SizedBox(height: 10),
                    ],
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "🎤우리 회사는...",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTextItem(
                              "💼 우리 회사는 어떤 회사인가요?", companyData?['corpIntro']),
                          _buildTextItem("💎 우리 회사는 무슨 일을 하는 회사인가요?",
                              companyData?['corpDifferent']),
                          _buildTextItem("📈 어떤 방향으로 성장하고 있나요?",
                              companyData?['corpSelfIntro']),
                          _buildTextItem("✨ 일하기 좋은 환경인가요?",
                              companyData?['corpSelfIntro2']),
                          _buildTextItem("👥 어떤 사람을 원하나요?",
                              companyData?['corpSelfIntro3']),
                        ],
                      ),
                    ),
                    if (corpImage5 != null && corpImage5.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _buildImageSection(corpImage5),
                      const SizedBox(height: 10),
                    ],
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
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16), // ⬅ 좌우 여백
                      child: Text(
                        "매칭 점수",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    Center(
                      child: _buildRadarChart(
                        Map<String, dynamic>.from(detailScores),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Builder(builder: (_) {
                      // 서버/프론트에서 이미 있는 점수 맵을 사용하세요.
                      // 예: final Map<String, num> scores = {
                      //   'appeal': 72, 'jobExp': 81, 'location': 58, 'mbti': 47, 'career': 65, 'job': 54, 'workType': 69
                      // };
                      final Map<String, num> scores =
                          Map<String, num>.from(detailScores);
                      if (scores.isEmpty) return const SizedBox.shrink();

                      final total = totalScore.toString();
                      final top3 = _topN(scores, 3);
                      final bottom2 = _bottomN(scores, 2);

                      // 한 줄 해설 만들기
                      final topMsg =
                          top3.map((e) => _prettyKey(e.key)).join('·');
                      final bottomMsg =
                          bottom2.map((e) => _prettyKey(e.key)).join('·');
                      final summaryLine = "강점: $topMsg / 보완: $bottomMsg";

                      return SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Top3
                            const Text("상위 항목 Top 3개",
                                style: TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: top3
                                  .map((e) => _ScorePill(
                                      label: _prettyKey(e.key), value: e.value))
                                  .toList(),
                            ),

                            const SizedBox(height: 12),
                            // Bottom2
                            const Text("하위 항목",
                                style: TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: bottom2
                                  .map((e) => _ScorePill(
                                      label: _prettyKey(e.key),
                                      value: e.value,
                                      subtle: true))
                                  .toList(),
                            ),

                            const SizedBox(height: 12),
                            // 한 줄 해설
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF7F7F7),
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: const Color(0xFFEDEDED)),
                              ),
                              child: Text(
                                summaryLine,
                                style: const TextStyle(
                                    fontSize: 13, color: Colors.black87),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 20),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "AI 요약",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    SectionCard(
                      child: Text(
                        summaryText,
                        style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black,
                            fontFamily: 'NotoSansKR'),
                      ),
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
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'NotoSansKR'),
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

/// 기업 정보 섹션(텍스트 묶음)을 감싸는 카드
class SectionCard extends StatelessWidget {
  final Widget child;
  const SectionCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 100),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16), // 좌측 살짝 더 여유
      decoration: BoxDecoration(
        // 은은한 입체감(화이트 → 아주 옅은 그레이)
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFF9F9F9)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAEAEA)), // 더 얇게 보이는 라인
        boxShadow: const [
          // 바닥 그림자(메인)
          BoxShadow(
            color: Color(0x1A000000), // black 10%
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
          // 가까운 그림자(세컨드)
          BoxShadow(
            color: Color(0x0D000000), // black 5%
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<String> labels;
  final List<double> values;
  final Color seriesColor;

  _RadarPainter(this.labels, this.values,
      {this.seriesColor = const Color.fromARGB(255, 35, 147, 245)});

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
      ..color = seriesColor.withOpacity(0.32)
      ..style = PaintingStyle.fill;
    canvas.drawPath(dataPath, fillPaint);

    final outlinePaint = Paint()
      ..color = seriesColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(dataPath, outlinePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

List<MapEntry<String, num>> _topN(Map<String, num> m, int n) {
  final list = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  return list.take(n).toList();
}

List<MapEntry<String, num>> _bottomN(Map<String, num> m, int n) {
  final list = m.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
  return list.take(n).toList();
}

String _prettyKey(String k) {
  switch (k) {
    case 'jobExp':
      return '직무경험';
    case 'workType':
      return '근무형태';
    case 'location':
      return '지역';
    case 'mbti':
      return 'MBTI';
    case 'career':
      return '경력';
    case 'job':
      return '직무';
    case 'appeal':
      return '어필';
    case 'salary':
      return '급여';
    case 'age':
      return '나이';
    case 'period':
      return '근무기간';
    case 'gender':
      return '성별';
    case 'nationality':
      return '국적';
    case 'education':
      return '학력';
    default:
      return k;
  }
}

class _ScorePill extends StatelessWidget {
  final String label;
  final num value;
  final bool subtle;
  const _ScorePill(
      {required this.label, required this.value, this.subtle = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: subtle ? const Color(0xFFF0F0F0) : const Color(0xFF151515),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
            color: subtle ? const Color(0xFFE5E5E5) : const Color(0xFF151515)),
        boxShadow: subtle
            ? []
            : [
                BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 4))
              ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: TextStyle(
                  color: subtle ? Colors.black87 : Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          const SizedBox(width: 6),
          Text("${value.toInt()}",
              style: TextStyle(
                  color: subtle ? Colors.black54 : Colors.white70,
                  fontSize: 12)),
        ],
      ),
    );
  }
}

/// ✔ 상단 고정 바
