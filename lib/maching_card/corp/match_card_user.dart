//유저 로그인 > 기업 카드
import 'dart:ui';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:flutter_svg/flutter_svg.dart'; // ⬅️ 배지 SVG 렌더링용
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import '../../components/watermarked_image.dart';
import '../../comunity/chat_detail_page.dart'; // ✅ 채팅 상세 페이지 import (경로 맞게 조정)
import 'package:trustjob/utils/summary_cache.dart'; // ⬅️ 추가
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import
import '../../input_data/user/0_upload_shape.dart'; // ✅ 사진 등록 페이지 import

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

class _MatchUserCardUnifiedState extends State<MatchUserCardUnified>
    with TickerProviderStateMixin {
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

  // ✅ 섹션 스크롤 제어용
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _companyInfoKey = GlobalKey();
  final GlobalKey _recruitInfoKey = GlobalKey();
  final GlobalKey _introWelfareKey = GlobalKey();
  final GlobalKey _aiAnalysisKey = GlobalKey();
  final GlobalKey _matchScoreKey = GlobalKey(); // ✅ 매칭 점수 섹션 키

  // ✅ NEW 배지 애니메이션용
  late AnimationController _newBadgeAnimationController;
  late Animation<double> _newBadgeAnimation;

  // ✅ 매칭 점수 애니메이션
  late AnimationController _animationController;
  late Animation<double> _chartAnimation; // 차트 애니메이션
  late Animation<double> _textAnimation; // 텍스트 애니메이션
  bool _hasAnimated = false; // ✅ 애니메이션 실행 여부
  
  // ✅ 공 애니메이션
  late AnimationController _ballAnimationController;

  // ✅ 하단 고정 버튼 관련 상수
  static const double _bottomButtonHeight = 56.0; // 버튼 높이
  static const double _bottomButtonPadding = 16.0; // 상하좌우 패딩
  static const double _bottomButtonTotalHeight =
      _bottomButtonHeight + (_bottomButtonPadding * 2); // 총 높이 (88)

  @override
  void initState() {
    super.initState();
    debugPrint('[MATCH-PAGE] adType=${widget.adType} '
        'userId=${widget.userId} corpId=${widget.corpId}');

    // ✅ NEW 배지 애니메이션 초기화
    _newBadgeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    )..repeat(reverse: true);

    _newBadgeAnimation = Tween<double>(begin: 10.0, end: 50.0).animate(
      CurvedAnimation(
        parent: _newBadgeAnimationController,
        curve: Curves.linear,
      ),
    );

    // ✅ 매칭 점수 애니메이션 초기화
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );

    // 차트 애니메이션: 0~1 (포인트 찍히기 + 연결 + 색 채우기)
    _chartAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 1.0, curve: Curves.easeOut),
      ),
    );

    // 텍스트 애니메이션: 0~1 (위에서 아래로)
    _textAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
      ),
    );

    // ✅ 공 애니메이션 초기화
    _ballAnimationController = AnimationController(
      duration: const Duration(seconds: 400), // 0.3배속
      vsync: this,
    )..repeat(); // 반복 재생

    // ✅ 스크롤 감지 - 매칭 점수 섹션으로 포커스 이동 시 애니메이션 시작
    _scrollController.addListener(_checkScrollPosition);

// ① corpId 우선순위: widget.corpId → widget.item['corpId']
    final corpIdKey =
        (widget.corpId ?? widget.item['corpId'])?.toString() ?? '';

    // ✅ 날짜 기반 캐시 키 생성 (매일 자동 갱신)
    final today = DateTime.now().toLocal();
    final dateKey =
        '${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}';
    _cacheKey = "user:${widget.userId}:corp:$corpIdKey:$dateKey";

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
      // ✅ 모든 데이터 로드 후 isLoading을 false로 변경
      _loadAllData();
    } else {
      _loadAllData(); // 데이터 없는 경우에도 로드 시도
    }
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
        Uri.parse('${AppConfig.apiBaseUrl}/InquireCorp/view'),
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

  /// ✅ 모든 필수 데이터를 병렬로 로드
  Future<void> _loadAllData() async {
    try {
      // 병렬로 모든 데이터 로드
      await Future.wait([
        _fetchCorpInfo(),
        _fetchCompanyDetail(),
        checkIfApplied(),
        _checkCorpLikedMe(),
      ]);

      // AI 요약 로드 (캐시 MISS인 경우만)
      final cached = SummaryCache().fetch(_cacheKey);
      if (cached == null || cached.isEmpty) {
        await _fetchSummaryText();
      }

      // ✅ 모든 데이터 로드 완료 후 채팅 상태 재계산 및 화면 표시
      if (mounted) {
        setState(() {
          isMutualChatReady = isApplied && isCorpLikedMe;
          debugPrint('[CHAT-READY] isApplied=$isApplied, isCorpLikedMe=$isCorpLikedMe, isMutualChatReady=$isMutualChatReady');
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('[LOAD-ERROR] $e');
      if (mounted) {
        setState(() {
          isLoading = false; // 에러 시에도 화면 표시
        });
      }
    }
  }

  Future<void> _fetchCorpInfo() async {
    final corpId = widget.item['corpId']?.toString() ??
        widget.item['corp_id']?.toString() ??
        '';
    if (corpId.isEmpty) return;

    final url = Uri.parse(
        "${AppConfig.apiBaseUrl}/matching_user_corp?corpId=$corpId&userId=${widget.userId}");

    final res = await http.get(url);

    if (res.statusCode == 200) {
      final List<dynamic> list = jsonDecode(res.body);
      final found = list.firstWhere(
        (e) => e['corpId'].toString() == corpId,
        orElse: () => {},
      );

      if (mounted) {
        setState(() {
          _corp = found;
          _score = found['matchScore'] ?? {};
        });
      }
    }
  }

  Future<void> _fetchCompanyDetail() async {
    final userId = widget.userId;
    final corpId = widget.item['corpId'].toString();
    final url =
        Uri.parse("${AppConfig.apiBaseUrl}/matching_user_corp?userId=$userId");

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final dataList = jsonDecode(response.body) as List<dynamic>;
        final foundItem = dataList.firstWhere(
          (e) => e['corpId'].toString() == corpId,
          orElse: () => null,
        );

        if (foundItem != null && mounted) {
          setState(() {
            // (1) 서버에서 내려준 필드 통째로 할당
            companyData = foundItem;

            // (2) 5개의 이미지 필드
            corpImage1 = foundItem['corpImage1'] ?? "";
            corpImage2 = foundItem['corpImage2'] ?? "";
            corpImage3 = foundItem['corpImage3'] ?? "";
            corpImage4 = foundItem['corpImage4'] ?? "";
            corpImage5 = foundItem['corpImage5'] ?? "";
          });
        }
      }
    } catch (e) {
      debugPrint("_fetchCompanyDetail 오류: $e");
    }
  }

  /// ✅ 유저 이미지가 있는지 확인
  Future<bool> _checkUserHasImage() async {
    try {
      final url = Uri.parse(
          "${AppConfig.apiBaseUrl}/user_career_input0/load?user_id=${widget.userId}");
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final images = data['images'] as List?;
        return images != null && images.isNotEmpty;
      }
    } catch (e) {
      debugPrint('❌ 이미지 확인 오류: $e');
    }
    return false;
  }

  /// ✅ 사진 등록 요청 팝업
  void _showPhotoRequiredPopup() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          '사진 등록 필요',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            fontFamily: 'NotoSansKR',
          ),
          textAlign: TextAlign.center,
        ),
        content: const Text(
          '지원하기 위해서는 프로필 사진이 필요합니다.\n사진을 등록해주세요!',
          style: TextStyle(
            fontSize: 14,
            fontFamily: 'NotoSansKR',
            color: Colors.black87,
          ),
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              '취소',
              style: TextStyle(
                fontSize: 14,
                fontFamily: 'NotoSansKR',
                color: Colors.grey,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              // 사진 등록 페이지로 이동
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => UserCareerImage(
                    userId: widget.userId,
                    isEditMode: true, // 저장 후 돌아오도록
                    requireImageForApply: true, // ✅ 지원하기 플로우: 최소 1장 필수
                  ),
                ),
              );
              // 사진 등록 완료 후 자동 지원
              if (result == true && mounted) {
                await _executeApply();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEAB349),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              '등록하기',
              style: TextStyle(
                fontSize: 14,
                fontFamily: 'NotoSansKR',
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// ✅ 실제 지원 실행
  Future<void> _executeApply() async {
    final url = Uri.parse("${AppConfig.apiBaseUrl}/user_apply/apply");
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
      if (mounted) {
        setState(() {
          isApplied = true;
          isMutualChatReady = isApplied && isCorpLikedMe;
        });
      }
      // 지원 직후 기업 찜 여부를 한번 더 확인(실시간 반영)
      await _checkCorpLikedMe();
      widget.onApplyChanged?.call(widget.item['corpId'].toString(), true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('지원이 완료되었습니다.')),
        );
      }
    } else {
      print('❌ 지원 실패: ${response.statusCode} - ${response.body}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('지원에 실패했습니다. 다시 시도해주세요.')),
        );
      }
    }
  }

  Future<void> applyToFavorite() async {
    // ✅ 먼저 유저 이미지가 있는지 확인
    final hasImage = await _checkUserHasImage();
    if (!hasImage) {
      // 이미지가 없으면 팝업 표시
      _showPhotoRequiredPopup();
      return;
    }
    // 이미지가 있으면 바로 지원
    await _executeApply();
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

    // === 기업 정보 ===
    final corpIntro = companyData?['corpIntro'] ?? "";
    final corpDifferent = companyData?['corpDifferent'] ?? "";
    final corpSelfIntro = companyData?['corpSelfIntro'] ?? "";
    final corpSelfIntro2 = companyData?['corpSelfIntro2'] ?? "";
    final corpSelfIntro3 = companyData?['corpSelfIntro3'] ?? "";
    final corpLocation =
        companyData?['worklocation'] ?? companyData?['corpLocations'] ?? "";
    final corpExp = companyData?['corpExp'] ?? "";
    final corpMbti = companyData?['corpMbti'] ?? "";
    final corpSpecialty = companyData?['corpSepcialty'] ?? "";
    final careerNoPref = companyData?['careerNoPref'] ?? "";
    final corpJobs = (companyData?['corpJobs'] is List)
        ? (companyData!['corpJobs'] as List).join(', ')
        : companyData?['corpJobs']?.toString() ?? "";
    final corpWorkTypes = (companyData?['corpWorkTypes'] is List)
        ? (companyData!['corpWorkTypes'] as List).join(', ')
        : companyData?['corpWorkTypes']?.toString() ?? "";
    final corpSalary = companyData?['workPay']?.toString() ??
        companyData?['corpSalary']?.toString() ??
        "";

    // === 유저 정보 (역으로 조회 필요 시 _corp 또는 widget에서) ===
    final userIntro = companyData?['userIntro'] ?? "";
    final userName = _corp['userName'] ?? widget.userId;
    final userJobs = (_corp['userJobs'] is List)
        ? (_corp['userJobs'] as List).join(', ')
        : _corp['userJobs']?.toString() ?? "";
    final userWorkTypes = (_corp['userWorkTypes'] is List)
        ? (_corp['userWorkTypes'] as List).join(', ')
        : _corp['userWorkTypes']?.toString() ?? "";
    final userPay = _corp['userPay']?.toString() ?? "";
    final userExp = (_corp['userExp'] is List)
        ? (_corp['userExp'] as List).join(', ')
        : _corp['userExp']?.toString() ?? "";

    // === 매칭 점수 정보 ===
    final matchScoreDetail =
        _score['detail'] ?? companyData?['matchScore']?['detail'] ?? {};
    final matchScoreTotal =
        _score['total'] ?? companyData?['matchScore']?['total'] ?? 0;

    try {
      debugPrint('[AI-REQ] key=$_cacheKey');
      final response = await http.post(
        Uri.parse("${AppConfig.apiBaseUrl}/ai/summarize_corp"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          // === 기업 정보 ===
          "corpIntro": corpIntro,
          "corpDifferent": corpDifferent,
          "corpSelfIntro": corpSelfIntro,
          "corpSelfIntro2": corpSelfIntro2,
          "corpSelfIntro3": corpSelfIntro3,
          "corpLocation": corpLocation,
          "corpExp": corpExp,
          "corpMbti": corpMbti,
          "corpSpecialty": corpSpecialty,
          "careerNoPref": careerNoPref,
          "corpJobs": corpJobs,
          "corpWorkTypes": corpWorkTypes,
          "corpSalary": corpSalary,

          // === 유저 정보 (컨텍스트) ===
          "userIntro": userIntro,
          "userName": userName,
          "userJobs": userJobs,
          "userWorkTypes": userWorkTypes,
          "userPay": userPay,
          "userExp": userExp,

          // === 매칭 점수 ===
          "matchScore": matchScoreTotal,
          "matchScoreDetail": matchScoreDetail,

          // === 요약 타입 ===
          "summaryType": "user_view_corp", // 유저가 기업을 보는 관점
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

      // ✅ 캐시 저장 시에도 날짜 기반 키 사용
      final corpIdKey =
          (widget.corpId ?? widget.item['corpId'])?.toString() ?? '';
      final today = DateTime.now().toLocal();
      final dateKey =
          '${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}';
      final finalKey = "user:${widget.userId}:corp:$corpIdKey:$dateKey";

      setState(() => summaryText = summary);
      debugPrint(
          '[AI-RES] key=$finalKey status=${response.statusCode} len=${summary.length}');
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
          "${AppConfig.apiBaseUrl}/favorites_corp/corp?corp_id=$corpId");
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
        "${AppConfig.apiBaseUrl}/user_apply/check?user_id=$userId&corp_id=$corpId");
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
        height: 550,
        child: imageUrl != null && imageUrl.isNotEmpty
            ? WatermarkedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                errorWidget: Container(
                  color: Colors.grey[300],
                  alignment: Alignment.center,
                  child: Image.asset(
                    'assets/icon_img/match/no_img_corp.png',
                    fit: BoxFit.cover,
                  ),
                ),
              )
            : Container(
                color: Colors.grey[300],
                alignment: Alignment.center,
                child: Image.asset(
                  'assets/icon_img/match/no_img_corp.png',
                  fit: BoxFit.cover,
                ),
              ),
      );

  Widget _buildTextItem(String label, String? value) {
    // ✅ 값이 null이거나 공백이면 전체 항목을 미노출
    if (value == null || value.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ✅ 카테고리 레이블 (고정 너비로 좌측 정렬)
          if (label.isNotEmpty)
            SizedBox(
              width: 130, // 110 -> 130으로 증가
              child: Text(label,
                  textAlign: TextAlign.left,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black)),
            ),
          if (label.isNotEmpty) const SizedBox(width: 24), // 16 -> 24로 증가
          // ✅ 값 텍스트 (좌측 정렬 - 줄바꿈 시 자연스럽게 정렬)
          Expanded(
            child: Text(value,
                textAlign: TextAlign.left,
                softWrap: true,
                style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black,
                    fontFamily: 'NotoSansKR')),
          ),
        ],
      ),
    );
  }

  /// ✅ "우리 회사는..." 섹션 전용 - 카테고리 상단, 값 하단 좌측 배치
  Widget _buildVerticalTextItem(String label, String? value) {
    // ✅ 값이 null이거나 공백이면 전체 항목을 미노출
    if (value == null || value.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ✅ 카테고리 레이블 (상단, 좌측 정렬)
          if (label.isNotEmpty)
            Text(label,
                textAlign: TextAlign.left,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black)),
          if (label.isNotEmpty) const SizedBox(height: 8),
          // ✅ 값 텍스트 (하단, 좌측 정렬)
          Text(value,
              textAlign: TextAlign.left,
              softWrap: true,
              style: const TextStyle(
                  fontSize: 14, color: Colors.black, fontFamily: 'NotoSansKR')),
        ],
      ),
    );
  }

  /// ✅ 타이틀을 관통하는 그라데이션 프레임 섹션
  Widget _buildFramedSection({
    required String title,
    required Widget content,
    GlobalKey? sectionKey,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 24.h),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 프레임 박스 (그라데이션 테두리)
          Container(
            width: double.infinity, // ✅ 가로 폭 꽉 차게
            margin: const EdgeInsets.only(top: 12), // 타이틀 높이의 절반
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.grey.shade300,
                  Colors.white,
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.grey.shade300,
                width: 1.0, // ✅ 테두리 굵기 1로 변경
              ),
            ),
            child: Container(
              margin: const EdgeInsets.all(1.0), // ✅ 테두리 두께만큼
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(11),
              ),
              padding: const EdgeInsets.all(16),
              child: content,
            ),
          ),
          // 타이틀 (프레임을 관통)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                key: sectionKey,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// ✅ AI 요약을 파싱하여 아이콘과 함께 표시
  Widget _buildAISummary(String summary, {bool isWhiteText = false}) {
    // ✅ 강점:, ⚠️ 약점:, 💡 추천: 형식 파싱 (번호와 ** 제거)
    final lines = summary.split('\n');
    final List<Widget> widgets = [];

    for (final line in lines) {
      if (line.trim().isEmpty) continue;

      // 번호 제거 (1., 2., 3. 등)
      String cleanedLine = line.replaceAll(RegExp(r'^\s*\d+\.\s*'), '');
      // ** 제거
      cleanedLine = cleanedLine.replaceAll(RegExp(r'\*\*'), '');
      // **:, **: 같은 패턴 제거
      cleanedLine = cleanedLine.replaceAll(RegExp(r'\*+:'), ':');
      // (): 같은 괄호 패턴 제거
      cleanedLine = cleanedLine.replaceAll(RegExp(r'\(\s*\)\s*:?'), '');

      // 강점 파싱 (강점, 적합한 이유, 장점 등)
      // 이모지가 있는 경우와 없는 경우 모두 처리
      if ((cleanedLine.contains('✅') ||
              cleanedLine.startsWith('강점') ||
              cleanedLine.startsWith('적합한 이유') ||
              cleanedLine.startsWith('장점')) &&
          (cleanedLine.contains('강점') ||
              cleanedLine.contains('적합한 이유') ||
              cleanedLine.contains('장점') ||
              cleanedLine.toLowerCase().contains('strength'))) {
        final content = cleanedLine
            .replaceAll(RegExp(r'[✅ ]*(강점|적합한 이유|장점)\s*:?\s*'), '')
            .trim();
        if (content.isNotEmpty) {
          widgets.add(_buildSummaryItem(
            icon: Icons.check_circle,
            iconColor: isWhiteText ? Colors.green.shade300 : Colors.green,
            title: '강점',
            content: content,
            isWhiteText: isWhiteText,
            showIcon: !isWhiteText,
          ));
        }
      }
      // 약점/주의점 파싱 (약점, 주의점, 주의해야할 점, 고려해야할 점 등)
      else if ((cleanedLine.contains('⚠️') ||
              cleanedLine.startsWith('약점') ||
              cleanedLine.startsWith('주의점') ||
              cleanedLine.startsWith('주의해야') ||
              cleanedLine.startsWith('고려해야')) &&
          (cleanedLine.contains('약점') ||
              cleanedLine.contains('주의점') ||
              cleanedLine.contains('주의해야') ||
              cleanedLine.contains('고려해야') ||
              cleanedLine.toLowerCase().contains('weakness') ||
              cleanedLine.toLowerCase().contains('caution'))) {
        final content = cleanedLine
            .replaceAll(
                RegExp(r'[⚠️ ]*(약점|주의점|주의해야\s*할\s*점|고려해야\s*할\s*점)\s*:?\s*'), '')
            .trim();
        if (content.isNotEmpty) {
          widgets.add(_buildSummaryItem(
            icon: Icons.warning_amber_rounded,
            iconColor: isWhiteText ? Colors.orange.shade300 : Colors.orange,
            title: '주의점',
            content: content,
            isWhiteText: isWhiteText,
            showIcon: !isWhiteText,
          ));
        }
      }
      // 추천 파싱 (추천, 최종 추천 의견, 추천 의견 등)
      else if ((cleanedLine.contains('💡') ||
              cleanedLine.startsWith('추천') ||
              cleanedLine.startsWith('최종')) &&
          (cleanedLine.contains('추천') ||
              cleanedLine.toLowerCase().contains('recommend'))) {
        final content = cleanedLine
            .replaceAll(RegExp(r'[💡 ]*(최종\s*)?추천(\s*의견)?\s*:?\s*'), '')
            .trim();
        if (content.isNotEmpty) {
          widgets.add(_buildSummaryItem(
            icon: Icons.lightbulb,
            iconColor: isWhiteText ? Colors.blue.shade300 : Colors.blue,
            title: '추천',
            content: content,
            isWhiteText: isWhiteText,
            showIcon: !isWhiteText,
          ));
        }
      }
      // 기타 텍스트 (이모지나 키워드가 없는 일반 텍스트)
      else if (cleanedLine.trim().isNotEmpty &&
          !cleanedLine.contains('✅') &&
          !cleanedLine.contains('⚠️') &&
          !cleanedLine.contains('💡')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Text(
            cleanedLine,
            style: TextStyle(
              fontSize: 14,
              color: isWhiteText ? Colors.white : Colors.black87,
              fontFamily: 'NotoSansKR',
              shadows: isWhiteText ? [
                Shadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ] : null,
            ),
          ),
        ));
      }
    }

    return widgets.isEmpty
        ? Text(
            summary,
            style: TextStyle(
              fontSize: 14,
              color: isWhiteText ? Colors.white : Colors.black,
              fontFamily: 'NotoSansKR',
              shadows: isWhiteText ? [
                Shadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ] : null,
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: widgets,
          );
  }

  /// ✅ AI 요약 항목 (아이콘 + 제목 + 내용)
  Widget _buildSummaryItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String content,
    bool isWhiteText = false,
    bool showIcon = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showIcon) ...[
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: iconColor,
                    shadows: isWhiteText ? [
                      Shadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ] : null,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  content,
                  style: TextStyle(
                    fontSize: 14,
                    color: isWhiteText ? Colors.white : Colors.black87,
                    height: 1.5,
                    shadows: isWhiteText ? [
                      Shadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ] : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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

  // ✅ 섹션으로 스크롤하는 함수 (화면 중앙에 위치)
  void _scrollToSection(GlobalKey key) {
    final context = key.currentContext;
    if (context == null) return;

    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final position = renderBox.localToGlobal(Offset.zero);
    final sectionTop = position.dy;

    // 화면 높이의 절반을 구해서 섹션이 중앙에 오도록 스크롤
    final screenHeight = MediaQuery.of(this.context).size.height;
    final targetScroll = _scrollController.offset +
        sectionTop -
        (screenHeight / 2) +
        (renderBox.size.height / 2);

    _scrollController.animateTo(
      targetScroll,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  Future<void> cancelApply() async {
    final url = Uri.parse("${AppConfig.apiBaseUrl}/user_apply/apply");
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

  /// ✅ 지원 취소 확인 팝업
  Future<void> _showCancelApplyDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          '지원 취소',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            fontFamily: 'NotoSansKR',
          ),
        ),
        content: const Text(
          '지원을 취소 하겠습니까?',
          style: TextStyle(
            fontSize: 15,
            fontFamily: 'NotoSansKR',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(
              '아니오',
              style: TextStyle(
                color: Colors.grey,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              '확인',
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
        ],
      ),
    );

    if (result == true) {
      await cancelApply();
    }
  }

  // ✅ 스크롤 위치 확인 및 애니메이션 시작
  void _checkScrollPosition() {
    if (_hasAnimated) return; // 이미 애니메이션 실행됨

    final context = _matchScoreKey.currentContext;
    if (context == null) return;

    final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final position = renderBox.localToGlobal(Offset.zero);
    final screenHeight = MediaQuery.of(this.context).size.height;
    
    // 매칭 점수 섹션이 화면 중앙에 오면 애니메이션 시작
    if (position.dy < screenHeight * 0.7 && position.dy > screenHeight * 0.1) {
      _hasAnimated = true;
      _animationController.forward();
      _scrollController.removeListener(_checkScrollPosition); // 리스너 제거
    }
  }

  @override
  void dispose() {
    _newBadgeAnimationController.dispose();
    _animationController.dispose(); // ✅ 애니메이션 컨트롤러 정리
    _ballAnimationController.dispose(); // ✅ 공 애니메이션 컨트롤러 정리
    _scrollController.dispose();
    super.dispose();
  }

  /// ✅ 스켈레톤 UI - 로딩 중 표시
  Widget _buildSkeletonUI() {
    return Stack(
      children: [
        SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 이미지 영역 스켈레톤
              _buildShimmerBox(width: double.infinity, height: 550),
              const SizedBox(height: 16),

              // 탭 네비게이션 스켈레톤
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: List.generate(
                    4,
                    (index) => Expanded(
                      child: Container(
                        height: 40,
                        margin: EdgeInsets.only(right: index < 3 ? 8 : 0),
                        child: _buildShimmerBox(
                            width: double.infinity, height: 40),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 회사정보 섹션 스켈레톤
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // 섹션 타이틀
                    _buildShimmerBox(width: 120, height: 24),
                    const SizedBox(height: 16),
                    // 정보 항목들
                    ...List.generate(
                      5,
                      (index) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            _buildShimmerBox(width: 80, height: 16),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildShimmerBox(
                                  width: double.infinity, height: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // 모집 정보 섹션 스켈레톤
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildShimmerBox(width: 120, height: 24),
                    const SizedBox(height: 16),
                    ...List.generate(
                      4,
                      (index) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            _buildShimmerBox(width: 80, height: 16),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildShimmerBox(
                                  width: double.infinity, height: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // 소개 및 복지 섹션 스켈레톤
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildShimmerBox(width: 120, height: 24),
                    const SizedBox(height: 16),
                    ...List.generate(
                      3,
                      (index) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            _buildShimmerBox(width: 80, height: 16),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildShimmerBox(
                                  width: double.infinity, height: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 100),
            ],
          ),
        ),
        // 하단 고정 버튼 스켈레톤
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(_bottomButtonPadding),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: _buildShimmerBox(
                  width: double.infinity, height: _bottomButtonHeight),
            ),
          ),
        ),
        // ✅ Lottie 로딩 애니메이션 오버레이
        Positioned.fill(
          child: Center(
            child: SizedBox(
              width: 80,
              height: 80,
              child: Lottie.asset(
                'assets/lottie/loading_ui.json',
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// ✅ Shimmer 효과를 가진 스켈레톤 박스
  Widget _buildShimmerBox({required double width, required double height}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: -1.0, end: 2.0),
      duration: const Duration(milliseconds: 1500),
      curve: Curves.easeInOut,
      builder: (context, value, child) {
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              stops: [
                value - 0.3,
                value,
                value + 0.3,
              ].map((e) => e.clamp(0.0, 1.0)).toList(),
              colors: [
                Colors.grey[300]!,
                Colors.grey[200]!,
                Colors.grey[300]!,
              ],
            ),
          ),
        );
      },
      onEnd: () {
        // 애니메이션이 끝나면 재시작 (무한 반복 효과)
        if (mounted) {
          setState(() {});
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: _buildSkeletonUI(),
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
        child: Stack(
          children: [
            // (1) 스크롤 가능한 내용
            SingleChildScrollView(
              controller: _scrollController,
              padding: EdgeInsets.only(
                bottom: _bottomButtonTotalHeight +
                    MediaQuery.of(context).padding.bottom,
              ), // ✅ 하단 버튼 높이 + SafeArea 여백
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ✅ 최상단 이미지 (항상 표시)
                  _buildImageSection(corpImage1),

                  // ✅ 탭 네비게이션
                  _buildTabNavigation(),

                  if (badgeAssets.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: SizedBox(
                        height: 52,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: badgeAssets.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) =>
                              _buildBadge(badgeAssets[idx]),
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),

                  // ✅ 회사정보 섹션
                  _buildFramedSection(
                    title: "회사정보",
                    sectionKey: _companyInfoKey,
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTextItem("회사 이름", companyData?['corpName']),
                        _buildTextItem("주요 서비스", companyData?['category']),
                        //_buildTextItem("대표 이름", companyData?['representativeName']),
                        _buildTextItem(
                            "대표 번호", companyData?['companyPhonenumber']),
                        _buildTextItem("위치", companyData?['corpAdrees']),
                      ],
                    ),
                  ),
                  if (corpImage2 != null && corpImage2.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _buildImageSection(corpImage2),
                    const SizedBox(height: 10),
                  ],

                  // ✅ 모집 정보 섹션
                  _buildFramedSection(
                    title: "모집 정보",
                    sectionKey: _recruitInfoKey,
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTextItem("모집 직종",
                            formatDynamicList(companyData?['corpJobs'])),
                        _buildTextItem("모집 직책",
                            formatDynamicList(companyData?['workposition'])),
                        _buildTextItem("근무 형태",
                            formatDynamicList(companyData?['corpWorkTypes'])),
                        _buildTextItem("근무 위치",
                            formatDynamicList(companyData?['corpLocations'])),
                        _buildTextItem(
                            "급여", companyData?['workPay']?.toString()),
                        _buildTextItem(
                          "경력 무관 여부",
                          companyData?['careerNoPref'],
                        ),
                        _buildTextItem("희망 나이대",
                            formatDynamicList(companyData?['workerAge'])),
                        _buildTextItem("희망 성별",
                            formatDynamicList(companyData?['genderNoPref'])),
                        _buildTextItem(
                            "희망 국적",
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

                  // ✅ 소개 및 복지 섹션
                  _buildFramedSection(
                    title: "소개 및 복지",
                    sectionKey: _introWelfareKey,
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTextItem("규모", companyData?['employee']),
                        _buildTextItem("기업의 작년 매출", companyData?['sales']),
                        //_buildTextItem("본사 위치",formatDynamicList(companyData?['corpLocations'])),
                        _buildTextItem("근무 요일",
                            formatDynamicList(companyData?['workday'])),
                        _buildTextItem("근무 시간",
                            formatDynamicList(companyData?['worktime'])),
                        _buildTextItem("정기 휴무일",
                            formatDynamicList(companyData?['workholiday'])),
                        _buildTextItem("기업 복지",
                            formatDynamicList(companyData?['workbenefits'])),
                        // _buildTextItem("기업 소개", companyData?['corpIntro']), // '우리 회사는...' 섹션과 중복되어 제거
                      ],
                    ),
                  ),
                  if (corpImage4 != null && corpImage4.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _buildImageSection(corpImage4),
                    const SizedBox(height: 10),
                  ],

                  // ✅ 우리 회사는... 섹션
                  _buildFramedSection(
                    title: "우리 회사는...",
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildVerticalTextItem(
                            "우리 회사는 어떤 회사인가요?", companyData?['corpIntro']),
                        _buildVerticalTextItem("우리 회사는 무슨 일을 하는 회사인가요?",
                            companyData?['corpDifferent']),
                        _buildVerticalTextItem(
                            "어떤 방향으로 성장하고 있나요?", companyData?['corpSelfIntro']),
                        _buildVerticalTextItem(
                            "일하기 좋은 환경인가요?", companyData?['corpSelfIntro2']),
                        _buildVerticalTextItem(
                            "어떤 사람을 원하나요?", companyData?['corpSelfIntro3']),
                      ],
                    ),
                  ),
                  if (corpImage5 != null && corpImage5.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _buildImageSection(corpImage5),
                    const SizedBox(height: 10),
                  ],

                  // ✅ 지원자 선호 조건 섹션 (키, 외모 제거)
                  _buildFramedSection(
                    title: "지원자 선호 조건",
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTextItem("흡연 조건", companyData?['corpSmoke']),
                        _buildTextItem("음주 조건", companyData?['corpDrunk']),
                        _buildTextItem("종교 조건", companyData?['corpReligion']),
                        _buildTextItem("선호 특기", companyData?['corpSepcialty']),
                      ],
                    ),
                  ),
                  // ✅ 유리 효과 차트 + 상위 항목 통합
                  Builder(builder: (context) {
                    final Map<String, dynamic> allScores = Map<String, dynamic>.from(
                        widget.matchScore?['detail'] ?? detailScores);
                    
                    // 점수가 있는 항목만 필터링 (null이 아니고 0보다 큰 값만)
                    final validScores = <String, num>{};
                    final excludedItems = <String>[];
                    
                    allScores.forEach((key, value) {
                      if (value != null && value is num && value > 0) {
                        validScores[key] = value;
                      } else {
                        excludedItems.add(_prettyKey(key));
                      }
                    });
                    
                    if (validScores.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    
                    final labels = validScores.keys.map<String>((k) => _prettyKey(k)).toList();
                    final values = validScores.values.map<double>((v) => v.toDouble()).toList();
                    
                    // 상위/하위 항목 계산
                    final Map<String, num> scores = Map<String, num>.from(
                        widget.matchScore?['detail'] ?? detailScores);
                    final top3 = _topN(scores, 3);
                    final bottom2 = _bottomN(scores, 2);
                    
                    return Column(
                      children: [
                        // ✅ 외부 프레임: 가로 전체, 그라데이션 배경 (리퀴드 글래스) - 버튼 영역 끝까지
                        Container(
                          key: _matchScoreKey,
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 0), // 하단 margin 제거하여 버튼 영역까지 채움
                          padding: EdgeInsets.only(
                            top: 24,
                            bottom: _bottomButtonTotalHeight + MediaQuery.of(context).padding.bottom, // 버튼 영역 뒤까지 이어지도록
                            left: 16,
                            right: 16,
                          ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                                colors: [
                                  const Color(0xFF6B46C1), // 어두운 보라색
                                  const Color(0xFF3B82F6), // 진한 파란색
                                  const Color(0xFF1E40AF), // 더 진한 파란색
                                ],
                                stops: const [0.0, 0.5, 1.0],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF3B82F6).withOpacity(0.4),
                                  blurRadius: 40,
                                  spreadRadius: 0,
                                  offset: const Offset(0, 15),
                                ),
                              ],
                            ),
                            child: LayoutBuilder(
                            builder: (context, constraints) {
                              // 프레임 크기 체크 (unbounded 처리)
                              final frameWidth = constraints.maxWidth.isFinite && constraints.maxWidth > 0 
                                  ? constraints.maxWidth 
                                  : 400.0;
                              
                              if (frameWidth <= 0 || !frameWidth.isFinite) {
                                return const SizedBox.shrink();
                              }
                              
                              return ClipRRect(
                                borderRadius: BorderRadius.zero,
                                child: Stack(
                                  clipBehavior: Clip.hardEdge,
                                children: [
                                    // ✅ 3개의 공 (노란색, 초록색, 파란색) - 함께 이동하며 합쳐진 느낌
                                    ...List.generate(3, (index) {
                                      return AnimatedBuilder(
                                        animation: _ballAnimationController,
                                        builder: (context, child) {
                                          // frameHeight 계산 (unbounded인 경우 큰 값 사용)
                                          final frameHeight = constraints.maxHeight.isFinite && constraints.maxHeight > 0
                                              ? constraints.maxHeight
                                              : 2000.0; // unbounded인 경우 큰 값 사용
                                          
                                          // NaN 방지: 유효한 값인지 확인
                                          if (frameWidth <= 0 || frameHeight <= 0 || !frameWidth.isFinite || !frameHeight.isFinite) {
                                            return const SizedBox.shrink();
                                          }
                                        
                                          // Toss 로딩 느낌의 끊김 없는 자연스러운 움직임
                                          final animValue = _ballAnimationController.value;
                                          final t = animValue * 2 * pi * 100.0;
                                          
                                          // X축: 여러 주파수를 조합하여 가로, 대각선 이동
                                          final xWave1 = sin(t * 0.3 + 0.5 + animValue * 10.0) * 0.4;
                                          final xWave2 = cos(t * 0.7 + 1.2 + animValue * 15.0) * 0.3;
                                          final xWave3 = sin(t * 1.1 + 2.1 + animValue * 20.0) * 0.2;
                                          final xWave4 = cos(t * 0.5 + 3.4 + animValue * 25.0) * 0.1;
                                          
                                          // Y축: 다른 주파수로 세로, 대각선 이동
                                          final yWave1 = cos(t * 0.4 + 0.8 + animValue * 12.0) * 0.4;
                                          final yWave2 = sin(t * 0.6 + 1.5 + animValue * 18.0) * 0.3;
                                          final yWave3 = cos(t * 0.9 + 2.8 + animValue * 22.0) * 0.2;
                                          final yWave4 = sin(t * 0.55 + 4.2 + animValue * 28.0) * 0.1;
                                          
                                          // Lissajous 곡선 효과
                                          final lissajousX = sin(t * 0.8 + 0.3 + animValue * 30.0) * 0.15;
                                          final lissajousY = cos(t * 0.8 + 0.3 + animValue * 30.0) * 0.15;
                                          
                                          final xSum = xWave1 + xWave2 + xWave3 + xWave4 + lissajousX;
                                          final ySum = yWave1 + yWave2 + yWave3 + yWave4 + lissajousY;
                                          
                                          final baseX = ((xSum + 1.0) / 2.0).clamp(0.0, 1.0);
                                          final baseY = ((ySum + 1.0) / 2.0).clamp(0.0, 1.0);
                                          
                                          final balls = [
                                            {
                                              'color': const Color(0xFFFFEB3B), // 노란색
                                              'baseSize': 200.0,
                                              'offsetX': -30.0,
                                              'offsetY': -20.0,
                                            },
                                            {
                                              'color': const Color(0xFF4CAF50), // 초록색
                                              'baseSize': 180.0,
                                              'offsetX': 20.0,
                                              'offsetY': -30.0,
                                            },
                                            {
                                              'color': const Color(0xFF2196F3), // 파란색
                                              'baseSize': 160.0,
                                              'offsetX': -10.0,
                                              'offsetY': 25.0,
                                            },
                                          ];
                                          
                                          final ball = balls[index];
                                          final baseSize = ball['baseSize'] as double;
                                          final ballColor = ball['color'] as Color;
                                          final offsetX = ball['offsetX'] as double;
                                          final offsetY = ball['offsetY'] as double;
                                          
                                          final rotationAngle = t * (0.5 + index * 0.3);
                                          final sizePhase = (sin(t * 0.5 + index * (2 * pi / 3)) + 1) / 2;
                                          final currentSizeMultiplier = 0.7 + (sizePhase * 0.6);
                                          final ballSize = baseSize * currentSizeMultiplier;
                                          
                                          final xOffset = (baseX * frameWidth) - (ballSize / 2) + offsetX;
                                          final yOffset = (baseY * frameHeight) - (ballSize / 2) + offsetY;
                                          
                                          final clampedX = xOffset.clamp(0.0, frameWidth - ballSize);
                                          final clampedY = yOffset.clamp(0.0, frameHeight - ballSize);
                                          
                                          return Positioned(
                                            left: clampedX,
                                            top: clampedY,
                                            child: IgnorePointer(
                                              child: Transform.rotate(
                                                angle: rotationAngle,
                                                child: ImageFiltered(
                                                  imageFilter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                                                  child: Container(
                                                    width: ballSize,
                                                    height: ballSize,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      gradient: RadialGradient(
                                                        colors: [
                                                          ballColor.withOpacity(0.9),
                                                          ballColor.withOpacity(0.6),
                                                          ballColor.withOpacity(0.3),
                                                          ballColor.withOpacity(0.0),
                                                        ],
                                                        stops: const [0.0, 0.3, 0.7, 1.0],
                                                      ),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: ballColor.withOpacity(0.5),
                                                          blurRadius: 60,
                                                          spreadRadius: 30,
                                                        ),
                                                        BoxShadow(
                                                          color: ballColor.withOpacity(0.3),
                                                          blurRadius: 100,
                                                          spreadRadius: 50,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    }),
                                  // ✅ 글래스 프레임들 (Column으로 세로 배치)
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      // ✅ 1. 매칭 점수 (글래스 프레임)
                              GlassFrameWithRefraction(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // 매칭 점수 타이틀
                                        _SlideDownText(
                                          animation: _textAnimation,
                                          delay: 0.0,
                                          child: Padding(
                                            padding: const EdgeInsets.only(bottom: 20),
                                            child: Text(
                                              "매칭 점수",
                                              textAlign: TextAlign.left,
                                              style: TextStyle(
                                                fontSize: 26.sp,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                                letterSpacing: 0.5,
                                                shadows: [
                                                  Shadow(
                                                    color: Colors.black.withOpacity(0.3),
                                                    blurRadius: 10,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        // 레이더 차트
                                        SizedBox(
                                          height: 380.h,
                                          child: _FlRadarChart(
                                            labels: labels,
                                            values: values,
                                            animation: _chartAnimation,
                                          ),
                                        ),
                                        const SizedBox(height: 28),
                                        // 상위 항목 Top 3개
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              "상위 항목 Top 3개",
                                              textAlign: TextAlign.left,
                                              style: TextStyle(
                                                fontSize: 17.sp,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                                letterSpacing: 0.3,
                                                shadows: [
                                                  Shadow(
                                                    color: Colors.black.withOpacity(0.3),
                                                    blurRadius: 6,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 14),
                                            Wrap(
                                              alignment: WrapAlignment.start,
                                              spacing: 5,
                                              runSpacing: 10,
                                              children: top3
                                                    .map((e) => ClipRRect(
                                                          borderRadius: BorderRadius.circular(24),
                                                          child: BackdropFilter(
                                                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                                            child: Container(
                                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                                              decoration: BoxDecoration(
                                                                gradient: LinearGradient(
                                                                  begin: Alignment.topLeft,
                                                                  end: Alignment.bottomRight,
                                                                  colors: [
                                                                    Colors.white.withOpacity(0.3),
                                                                    Colors.white.withOpacity(0.15),
                                                                  ],
                                                                ),
                                                                borderRadius: BorderRadius.circular(24),
                                                                border: Border.all(
                                                                  color: Colors.white.withOpacity(0.5),
                                                                  width: 1.5,
                                                                ),
                                                                boxShadow: [
                                                                  BoxShadow(
                                                                    color: Colors.white.withOpacity(0.1),
                                                                    blurRadius: 8,
                                                                    offset: const Offset(0, 2),
                                                                  ),
                                                                ],
                                                              ),
                                                              child: Row(
                                                                mainAxisSize: MainAxisSize.min,
                                                                children: [
                                                                  Text(
                                                                    _prettyKey(e.key),
                                                                    style: TextStyle(
                                                                      color: Colors.white,
                                                                      fontSize: 14.sp,
                                                                      fontWeight: FontWeight.w700,
                                                                      shadows: [
                                                                        Shadow(
                                                                          color: Colors.black.withOpacity(0.3),
                                                                          blurRadius: 3,
                                                                          offset: const Offset(0, 1),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                  const SizedBox(width: 8),
                                                                  Container(
                                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                                    decoration: BoxDecoration(
                                                                      color: Colors.white.withOpacity(0.3),
                                                                      borderRadius: BorderRadius.circular(12),
                                                                    ),
                                                                    child: Text(
                                                                      "${e.value.toInt()}",
                                                                      style: TextStyle(
                                                                        color: Colors.white,
                                                                        fontSize: 13.sp,
                                                                        fontWeight: FontWeight.w700,
                                                                        shadows: [
                                                                          Shadow(
                                                                            color: Colors.black.withOpacity(0.2),
                                                                            blurRadius: 2,
                                                                            offset: const Offset(0, 1),
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ),
                                                        ))
                                                    .toList(),
                                            ),
                                            const SizedBox(height: 20),
                                            // 하위 항목
                                            Text(
                                              "하위 항목",
                                              textAlign: TextAlign.left,
                                              style: TextStyle(
                                                fontSize: 17.sp,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                                letterSpacing: 0.3,
                                                shadows: [
                                                  Shadow(
                                                    color: Colors.black.withOpacity(0.3),
                                                    blurRadius: 6,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 14),
                                            Wrap(
                                              alignment: WrapAlignment.start,
                                              spacing: 10,
                                              runSpacing: 10,
                                              children: bottom2
                                                    .map((e) => ClipRRect(
                                                          borderRadius: BorderRadius.circular(24),
                                                          child: BackdropFilter(
                                                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                                            child: Container(
                                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                                              decoration: BoxDecoration(
                                                                gradient: LinearGradient(
                                                                  begin: Alignment.topLeft,
                                                                  end: Alignment.bottomRight,
                                                                  colors: [
                                                                    Colors.white.withOpacity(0.2),
                                                                    Colors.white.withOpacity(0.1),
                                                                  ],
                                                                ),
                                                                borderRadius: BorderRadius.circular(24),
                                                                border: Border.all(
                                                                  color: Colors.white.withOpacity(0.4),
                                                                  width: 1.5,
                                                                ),
                                                                boxShadow: [
                                                                  BoxShadow(
                                                                    color: Colors.white.withOpacity(0.08),
                                                                    blurRadius: 6,
                                                                    offset: const Offset(0, 2),
                                                                  ),
                                                                ],
                                                              ),
                                                              child: Row(
                                                                mainAxisSize: MainAxisSize.min,
                                                                children: [
                                                                  Text(
                                                                    _prettyKey(e.key),
                                                                    style: TextStyle(
                                                                      color: Colors.white.withOpacity(0.95),
                                                                      fontSize: 14.sp,
                                                                      fontWeight: FontWeight.w700,
                                                                      shadows: [
                                                                        Shadow(
                                                                          color: Colors.black.withOpacity(0.3),
                                                                          blurRadius: 3,
                                                                          offset: const Offset(0, 1),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                  const SizedBox(width: 8),
                                                                  Container(
                                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                                    decoration: BoxDecoration(
                                                                      color: Colors.white.withOpacity(0.25),
                                                                      borderRadius: BorderRadius.circular(12),
                                                                    ),
                                                                    child: Text(
                                                                      "${e.value.toInt()}",
                                                                      style: TextStyle(
                                                                        color: Colors.white.withOpacity(0.95),
                                                                        fontSize: 13.sp,
                                                                        fontWeight: FontWeight.w700,
                                                                        shadows: [
                                                                          Shadow(
                                                                            color: Colors.black.withOpacity(0.2),
                                                                            blurRadius: 2,
                                                                            offset: const Offset(0, 1),
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ),
                                                        ))
                                                    .toList(),
                                            ),
                                            // ✅ 데이터 오기입 관련 텍스트 (하위 항목 밑에 노출)
                                            if (excludedItems.isNotEmpty) ...[
                                              const SizedBox(height: 20),
                                              Padding(
                                                padding: const EdgeInsets.symmetric(horizontal: 0),
                                                child: Text(
                                                  '상대 정보 미기입으로 인한 차트 제외 사항 : ${excludedItems.join(', ')}',
                                                  style: TextStyle(
                                                    fontSize: 12.sp,
                                                    color: Colors.white.withOpacity(0.8),
                                                    fontFamily: 'NotoSansKR',
                                                    shadows: [
                                                      Shadow(
                                                        color: Colors.black.withOpacity(0.3),
                                                        blurRadius: 4,
                                                        offset: const Offset(0, 1),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                              ),
                              const SizedBox(height: 20),
                              // ✅ 2. AI 분석 (글래스 프레임)
                              GlassFrameWithRefraction(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // AI 분석 타이틀
                                        _SlideDownText(
                                          animation: _textAnimation,
                                          delay: 0.1,
                                          child: Padding(
                                            padding: const EdgeInsets.only(bottom: 16),
                                            child: Text(
                                              "AI 분석",
                                              style: TextStyle(
                                                fontSize: 26.sp,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                                letterSpacing: 0.5,
                                                shadows: [
                                                  Shadow(
                                                    color: Colors.black.withOpacity(0.3),
                                                    blurRadius: 10,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        // AI 요약 내용
                                        _buildAISummary(summaryText, isWhiteText: true),
                                      ],
                                    ),
                              ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                            },
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),

            // ✅ 플로팅 뒤로가기 버튼 (좌측 상단)
            Positioned(
              top: 40,
              left: 16,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.3),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),

            // ✅ 하단 고정 버튼 영역 (채팅 + 지원하기)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(_bottomButtonPadding),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      // ✅ 채팅 버튼 (조건 만족 시 활성화)
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isMutualChatReady ? _openChat : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            disabledBackgroundColor: Colors.grey,
                            minimumSize: Size(0, _bottomButtonHeight),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            isMutualChatReady ? "채팅하기" : "채팅 대기",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // ✅ 지원하기/지원 취소 버튼
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isApplied ? _showCancelApplyDialog : applyToFavorite,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                isApplied ? Colors.red : Color(0xFFEAB349),
                            minimumSize: Size(0, _bottomButtonHeight),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            isApplied ? "지원 취소" : "지원하기",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ 탭 네비게이션 빌드
  Widget _buildTabNavigation() {
    return Transform.translate(
      offset: const Offset(0, -30), // 이미지와 겹치도록 위로 30px 이동
      child: Container(
        width: double.infinity,
        height: 70,
        margin: EdgeInsets.zero, // 좌우 여백 제거하여 화면 가득 채움
        padding: const EdgeInsets.symmetric(horizontal: 20), // 내부 패딩만 추가
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 0),
              spreadRadius: 5,
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildTabItem("회사 정보", _companyInfoKey),
            ),
            _buildDivider(),
            Expanded(
              child: _buildTabItem("모집 정보", _recruitInfoKey),
            ),
            _buildDivider(),
            Expanded(
              child: _buildTabItem("회사 소개", _introWelfareKey),
            ),
            _buildDivider(),
            Expanded(
              child: _buildTabItemWithBadge("AI 분석", _matchScoreKey), // ✅ 매칭 점수로 스크롤
            ),
          ],
        ),
      ),
    );
  }

  // ✅ 탭 아이템
  Widget _buildTabItem(String label, GlobalKey key) {
    return GestureDetector(
      onTap: () => _scrollToSection(key),
      child: Container(
        alignment: Alignment.center,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
        ),
      ),
    );
  }

  // ✅ NEW 배지가 있는 탭 아이템
  Widget _buildTabItemWithBadge(String label, GlobalKey key) {
    return GestureDetector(
      onTap: () => _scrollToSection(key),
      child: Container(
        alignment: Alignment.center,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
            Positioned(
              right: -18,
              top: -6,
              child: AnimatedBuilder(
                animation: _newBadgeAnimation,
                builder: (context, child) {
                  return Transform.rotate(
                    angle: _newBadgeAnimation.value * 3.14159 / 180,
                    child: child,
                  );
                },
                child: const Text(
                  'NEW',
                  style: TextStyle(
                    color: Colors.orange,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ 구분선
  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 40,
      color: const Color(0xFFD3D3D3),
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

/// 그림자 없는 카드 (테두리, 그림자 없음)
class SectionCardNoShadow extends StatelessWidget {
  final Widget child;
  const SectionCardNoShadow({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 100),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
          style: const TextStyle(
            color: Colors.black,
            fontSize: 14,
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
                  fontSize: 14,
                  fontWeight: FontWeight.w600)),
          const SizedBox(width: 6),
          Text("${value.toInt()}",
              style: TextStyle(
                  color: subtle ? Colors.black54 : Colors.white70,
                  fontSize: 14)),
        ],
      ),
    );
  }
}

// ✅ fl_chart를 사용한 레이더 차트 위젯
class _FlRadarChart extends StatelessWidget {
  final List<String> labels;
  final List<double> values;
  final Animation<double>? animation;

  const _FlRadarChart({
    required this.labels,
    required this.values,
    this.animation,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation ?? const AlwaysStoppedAnimation(1.0),
      builder: (context, child) {
        final animValue = animation?.value ?? 1.0;
        return LayoutBuilder(
          builder: (context, constraints) {
            final chartSize = Size(constraints.maxWidth, constraints.maxHeight);
            final chartCenter = Offset(chartSize.width / 2, chartSize.height / 2);
            final chartRadius = min(chartSize.width, chartSize.height) / 2 * 0.75;

            return CustomPaint(
              size: chartSize,
              painter: _CustomRadarChartPainter(
                labels: labels,
                values: values,
                center: chartCenter,
                radius: chartRadius,
                animationValue: animValue,
              ),
            );
          },
        );
      },
    );
  }
}

// ✅ 커스텀 레이더 차트 페인터
class _CustomRadarChartPainter extends CustomPainter {
  final List<String> labels;
  final List<double> values;
  final Offset center;
  final double radius;
  final double animationValue;

  _CustomRadarChartPainter({
    required this.labels,
    required this.values,
    required this.center,
    required this.radius,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || labels.isEmpty) return;

    final angle = (2 * pi) / labels.length;

    // ✅ 동심원 그리드
    final gridCirclePaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white.withOpacity(0.4)
      ..strokeWidth = 1.5;

    for (int level = 1; level <= 5; level++) {
      final r = radius * (level / 5);
      canvas.drawCircle(center, r, gridCirclePaint);
    }

    // ✅ 데이터 경로 생성
    final dataPoints = <Offset>[];
    
    final pointCount = values.length;
    final pointAnimationRatio = 0.4;
    final lineAnimationRatio = 0.4;
    final fillAnimationRatio = 0.2;
    
    // 포인트 찍기 단계
    for (int i = 0; i < values.length; i++) {
      final value = (values[i] / 10).clamp(0.0, 1.0);
      final angleOffset = angle * i - pi / 2;
      
      final pointStartTime = (i / pointCount) * pointAnimationRatio;
      final pointEndTime = pointStartTime + (1.0 / pointCount) * pointAnimationRatio;
      final pointProgress = animationValue < pointStartTime 
          ? 0.0 
          : animationValue > pointEndTime 
              ? 1.0 
              : (animationValue - pointStartTime) / (pointEndTime - pointStartTime);
      
      final x = center.dx + radius * value * pointProgress * cos(angleOffset);
      final y = center.dy + radius * value * pointProgress * sin(angleOffset);
      dataPoints.add(Offset(x, y));
    }

    // ✅ 완전한 경로 생성 (모든 포인트 연결)
    final fullPath = Path();
    if (dataPoints.isNotEmpty) {
      fullPath.moveTo(dataPoints[0].dx, dataPoints[0].dy);
      for (int i = 1; i < dataPoints.length; i++) {
        fullPath.lineTo(dataPoints[i].dx, dataPoints[i].dy);
      }
      if (values.length > 2) {
        fullPath.close(); // 첫 포인트로 연결
      }
    }

    // ✅ 선 그리기 (왼쪽에서 오른쪽으로 연필로 긋듯이 1px씩)
    if (animationValue > pointAnimationRatio && fullPath.computeMetrics().isNotEmpty) {
      final lineProgress = ((animationValue - pointAnimationRatio) / lineAnimationRatio).clamp(0.0, 1.0);
      
      // PathMetrics를 사용하여 경로를 따라 일정 거리씩 그어지도록
      final metrics = fullPath.computeMetrics().first;
      final totalLength = metrics.length;
      final animatedLength = totalLength * lineProgress;
      
      // 경로의 시작부터 animatedLength까지 추출
      final animatedPath = Path();
      if (animatedLength > 0) {
        final extractPath = metrics.extractPath(0, animatedLength);
        animatedPath.addPath(extractPath, Offset.zero);
      }
      
      final outlinePaint = Paint()
        ..color = Colors.white.withOpacity(0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(animatedPath, outlinePaint);
    }

    // ✅ RadialGradient 적용
    final lineProgress = animationValue > pointAnimationRatio 
        ? ((animationValue - pointAnimationRatio) / lineAnimationRatio).clamp(0.0, 1.0)
        : 0.0;
    
    final lineCompleteTime = pointAnimationRatio + lineAnimationRatio;
    
    if (lineProgress >= 1.0 && dataPoints.length > 2) {
      double fillProgress = 0.0;
      if (animationValue >= lineCompleteTime) {
        fillProgress = ((animationValue - lineCompleteTime) / fillAnimationRatio).clamp(0.0, 1.0);
      }
      
      final effectiveFillProgress = fillProgress > 0 ? fillProgress : 1.0;
      
      if (effectiveFillProgress > 0) {
        final gradient = RadialGradient(
          center: Alignment.center,
          radius: 1.0,
          colors: [
            const Color(0xFF60A5FA).withOpacity(0.5 * effectiveFillProgress),
            const Color(0xFF93C5FD).withOpacity(0.4 * effectiveFillProgress),
            const Color(0xFFBFDBFE).withOpacity(0.3 * effectiveFillProgress),
          ],
          stops: const [0.0, 0.5, 1.0],
        );

        final fillPaint = Paint()
          ..shader = gradient.createShader(
            Rect.fromCircle(center: center, radius: radius),
          )
          ..style = PaintingStyle.fill;

        final closedPath = Path();
        closedPath.moveTo(dataPoints[0].dx, dataPoints[0].dy);
        for (int i = 1; i < dataPoints.length; i++) {
          closedPath.lineTo(dataPoints[i].dx, dataPoints[i].dy);
        }
        if (values.length > 2) {
          closedPath.close();
        }
        
        canvas.drawPath(closedPath, fillPaint);
      }
    }

    // ✅ 레이블 표시
    for (int i = 0; i < labels.length; i++) {
      final labelAngle = angle * i - pi / 2;
      final labelDistance = radius + 35;
      final textX = center.dx + labelDistance * cos(labelAngle);
      final textY = center.dy + labelDistance * sin(labelAngle);

      final textPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            color: Colors.white,
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
            letterSpacing: 0.3,
            shadows: [
              Shadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
              Shadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(textX - textPainter.width / 2, textY - textPainter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CustomRadarChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.labels != labels ||
        oldDelegate.center != center ||
        oldDelegate.radius != radius ||
        oldDelegate.animationValue != animationValue;
  }
}

/// ✅ 빛 굴절 효과가 있는 글래스 프레임 위젯
class GlassFrameWithRefraction extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const GlassFrameWithRefraction({
    Key? key,
    required this.child,
    this.padding,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          // ✅ 배경 확대 효과
          Positioned.fill(
            child: Transform.scale(
              scale: 1.05,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.topLeft,
                      radius: 1.5,
                      colors: [
                        Colors.white.withOpacity(0.1),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // ✅ 빛 굴절 효과
          Positioned.fill(
            child: CustomPaint(
              painter: _RefractionPainter(),
            ),
          ),
          // ✅ 메인 글래스 효과
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              width: double.infinity,
              padding: padding ?? const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.25),
                    Colors.white.withOpacity(0.1),
                    Colors.white.withOpacity(0.05),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withOpacity(0.4),
                  width: 2,
                ),
              ),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// ✅ 빛 굴절 페인터
class _RefractionPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.transparent,
          const Color(0xFF9C27B0).withOpacity(0.15),
          const Color(0xFF2196F3).withOpacity(0.2),
          const Color(0xFF00BCD4).withOpacity(0.15),
          Colors.transparent,
        ],
        stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
      ).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      )
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, size.height * 0.3)
      ..quadraticBezierTo(
        size.width * 0.3,
        size.height * 0.1,
        size.width * 0.7,
        size.height * 0.4,
      )
      ..quadraticBezierTo(
        size.width * 0.9,
        size.height * 0.6,
        size.width,
        size.height * 0.7,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, paint);

    final highlightPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.topLeft,
        radius: 0.8,
        colors: [
          Colors.white.withOpacity(0.3),
          Colors.white.withOpacity(0.1),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      )
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, highlightPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// ✅ 위에서 아래로 나타나는 텍스트 애니메이션 위젯
class _SlideDownText extends StatelessWidget {
  final Widget child;
  final Animation<double> animation;
  final double delay;

  const _SlideDownText({
    required this.child,
    required this.animation,
    this.delay = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final animValue = (animation.value - delay).clamp(0.0, 1.0) / (1.0 - delay);
        if (animValue <= 0) {
          return const SizedBox.shrink();
        }
        return Transform.translate(
          offset: Offset(0, 30 * (1 - animValue)),
          child: Opacity(
            opacity: animValue,
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// ✔ 상단 고정 바
