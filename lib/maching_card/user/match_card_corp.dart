//기업 로그인 > 유저 카드
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../components/top_navigation_bar_nomal_form.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart'; // ML Kit for Face
import '../../function/face.dart'; // face.dart 파일 (관상 로직) import
import 'package:path_provider/path_provider.dart'; // 임시 디렉토리
import 'package:flutter_svg/flutter_svg.dart'; // ⬅️ 배지 SVG 렌더링용
import 'package:video_player/video_player.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import '../../components/watermarked_image.dart';
import '../../comunity/chat_detail_page.dart'; // ✅ 채팅 상세 페이지 import (경로 맞게 조정)
import 'package:trustjob/utils/summary_cache.dart'; // ⬅️ 추가
import '../../widgets/safe_network_image.dart';
import 'package:url_launcher/url_launcher.dart'; // ✅ 포트폴리오 다운로드용
import '../../portfolio_viewer_page.dart'; // ✅ 포트폴리오 뷰어
import 'package:flutter_screenutil/flutter_screenutil.dart';

class MatchUserCardFromCorp extends StatefulWidget {
  final Map<String, dynamic> userData;
  final Map<String, dynamic> matchScore;
  final String userId; // ✔ 유저 ID
  final List<Map<String, dynamic>> allUsers; // ✔ 스와이프용
  final int currentIndex;
  final String? corpShortformUrl;
  final String corpId;
  final ValueChanged<bool> onLike;
  final bool isLiked;
  final String summaryText;
  final Map<String, dynamic> item;
  final String adType; // 'A'~'F'
  final String viewerId;

  const MatchUserCardFromCorp({
    Key? key,
    required this.userData,
    required this.matchScore,
    required this.userId,
    required this.corpId,
    required this.allUsers,
    required this.currentIndex,
    required this.onLike,
    this.isLiked = false,
    required this.summaryText,
    required this.item,
    this.corpShortformUrl,
    required this.adType,
    required this.viewerId,
  }) : super(key: key);

  @override
  State<MatchUserCardFromCorp> createState() => _MatchUserCardFromCorpState();
}

class _MatchUserCardFromCorpState extends State<MatchUserCardFromCorp>
    with SingleTickerProviderStateMixin {
  String summaryText = "AI 요약 로딩 중...";
  Map<String, dynamic>? userData; // 서버에서 받아온 전체 유저 정보
  Map<String, dynamic>? matchScore; // 디테일 스코어
  bool isLiked = false;
  List<String> badgeAssets = [];
  late Map<String, dynamic> _user; // 반드시 초기화
  late Map<String, dynamic> _score; // 반드시 초기화
  VideoPlayerController? _videoController;
  late Future<void> _initializeVideo;
  late VideoPlayerController _controller;
  bool _isVideoReady = false;
  String? _loggedForUserId; // ✅ 같은 유저에 대해 중복 증가 방지
  String? _inFlightForUserId; // ✅ 현재 POST 진행 중인 유저 ID (레이스 방지)

  // (A) 관상 점수/코멘트를 담을 변수
  int? faceScore;
  String? faceComment;
  String? faceDetailAnalysis; // 상세 분석 결과
  Map<String, int>? faceDetailScores; // 항목별 점수
  bool _isLoading = true;

  bool hasUserApplied = false; // ✅ 유저가 이 기업에 지원했는가
  bool isMutualChatReady = false; // ✅ 쌍방 매칭 여부(기업찜 + 유저지원)
  late final String _cacheKey;
  bool _summaryRequested = false; // ✅ AI 요약 중복 호출 방지
  bool hasPortfolio = false; // ✅ 유저가 포트폴리오를 등록했는가
  String? portfolioUrl; // ✅ 포트폴리오 파일 URL

  // ✅ 하단 고정 버튼 높이
  static const double _bottomButtonHeight = 56.0;
  static const double _bottomButtonPadding = 16.0;
  static const double _bottomButtonTotalHeight =
      _bottomButtonHeight + (_bottomButtonPadding * 2);

  // ✅ 섹션 스크롤 제어용
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _basicInfoKey = GlobalKey();
  final GlobalKey _jobPreferenceKey = GlobalKey();
  final GlobalKey _introKey = GlobalKey();
  final GlobalKey _educationKey = GlobalKey();
  final GlobalKey _careerKey = GlobalKey(); // ✅ 경력 키 추가
  final GlobalKey _aiAnalysisKey = GlobalKey();

  // ✅ NEW 배지 애니메이션용
  late AnimationController _newBadgeAnimationController;
  late Animation<double> _newBadgeAnimation;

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

    summaryText = widget.summaryText;
    isLiked = widget.userData['isLiked'] ?? widget.isLiked;
    _user = widget.userData ?? {};
    _score = widget.matchScore ?? {};

    // ✅ age 없으면 birthdate로 계산
    if (_user['age'] == null && _user['birthdate'] != null) {
      _user['age'] = _calcAge(_user['birthdate']);
    }

    _logProfileViewOnce(); // ✅ 최초 진입 시 1회 증가

    // ① 캐시 키 구성 (날짜 기반 - 매일 자동 갱신)
    final today = DateTime.now().toLocal();
    final dateKey =
        '${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}';
    _cacheKey = "corp:${widget.corpId}:user:${widget.userId}:$dateKey";

    // ② 캐시 확인
    final cached = SummaryCache().fetch(_cacheKey);
    debugPrint('[CACHE-GET] key=$_cacheKey hit=${cached != null}');
    if (cached != null && cached.isNotEmpty) {
      summaryText = cached;
    }

    // ✅ 포트폴리오 정보 초기화
    hasPortfolio = _user['hasPort'] == true;
    portfolioUrl = _user['portfolioUrl'] ?? _user['portfolio_url'];
    badgeAssets = _determineBadges(_user);

    // ✅ 모든 데이터 로드
    _loadAllData();

    // 🎥 숏폼 초기화
    if (widget.corpShortformUrl?.isNotEmpty ?? false) {
      _controller = VideoPlayerController.network(
        widget.corpShortformUrl!,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      )
        ..setLooping(true)
        ..initialize().then((_) {
          if (mounted) {
            setState(() {
              _isVideoReady = true;
            });
            _controller.play();
          }
        });
    }
  }

  @override
  void didUpdateWidget(covariant MatchUserCardFromCorp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _loggedForUserId = null; // 다른 유저로 바뀌면 다시 허용
      _logProfileViewOnce(); // 변경된 유저에 대해 1회 증가
    }
  }

  Future<void> _logProfileViewOnce() async {
    final uid = '${widget.userId}';
    // 1) 이미 성공적으로 기록된 유저면 스킵
    if (_loggedForUserId == uid) return;
    // 2) 이미 이 유저에 대한 POST가 진행 중이라면 스킵 (레이스 방지)
    if (_inFlightForUserId == uid) return;

    // 3) 진행 중 플래그를 먼저 세팅 → 겹치는 두 번째 호출 차단
    _inFlightForUserId = uid;
    try {
      final res = await http.post(
        Uri.parse('https://api.itlab.io.kr/InquireUser/view'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': widget.userId}),
      );
      debugPrint('[VIEW] user=$uid status=${res.statusCode} body=${res.body}');
      if (res.statusCode == 200) {
        // 성공한 경우에만 영구 가드 세팅
        _loggedForUserId = uid;
      } else {
        // 실패 시에는 다음 진입에 재시도 가능하도록 in-flight 해제
        _inFlightForUserId = null;
      }
    } catch (e) {
      debugPrint('[VIEW][ERR] $e');
      // 예외 시에도 재시도 가능하도록 in-flight 해제
      _inFlightForUserId = null;
    }
  }

  @override
  void dispose() {
    _newBadgeAnimationController.dispose();
    _scrollController.dispose();
    // ✅ 숏폼 비디오 컨트롤러 정리
    if (_isVideoReady) {
      _controller.pause();
      _controller.dispose();
    }
    _videoController?.dispose();
    super.dispose();
  }

  int? _calcAge(dynamic birth) {
    if (birth is! String || birth.isEmpty) return null;
    final bd = DateTime.tryParse(birth);
    if (bd == null) return null;
    final now = DateTime.now();
    int age = now.year - bd.year;
    if (now.month < bd.month || (now.month == bd.month && now.day < bd.day)) {
      age--;
    }
    return age;
  }

  /// ✅ 모든 필수 데이터를 로드
  Future<void> _loadAllData() async {
    try {
      // ✅ 1단계: 서버에서 유저 데이터 먼저 가져오기 (필수)
      if (_user.isEmpty || _score.isEmpty) {
        await _fetchDetailFromServer();
      }

      // ✅ 2단계: 데이터 로드 완료 후 병렬 작업 실행
      await Future.wait([
        _analyzeFace(),       // 관상 분석 (이미지 URL 필요)
        _checkUserApplied(),  // 유저가 기업에 지원했는지 확인
        _checkLikedStatus(),  // ✅ 기업이 유저를 찜했는지 확인
      ]);

      // AI 요약 로드 (캐시 MISS인 경우만)
      final cached = SummaryCache().fetch(_cacheKey);
      if (cached == null || cached.isEmpty) {
        await _fetchSummaryText();
      }

      // ✅ 모든 데이터 로드 완료 후 채팅 상태 재계산 및 화면 표시
      if (mounted) {
        setState(() {
          isMutualChatReady = hasUserApplied && isLiked;
          debugPrint('[CHAT-READY] hasUserApplied=$hasUserApplied, isLiked=$isLiked, isMutualChatReady=$isMutualChatReady');
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('[LOAD-ERROR] $e');
      if (mounted) {
        setState(() {
          _isLoading = false; // 에러 시에도 화면 표시
        });
      }
    }
  }

  List<String> _toStringList(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) {
      return raw
          .where((e) => e != null)
          .map((e) => e.toString())
          .where((s) => s.trim().isNotEmpty)
          .toList();
    }
    if (raw is String) {
      final s = raw.trim();
      if (s.isEmpty) return const [];
      // ["A","B"] / {"a":"A","b":"B"} 같은 JSON 문자열 처리
      if (s.startsWith('[') || s.startsWith('{')) {
        try {
          final decoded = jsonDecode(s);
          if (decoded is List) {
            return decoded
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList();
          }
          if (decoded is Map) {
            return decoded.values
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList();
          }
        } catch (_) {/* fallthrough */}
      }
      // 일반 문자열: 콤마/슬래시/여러 공백 기준 분리
      return s
          .split(RegExp(r'[,/]| {2,}|\t'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    // number/bool 등은 문자열로 1개 항목 취급
    return [raw.toString()];
  }

  Future<void> _fetchDetailFromServer() async {
    final url = Uri.parse(
        "https://api.itlab.io.kr/matching_corp_user/company?corpId=${widget.corpId}");
    final res = await http.get(url);
    if (res.statusCode == 200) {
      final list = jsonDecode(res.body) as List;
      final found = list.firstWhere(
          (e) => e['userId'].toString() == widget.userId,
          orElse: () => null);
      if (found != null) {
        // (A) age 없으면 birthdate 로 계산
        if (found['age'] == null && found['birthdate'] != null) {
          found['age'] = _calcAge(found['birthdate']);
        }
        if (mounted) {
          setState(() {
            _user = found;
            _score = found['matchScore'] ?? {};
            isLiked = found['isLiked'] ?? false;
            badgeAssets = _determineBadges(_user);
            // ✅ _isLoading은 _loadAllData()에서 관리
            // ✅ 포트폴리오 정보 갱신
            hasPortfolio = found['hasPort'] == true;
            portfolioUrl = found['portfolioUrl'] ?? found['portfolio_url'];
          });
        }
      }
    }
  }

  /// (B) 첫 번째 이미지(userImage1)를 다운로드하여 얼굴 분석 + 관상 점수 계산
  Future<void> _analyzeFace() async {
    try {
      // ✅ _user에서 이미지 URL 가져오기 (서버에서 로드된 데이터 우선)
      final imageUrl = _user['userImage1'] ?? widget.userData['userImage1'];
      debugPrint("[FACE] imageUrl: $imageUrl");
      if (imageUrl == null || imageUrl.toString().isEmpty) {
        // 이미지가 없으면 분석 중단
        debugPrint("[FACE] 이미지가 없어서 관상 분석을 건너뜁니다.");
        return;
      }

      // 1) 이미지 다운로드 -> 임시 파일로 저장
      // Pre-signed URL은 헤더 없이 요청해야 서명 검증 통과
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode != 200) {
        print("[ERROR] 이미지 다운로드 실패: ${response.statusCode}");
        print("[ERROR] URL: $imageUrl");
        print("[ERROR] 관상 분석을 건너뜁니다.");
        return;
      }
      final bytes = response.bodyBytes;
      final tempDir = await getTemporaryDirectory();
      final filePath = '${tempDir.path}/temp_face_image.jpg';
      final file = File(filePath);
      await file.writeAsBytes(bytes);

      // 2) FaceDetector 생성
      final options = FaceDetectorOptions(
        enableContours: true, // 입술/눈 윤곽 등
        enableLandmarks: true, // 코 위치 등
      );
      final faceDetector = FaceDetector(options: options);

      // 3) 이미지 분석
      final inputImage = InputImage.fromFile(file);
      final faces = await faceDetector.processImage(inputImage);

      if (faces.isEmpty) {
        print("[INFO] 얼굴 감지 안됨");
        setState(() {
          faceScore = null;
          faceComment = "관상을 파악 할 수 없습니다.";
          faceDetailAnalysis = null;
          faceDetailScores = null;
        });
      } else {
        final face = faces.first;
        // face.dart의 calculateFortuneScore() 사용
        final result = calculateFortuneScore(face);

        setState(() {
          faceScore = result['totalScore'] as int?;
          faceComment = result['comment'] as String?;
          faceDetailAnalysis = result['detailAnalysis'] as String?;
          faceDetailScores = {
            '눈': result['eyesScore'] as int? ?? 0,
            '얼굴형': result['faceShapeScore'] as int? ?? 0,
            '입술': result['lipsScore'] as int? ?? 0,
            '코': result['noseScore'] as int? ?? 0,
            '대칭성': result['symmetryScore'] as int? ?? 0,
            '이마': result['foreheadScore'] as int? ?? 0,
            '인상': result['impressionScore'] as int? ?? 0,
          };
        });
      }
      // 분석 완료 후...
      try {
        if (file.existsSync()) {
          file.deleteSync();
        }
      } catch (e) {
        print("임시 파일 삭제 실패: $e");
      }

      faceDetector.close();
    } catch (e) {
      print("[ERROR] 얼굴 분석 오류: $e");
    }
  }

  /// (프로필 페이지와 동일) – careerCount / hasGrad / hasCert / hasPort 키 사용
  List<String> _determineBadges(Map<String, dynamic> b) {
    final int cnt = (b['careerCount'] ?? 0) as int;
    // 1) 서버에서 내려오는 user_files (image/shortform 통합)
    final List<dynamic> userFilesInfo =
        (b['user_files'] ?? []) as List<dynamic>;

    int imageCount =
        userFilesInfo.where((f) => f['file_type'] == 'image').length;
    bool hasShortform = (b['has_shortform'] == true) ||
        userFilesInfo.any((f) => f['file_type'] == 'shortform');

    // ── 2) Fallback: userImage1~3 필드 / corpShortformUrl ──
    if (imageCount == 0) {
      final imgKeys = ['userImage1', 'userImage2', 'userImage3'];
      imageCount =
          imgKeys.where((k) => (b[k]?.toString().isNotEmpty ?? false)).length;
    }
    if (!hasShortform) {
      hasShortform = (b['shortform_url']?.toString().isNotEmpty ?? false) ||
          (widget.corpShortformUrl?.isNotEmpty ?? false);
    }

    final careerBadge = [
      'assets/badges/newbi.svg', // 0
      'assets/badges/career1.svg', // 1
      'assets/badges/career2.svg', // 2
      'assets/badges/career3.svg', // 3+
    ][cnt.clamp(0, 3)];

    final List<String> result = [careerBadge];
    if (b['hasGrad'] == true) result.add('assets/badges/tax.svg');
    if (b['hasCert'] == true) result.add('assets/badges/employment.svg');
    if (b['hasPort'] == true) result.add('assets/badges/portfolio.svg');
    // 📷 업로드 이미지 갯수 배지 (0 = 없음)
    final photoBadge = [
      null, // 0장
      'assets/badges/photo1.svg', // 1장
      'assets/badges/photo2.svg', // 2장
      'assets/badges/photo3.svg', // 3장 이상
      'assets/badges/photo4.svg', // 3장 이상
      'assets/badges/photo5.svg', // 3장 이상
    ][imageCount.clamp(0, 3)];
    if (photoBadge != null) result.add(photoBadge);

    // 🎞 숏폼 등록 배지
    if (hasShortform) result.add('assets/badges/shortform.svg');

    // ─── 추가 정보 1 / 2 배지 ───
    final kwRaw = b['user_keywords'] ?? {};
    final Map<String, dynamic> kw =
        kwRaw is Map ? Map<String, dynamic>.from(kwRaw) : <String, dynamic>{};
    final bool hasAddInfo1 = ['smoke', 'drunk', 'religion', 'specialty']
        .any((k) => kw[k] != null && kw[k].toString().isNotEmpty);
    final bool hasAddInfo2 = ['height', 'body', 'face']
        .any((k) => kw[k] != null && kw[k].toString().isNotEmpty);

    if (hasAddInfo1) result.add('assets/badges/addinfo1.svg');
    if (hasAddInfo2) result.add('assets/badges/addinfo2.svg');

    return result.take(8).toList();
  }

  Widget _buildBadge(String path, {required double size}) =>
      path.toLowerCase().endsWith('.svg')
          ? SvgPicture.asset(path, width: size, height: size)
          : Image.asset(path, width: size, height: size);

  Future<void> _fetchSummaryText() async {
    if (_summaryRequested) return; // ✅ 중복 호출 방지
    _summaryRequested = true;

    final userIntro = widget.userData['userIntro'] ?? "";
    final userIntro2 = widget.userData['userIntro2'] ?? "";
    final userIntro3 = widget.userData['userIntro3'] ?? "";
    final userPeriod = widget.userData['userPeriod'] ?? "";
    final userDate = widget.userData['userDate'] ?? "";
    final userPay = widget.userData['userPay'] ?? "";
    final userExp = (widget.userData['userExp'] is List)
        ? (widget.userData['userExp'] as List).join(', ')
        : widget.userData['userExp']?.toString() ?? "";
    final userMbti =
        widget.userData['userMbti'] ?? widget.userData['mbti'] ?? "";
    final userAppeal = (widget.userData['userAppeal'] is List)
        ? (widget.userData['userAppeal'] as List).join(', ')
        : widget.userData['userAppeal']?.toString() ?? "";
    final userJobs = (widget.userData['userJobs'] is List)
        ? (widget.userData['userJobs'] as List).join(', ')
        : widget.userData['userJobs']?.toString() ?? "";
    final userWorkTypes = (widget.userData['userWorkTypes'] is List)
        ? (widget.userData['userWorkTypes'] as List).join(', ')
        : widget.userData['userWorkTypes']?.toString() ?? "";

    // ✅ 매칭 점수 정보
    final matchScoreDetail = widget.matchScore['detail'] ?? {};
    final matchScoreTotal = widget.matchScore['total'] ?? 0;

    // ✅ 기업 정보 (역으로 조회 필요 시 item에서)
    final corpName = widget.item['corpName'] ?? "";
    final corpJobs = (widget.item['corpJobs'] is List)
        ? (widget.item['corpJobs'] as List).join(', ')
        : widget.item['corpJobs']?.toString() ?? "";
    final corpWorkTypes = (widget.item['corpWorkTypes'] is List)
        ? (widget.item['corpWorkTypes'] as List).join(', ')
        : widget.item['corpWorkTypes']?.toString() ?? "";
    final corpLocations = (widget.item['corpLocations'] is List)
        ? (widget.item['corpLocations'] as List).join(', ')
        : widget.item['corpLocations']?.toString() ?? "";
    final corpSalary = widget.item['workPay']?.toString() ??
        widget.item['corpSalary']?.toString() ??
        "";

    try {
      debugPrint('[AI-REQ] key=$_cacheKey');
      final response = await http.post(
        Uri.parse("https://api.itlab.io.kr/ai/summarize"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          // === 유저 정보 ===
          "userExp": userExp,
          "userMbti": userMbti,
          "userAppeal": userAppeal,
          "userIntro": userIntro,
          "userIntro2": userIntro2,
          "userIntro3": userIntro3,
          "userJobs": userJobs,
          "userWorkTypes": userWorkTypes,
          "userPeriod": userPeriod,
          "userDate": userDate,
          "userPay": userPay,
          "region": widget.userData['address'] ?? "",
          "age": _calcAge(widget.userData['birthdate']),
          "hasGrad": widget.userData['hasGrad'] ?? false,
          "hasCert": widget.userData['hasCert'] ?? false,
          "hasPort": widget.userData['hasPort'] ?? false,
          "hasCareer": (widget.userData['careerCount'] ?? 0) > 0,

          // === 기업 정보 (컨텍스트) ===
          "corpName": corpName,
          "corpJobs": corpJobs,
          "corpWorkTypes": corpWorkTypes,
          "corpLocations": corpLocations,
          "corpSalary": corpSalary,

          // === 매칭 점수 ===
          "matchScore": matchScoreTotal,
          "matchScoreDetail": matchScoreDetail,

          // === 요약 타입 ===
          "summaryType": "corp_view_user", // 기업이 유저를 보는 관점
        }),
      );
      if (!mounted) return;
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
      final today = DateTime.now().toLocal();
      final dateKey =
          '${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}';
      final finalKey = "corp:${widget.corpId}:user:${widget.userId}:$dateKey";

      setState(() => summaryText = summary);
      debugPrint('[AI-RES] key=$finalKey len=${summary.length}');
      SummaryCache().set(finalKey, summary);
    } catch (e) {
      debugPrint('[AI-ERR] $_cacheKey msg=$e');
      if (mounted) setState(() => summaryText = "AI 요약 에러: $e");
    }
  }

  Future<void> _checkUserApplied() async {
    try {
      final userId = widget.userData['userId']?.toString();
      final corpId = widget.corpId;
      if (userId == null || userId.isEmpty) return;
      final url = Uri.parse(
          "https://api.itlab.io.kr/user_apply/check?user_id=$userId&corp_id=$corpId");
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          hasUserApplied = data['applied'] ?? false;
          isMutualChatReady = hasUserApplied && isLiked;
        });
      }
    } catch (e) {
      debugPrint("유저 지원 여부 조회 에러: $e");
    }
  }

  /// ✅ 기업이 유저를 찜했는지 서버에서 확인
  Future<void> _checkLikedStatus() async {
    try {
      final userId = widget.userData['userId']?.toString() ?? widget.userId;
      final corpId = widget.corpId;
      if (userId.isEmpty || corpId.isEmpty) return;

      final url = Uri.parse(
          "https://api.itlab.io.kr/favorites_corp/corp?corp_id=$corpId");
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        final list = (data['favorites_corp'] as List?) ?? [];
        final liked = list.any((e) =>
            (e['user_id']?.toString() ?? e['userId']?.toString()) == userId);
        if (mounted) {
          setState(() {
            isLiked = liked;
            isMutualChatReady = hasUserApplied && isLiked;
          });
        }
        debugPrint('[LIKE-CHECK] corpId=$corpId, userId=$userId, isLiked=$liked');
      }
    } catch (e) {
      debugPrint("찜 상태 확인 에러: $e");
    }
  }

  /// ✅ AI 요약 파싱 함수 - 마크다운 ** 제거하고 아이콘으로 표시
  Widget _buildAISummary(String summary) {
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
            iconColor: Colors.green,
            title: '강점',
            content: content,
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
            iconColor: Colors.orange,
            title: '주의점',
            content: content,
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
            iconColor: Colors.blue,
            title: '추천',
            content: content,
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
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black87,
              fontFamily: 'NotoSansKR',
            ),
          ),
        ));
      }
    }

    // 파싱 실패 시 원본 텍스트 표시
    if (widgets.isEmpty) {
      return Text(
        summary,
        style: const TextStyle(
          fontSize: 14,
          color: Colors.black,
          fontFamily: 'NotoSansKR',
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  /// ✅ 요약 항목 위젯 빌더
  Widget _buildSummaryItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String content,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(width: 12),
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
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  content,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black87,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openChat() {
    final userId = widget.userData['userId']?.toString() ?? '';
    if (userId.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatDetailPage(
          userId: userId,
          corpId: widget.corpId.toString(),
          currentUserType: 'corp', // ✅ 기업 관점
        ),
      ),
    );
  }

  /// ✅ 포트폴리오 뷰어 열기 함수
  void _openPortfolioViewer() {
    if (!hasPortfolio) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('포트폴리오가 등록되지 않았습니다.')),
      );
      return;
    }

    // 백엔드 프록시 API 사용
    final portfolioApiUrl =
        'https://api.itlab.io.kr/portfolio/download/${widget.userId}';

    debugPrint('[PORTFOLIO] Opening viewer for userId=${widget.userId}');
    debugPrint('[PORTFOLIO] API URL: $portfolioApiUrl');

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PortfolioViewerPage(
          userId: widget.userId.toString(),
          userName: '구직자 ${widget.userId}', // ✅ "구직자 {userId}" 형태로 표시
        ),
      ),
    );
  }

  Future<void> _toggleLike() async {
    // ✅ 찜 취소 시 확인 팝업 표시
    if (isLiked) {
      final result = await _showCancelLikeDialog();
      if (result != true) return;
    }

    final userId = widget.userData['userId']?.toString();
    final corpId = widget.corpId;
    if (userId == null || userId.isEmpty) return;

    final url = Uri.parse("https://api.itlab.io.kr/favorites_corp");

    try {
      final response = await (isLiked
          ? http.delete(url,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'user_id': userId, 'corp_id': corpId}))
          : http.post(url,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'user_id': userId, 'corp_id': corpId})));

      if (response.statusCode == 200) {
        setState(() {
          isLiked = !isLiked;
          isMutualChatReady = hasUserApplied && isLiked;
        });
        widget.onLike(isLiked); // 🔹 부모에 상태 전달
        // 찜 직후에도 상대(유저) 지원 여부 재확인 가능(실시간 반영)
        await _checkUserApplied();
      } else {
        print('찜 ${isLiked ? '취소' : '등록'} 실패: ${response.body}');
      }
    } catch (e) {
      print('찜 요청 에러: $e');
    }
  }

  /// ✅ 찜 취소 확인 팝업
  Future<bool?> _showCancelLikeDialog() async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          '찜 취소',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            fontFamily: 'NotoSansKR',
          ),
        ),
        content: const Text(
          '찜을 취소 하겠습니까?',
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

              // 기본 정보 섹션 스켈레톤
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

              // 희망 구직 섹션 스켈레톤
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
        if (mounted) {
          setState(() {});
        }
      },
    );
  }

  /// 숏폼 뷰어 위젯
  Widget _buildShortform() {
    if (_videoController == null) return const SizedBox();

    return FutureBuilder(
      future: _initializeVideo,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Center(
            child: SizedBox(
              width: 60,
              height: 60,
              child: Lottie.asset(
                'assets/lottie/loading_ui.json',
                fit: BoxFit.contain,
              ),
            ),
          ); // 로딩 표시
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "숏폼",
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR'),
            ),
            const SizedBox(height: 8),
            AspectRatio(
              aspectRatio: _videoController!.value.aspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: VideoPlayer(_videoController!),
              ),
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    String genderToString(dynamic value) {
      if (value == 1) return '남성';
      if (value == 2) return '여성';
      return '선택 안함'; // 또는 '-'
    }

    String nationalityToString(dynamic value) {
      if (value == null) return '-';
      final val = value.toString();
      if (val == '0' || val.isEmpty) return '-';
      if (val == '1' || val == '내국인') return '내국인';
      if (val == '2' || val == '외국인') return '외국인';
      return val; // 이미 문자열인 경우 그대로 반환
    }

    String formatAddressToDistrict(String? address) {
      if (address == null || address.isEmpty) return '-';

      // 주소를 공백으로 분리
      final parts = address.trim().split(' ');
      if (parts.isEmpty) return '-';

      String cityPart = '';
      String districtPart = '';

      // 첫 번째 부분 (시/도)
      if (parts.isNotEmpty) {
        final first = parts[0];
        // "서울특별시" -> "서울", "경기도" -> "경기", "부산광역시" -> "부산"
        cityPart = first
            .replaceAll('특별시', '')
            .replaceAll('광역시', '')
            .replaceAll('도', '');
      }

      // 두 번째 부분부터 "구"가 포함된 부분 찾기
      for (int i = 1; i < parts.length; i++) {
        if (parts[i].contains('구')) {
          districtPart = parts[i];
          break;
        }
      }

      // 결과 조합
      if (cityPart.isNotEmpty && districtPart.isNotEmpty) {
        return '$cityPart $districtPart 거주';
      } else if (cityPart.isNotEmpty) {
        return '$cityPart 거주';
      } else {
        return address; // 파싱 실패 시 원본 반환
      }
    }

    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: _buildSkeletonUI(),
      );
    }
    final _safeUser = _user ?? {};
    final detailScores = _score['detail'] ?? {};
    final totalScore = widget.matchScore['total'] ?? 0;

    // ✅ 디버그: _user 전체 데이터 출력
    debugPrint("[DEBUG] _user keys: ${_user.keys.toList()}");
    debugPrint("[DEBUG] userJobs: ${_user['userJobs']}");
    debugPrint("[DEBUG] userWorkTypes: ${_user['userWorkTypes']}");
    debugPrint("[DEBUG] userMbti: ${_user['userMbti']}");
    debugPrint("[DEBUG] userSchool: ${_user['userSchool']}");
    debugPrint("[DEBUG] userIntro: ${_user['userIntro']}");

// 예시 - 직무경험
    final expList = _toStringList(_user['userExp']);
    final expStr = expList.isNotEmpty ? expList.join(', ') : "-";
    print("userExp raw: ${_user['userExp']}");

    final mbtiList = _toStringList(_user['userMbti']);
    final mbtiStr = mbtiList.isNotEmpty ? mbtiList.join(', ') : "-";

    final appealList = _toStringList(_user['userAppeal']);
    final appealStr = appealList.isNotEmpty ? appealList.join(', ') : "-";

    final jobList = _toStringList(_user['userJobs']);
    final jobStr = jobList.isNotEmpty ? jobList.join(', ') : "-";

    final typeList = _toStringList(_user['userWorkTypes']);
    final typeStr = typeList.isNotEmpty ? typeList.join(', ') : "-";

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
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ✅ 최상단 이미지 (항상 표시)
                  _buildImage(_user['userImage1']),

                  // ✅ 탭 네비게이션
                  _buildTabNavigation(),

                  if (badgeAssets.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          // 1) 최대 4개까지만 노출
                          final displayed = badgeAssets.take(4).toList();
                          final count = displayed.length;

                          // 2) 간격/최소/최대 지정
                          const double spacing = 8.0; // 뱃지 사이 간격
                          const double minSize = 40.0; // 최소 뱃지 크기
                          const double maxSize = 96.0; // 최대 뱃지 크기

                          // 3) 가용 너비에서 간격을 제외하고 균등 분배
                          final double totalSpacing = spacing * (count - 1);
                          final double available =
                              constraints.maxWidth - totalSpacing;
                          double size = available / count;
                          if (size > maxSize) size = maxSize;
                          if (size < minSize) size = minSize;

                          // 4) 한 줄 중앙 정렬
                          return SizedBox(
                            height: size, // 세로 높이를 아이콘 크기에 맞춤
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (int i = 0; i < count; i++) ...[
                                  _buildBadge(displayed[i], size: size),
                                  if (i != count - 1) SizedBox(width: spacing),
                                ]
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 10),

                  // ✅ 기본 정보 섹션
                  _buildFramedSection(
                    title: "기본 정보",
                    sectionKey: _basicInfoKey,
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTextItem("이름", '구직자 ${widget.userId}'), // ✅ "구직자 {userId}" 형태로 표시
                        _buildTextItem("성별", genderToString(_user['gender'])),
                        _buildTextItem("나이",
                            _user['age'] != null ? '${_user['age']}세' : null),
                        _buildTextItem(
                            "거주지", formatAddressToDistrict(_user['address'])),
                        _buildTextItem("국적", nationalityToString(_user['nationality'])),
                      ],
                    ),
                  ),

                  if (_user['userImage2'] != null &&
                      _user['userImage2'].toString().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _buildImage(_user['userImage2']),
                    const SizedBox(height: 10),
                  ],

                  // ✅ 희망 구직 섹션
                  _buildFramedSection(
                    title: "희망 구직",
                    sectionKey: _jobPreferenceKey,
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTextItem("구직직종", jobStr),
                        _buildTextItem("구직타입", typeStr),
                        _buildTextItem("근무기간", _user['userPeriod']),
                        _buildTextItem("근무 가능 날짜", _user['userDate']),
                        _buildTextItem("희망연봉", _user['userPay']),
                        _buildTextItem("직무경험", expStr),
                      ],
                    ),
                  ),
                  if (_user['userImage3'] != null &&
                      _user['userImage3'].toString().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _buildImage(_user['userImage3']),
                    const SizedBox(height: 10),
                  ],

                  // ✅ 내 소개 섹션
                  _buildFramedSection(
                    title: "내 소개",
                    sectionKey: _introKey,
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTextItem("MBTI", mbtiStr),
                        _buildTextItem("특기", _user['specialty']),
                        _buildTextItem("어필", appealStr),
                        _buildTextItem("흡연여부", _user['smoke']),
                        _buildTextItem("음주여부", _user['drunk']),
                        _buildTextItem("종교", _user['religion']),
                      ],
                    ),
                  ),
                  if (_user['userImage4'] != null &&
                      _user['userImage4'].toString().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _buildImage(_user['userImage4']),
                    const SizedBox(height: 10),
                  ],

                  // ✅ 내 학력 섹션
                  _buildFramedSection(
                    title: "내 학력",
                    sectionKey: _educationKey,
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTextItem("졸업학교", _user['userSchool']),
                        _buildTextItem("최종학력", _user['userSchoolLevel']),
                        _buildTextItem("학력상태", _user['userSchoolState']),
                      ],
                    ),
                  ),

                  if (_user['userImage5'] != null &&
                      _user['userImage5'].toString().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _buildImage(_user['userImage5']),
                    const SizedBox(height: 10),
                  ],

                  // ✅ 내 경력 섹션 (경력이 있을 때만 노출)
                  if ((_user['careerCount'] ?? 0) > 0 ||
                      (_user['user_career'] is List && (_user['user_career'] as List).isNotEmpty))
                    _buildFramedSection(
                      title: "내 경력",
                      sectionKey: _careerKey, // ✅ 경력 키 추가
                      content: _buildCareerSection(),
                    ),

                  const SizedBox(height: 10),

                  // ✅ 포트폴리오 다운로드 버튼
                  Center(
                    child: SizedBox(
                      height: 70,
                      width: 56 * 6,
                      child: ElevatedButton(
                        onPressed: (isMutualChatReady && hasPortfolio)
                            ? _openPortfolioViewer
                            : null,
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          backgroundColor: const Color(0xFFEAB349),
                          disabledBackgroundColor: Colors.grey,
                          foregroundColor: Colors.white,
                          elevation: 2,
                        ),
                        child: Text(
                          (isMutualChatReady && hasPortfolio)
                              ? '포트폴리오 다운로드'
                              : hasPortfolio
                                  ? '해당 유저가 "지원"하지 않았어요!'
                                  : '포트폴리오를 등록하지 않았어요',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              fontSize: 18),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // ✅ 나는... 섹션
                  _buildFramedSection(
                    title: "나는...",
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildVerticalTextItem(
                            "나를 한줄로 표현해 주세요!", _user['userIntro']),
                        _buildVerticalTextItem(
                            "나의 경험·경력을 이야기해 주세요!", _user['userIntro2']),
                        _buildVerticalTextItem(
                            "가치관·성격·일하는 방식을 이야기해 주세요!", _user['userIntro3']),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ✅ AI 분석 섹션
                  Container(
                    key: _aiAnalysisKey,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "AI 분석",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                  SectionCard(
                    child: _buildAISummary(summaryText),
                  ),
                  SizedBox(height: 30.r),
                  // 🎥 숏폼 영상 표시
                  if (_isVideoReady && _controller.value.isInitialized)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: ClipRRect(
                        child: SizedBox(
                          width: double.infinity,
                          height: 550,
                          child: FittedBox(
                            fit: BoxFit.cover,
                            child: SizedBox(
                              width: _controller.value.size.width,
                              height: _controller.value.size.height,
                              child: VideoPlayer(_controller),
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (widget.corpShortformUrl?.isNotEmpty ?? false)
                    Center(
                      child: SizedBox(
                        width: 60,
                        height: 60,
                        child: Lottie.asset(
                          'assets/lottie/loading_ui.json',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  SizedBox(height: 20.h),
                  // ✅ 유리 효과 차트
                  Builder(builder: (_) {
                    final Map<String, dynamic> allScores = Map<String, dynamic>.from(
                        widget.matchScore['detail'] ?? {});
                    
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
                    
                    return Column(
                      children: [
                        // ✅ 외부 프레임: 가로 전체, 세로 크기 증가, 그라데이션 배경
                        Container(
                          width: double.infinity,
                          height: 500.h, // 세로 크기 증가
                          margin: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                const Color(0xFFEAB349).withOpacity(0.9),
                                const Color(0xFFFFDF8C).withOpacity(0.9),
                                const Color(0xFFEAB349).withOpacity(0.7),
                              ],
                              stops: const [0.0, 0.5, 1.0],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFEAB349).withOpacity(0.3),
                                blurRadius: 30,
                                spreadRadius: 5,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Stack(
                              children: [
                                // ✅ Liquid Glass 프레임 (고정 크기)
                  Center(
                                  child: Container(
                                    width: 350.w,
                                    height: 350.h,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(36),
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Colors.white.withOpacity(0.25),
                                          Colors.white.withOpacity(0.1),
                                        ],
                                      ),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.4),
                                        width: 2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.white.withOpacity(0.2),
                                          blurRadius: 20,
                                          spreadRadius: 2,
                                          offset: const Offset(-5, -5),
                                        ),
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 20,
                                          spreadRadius: 2,
                                          offset: const Offset(5, 5),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(36.r),
                                      child: BackdropFilter(
                                        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                                        child: Container(
                                          padding: const EdgeInsets.all(20),
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                Colors.white.withOpacity(0.2),
                                                Colors.white.withOpacity(0.05),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(36),
                                            border: Border.all(
                                              color: Colors.white.withOpacity(0.3),
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Column(
                                            children: [
                                              const SizedBox(height: 8),
                                              Text(
                      "매칭 점수",
                      style: TextStyle(
                                                  fontSize: 24.sp,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white,
                                                  shadows: [
                                                    Shadow(
                                                      color: Colors.black26,
                                                      blurRadius: 8,
                                                      offset: Offset(0, 0),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 16),
                                              Expanded(
                                                child: _FlRadarChart(
                                                  labels: labels,
                                                  values: values,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // ✅ 제외된 항목 표시
                        if (excludedItems.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '상대 정보 미기입으로 인한 차트 제외 사항 : ${excludedItems.join(', ')}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                  fontFamily: 'NotoSansKR',
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  }),
                  const SizedBox(height: 20),

                  Builder(builder: (_) {
                    // 서버/프론트에서 이미 있는 점수 맵을 사용하세요.
                    // 예: final Map<String, num> scores = {
                    //   'appeal': 72, 'jobExp': 81, 'location': 58, 'mbti': 47, 'career': 65, 'job': 54, 'workType': 69
                    // };
                    final Map<String, num> scores = Map<String, num>.from(
                        widget.matchScore?['detail'] ?? {});
                    if (scores.isEmpty) return const SizedBox.shrink();

                    final total = (widget.matchScore?['total'] ?? 0).toString();
                    final top3 = _topN(scores, 3);
                    final bottom2 = _bottomN(scores, 2);

                    // 한 줄 해설 만들기
                    final topMsg = top3.map((e) => _prettyKey(e.key)).join('·');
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

                  // (E) 관상 점수/코멘트 추가
                  const SizedBox(height: 8),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      "관상 분석",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  SectionCard(
                    child: Builder(
                      builder: (_) {
                        if (faceScore != null && faceComment != null) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 총점 표시 (게이지 바)
                              Row(
                                children: [
                                  const Text(
                                    "업무 적합도",
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    "$faceScore점",
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: faceScore! >= 80 ? const Color(0xFF4CAF50)
                                          : faceScore! >= 60 ? const Color(0xFFFF9800)
                                          : const Color(0xFFF44336),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              // 게이지 바
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: faceScore! / 100,
                                  minHeight: 8,
                                  backgroundColor: Colors.grey[200],
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    faceScore! >= 80 ? const Color(0xFF4CAF50)
                                        : faceScore! >= 60 ? const Color(0xFFFF9800)
                                        : const Color(0xFFF44336),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              // 항목별 점수 (있는 경우)
                              if (faceDetailScores != null) ...[
                                const Text(
                                  "세부 분석",
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: faceDetailScores!.entries.map((e) {
                                    final maxScore = e.key == '눈' ? 25
                                        : e.key == '얼굴형' ? 20
                                        : e.key == '입술' || e.key == '코' ? 15
                                        : 10;
                                    final percentage = (e.value / maxScore * 100).round();
                                    return Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: percentage >= 70 ? const Color(0xFFE8F5E9)
                                            : percentage >= 50 ? const Color(0xFFFFF3E0)
                                            : const Color(0xFFFFEBEE),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: percentage >= 70 ? const Color(0xFF4CAF50)
                                              : percentage >= 50 ? const Color(0xFFFF9800)
                                              : const Color(0xFFF44336),
                                          width: 0.5,
                                        ),
                                      ),
                                      child: Text(
                                        "${e.key} ${e.value}",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: percentage >= 70 ? const Color(0xFF2E7D32)
                                              : percentage >= 50 ? const Color(0xFFE65100)
                                              : const Color(0xFFC62828),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 12),
                              ],
                              // 상세 분석 결과
                              if (faceDetailAnalysis != null && faceDetailAnalysis!.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[50],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    faceDetailAnalysis!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.black54,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              // 코멘트
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: faceScore! >= 80 ? const Color(0xFFE8F5E9)
                                      : faceScore! >= 60 ? const Color(0xFFFFF8E1)
                                      : const Color(0xFFFCE4EC),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  faceComment!,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: faceScore! >= 80 ? const Color(0xFF1B5E20)
                                        : faceScore! >= 60 ? const Color(0xFFE65100)
                                        : const Color(0xFFC62828),
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          );
                        } else {
                          // 최소 3줄 높이 확보
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.info_outline, color: Colors.grey, size: 20),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    "관상을 파악할 수 없습니다.\n정면 사진이 필요합니다.",
                                    style: TextStyle(fontSize: 13, color: Colors.grey),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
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

            // ✅ 하단 고정 버튼 영역 (채팅 + 찜하기)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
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
                      // ✅ 찜하기/찜 취소 버튼
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _toggleLike,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isLiked ? Colors.red : Color(0xFFEAB349),
                            minimumSize: Size(0, _bottomButtonHeight),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            isLiked ? "찜 취소" : "찜하기",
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
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(horizontal: 20),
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
              child: _buildTabItem("기본 정보", _basicInfoKey),
            ),
            _buildDivider(),
            Expanded(
              child: _buildTabItem("내 소개", _introKey),
            ),
            _buildDivider(),
            Expanded(
              child: _buildTabItem("학력", _educationKey),
            ),
            _buildDivider(),
            Expanded(
              child: _buildTabItem("경력", _careerKey), // ✅ 경력 탭 추가
            ),
            _buildDivider(),
            Expanded(
              child: _buildTabItemWithBadge("AI 분석", _aiAnalysisKey),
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
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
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
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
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

  // ✅ 세로 구분선
  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 24,
      color: Colors.grey[300],
    );
  }

  // ✅ 섹션으로 스크롤 (화면 중앙에 위치)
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

  /// ✅ 경력 섹션 빌더 - 경력 있으면 표시, 없으면 '신입입니다'
  Widget _buildCareerSection() {
    // careerCount로 경력 유무 확인
    final careerCount = (_user['careerCount'] ?? 0) as int;

    // 디버그 로그
    print('[경력섹션] careerCount: $careerCount');
    print('[경력섹션] _user keys: ${_user.keys.toList()}');
    print('[경력섹션] user_career: ${_user['user_career']}');

    // 경력이 없으면 '신입입니다' 표시
    if (careerCount == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          child: Text(
            '신입입니다',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

    // 경력 상세 정보 파싱
    List<Map<String, dynamic>> careerList = [];
    final rawCareer = _user['user_career'];

    print('[경력섹션] rawCareer type: ${rawCareer.runtimeType}');

    if (rawCareer != null && rawCareer is List) {
      careerList = rawCareer
          .map((item) => item is Map
              ? Map<String, dynamic>.from(item)
              : <String, dynamic>{})
          .where((item) =>
              item['company']?.toString().trim().isNotEmpty == true ||
              item['task']?.toString().trim().isNotEmpty == true ||
              item['duration']?.toString().trim().isNotEmpty == true)
          .toList();

      print('[경력섹션] 파싱된 경력 수: ${careerList.length}');
      if (careerList.isNotEmpty) {
        print('[경력섹션] 첫 번째 경력: ${careerList[0]}');
      }
    }

    // 경력 정보가 없으면 careerCount만 표시
    if (careerList.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          child: Column(
            children: [
              Icon(
                Icons.work,
                size: 48,
                color: Colors.grey[600],
              ),
              const SizedBox(height: 12),
              Text(
                '경력 보유',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey[800],
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '경력 $careerCount개',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 경력 상세 정보 표시 (학력과 비슷한 형식)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < careerList.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          _buildCareerItem(careerList[i]),
        ],
      ],
    );
  }

  /// ✅ 개별 경력 항목 빌더 (학력과 비슷한 형식)
  Widget _buildCareerItem(Map<String, dynamic> career) {
    final company = career['company']?.toString() ?? '-';
    final task = career['task']?.toString() ?? '-';
    final durationStr = career['duration']?.toString() ?? '-';

    // duration에 개월 수 추가 (예: "2000. 01. 24 ~ 2000. 01. 28" -> "2000. 01. 24 ~ 2000. 01. 28 (0개월)")
    String displayDuration = durationStr;
    if (durationStr != '-' && !durationStr.contains('재직 중')) {
      try {
        final parts = durationStr.split('~');
        if (parts.length == 2) {
          final start = parts[0].trim();
          final end = parts[1].trim();

          // "2000. 01. 24" 형식을 "2000-01-24"로 변환
          final startFormatted =
              start.replaceAll('. ', '-').replaceAll('.', '');
          final endFormatted = end.replaceAll('. ', '-').replaceAll('.', '');

          final startDate = DateTime.parse(startFormatted);
          final endDate = DateTime.parse(endFormatted);

          // 개월 수 계산
          int months = (endDate.year - startDate.year) * 12 +
              (endDate.month - startDate.month);

          // 일자 차이가 있으면 1개월 추가 (시작일 포함)
          if (endDate.day >= startDate.day) {
            months += 1;
          }

          // 1개월 미만이면 0개월
          if (months < 1) {
            months = 0;
          }

          displayDuration = '$durationStr ($months개월)';
        }
      } catch (e) {
        // 파싱 실패 시 원본 표시
        print('경력 기간 파싱 실패: $e');
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextItem("회사명", company),
        _buildTextItem("담당업무", task),
        _buildTextItem("기간", displayDuration),
      ],
    );
  }
}

Widget _buildImage(String? imageUrl) => SizedBox(
      width: double.infinity, // 가로 꽉 채우기
      height: 550,
      child: imageUrl != null && imageUrl.isNotEmpty
          ? WatermarkedNetworkImage(
              imageUrl: imageUrl,
              width: double.infinity,
              height: 550,
              fit: BoxFit.cover,
              errorWidget: Container(
                color: Colors.grey[300],
                alignment: Alignment.center,
                child: Image.asset(
                  'assets/icon_img/match/no_img_user.png',
                  fit: BoxFit.cover,
                ),
              ),
            )
          : Container(
              color: Colors.grey[300],
              alignment: Alignment.center,
              child: Image.asset(
                'assets/icon_img/match/no_img_user.png',
                fit: BoxFit.cover,
              ),
            ),
    );

Widget _buildTextItem(String label, String? value) {
  // ✅ 값이 null이거나 공백이면 전체 항목을 미노출
  if (value == null || value.trim().isEmpty || value == "-") {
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
                  fontSize: 14, color: Colors.black, fontFamily: 'NotoSansKR')),
        ),
      ],
    ),
  );
}

/// ✅ 세로 레이아웃 텍스트 항목 (나는... 섹션용)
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
    key: sectionKey,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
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
              width: 1.0,
            ),
          ),
          child: Container(
            margin: const EdgeInsets.all(1.0),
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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

/// 유저 정보 섹션(텍스트 묶음)을 감싸는 카드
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

// ✅ fl_chart를 사용한 레이더 차트 위젯
class _FlRadarChart extends StatefulWidget {
  final List<String> labels;
  final List<double> values;

  const _FlRadarChart({
    required this.labels,
    required this.values,
  });

  @override
  State<_FlRadarChart> createState() => _FlRadarChartState();
}

class _FlRadarChartState extends State<_FlRadarChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startAnimation() {
    if (!_hasStarted) {
      _hasStarted = true;
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    // 점수를 0-10 범위로 정규화 (fl_chart는 0-10 범위 사용)
    final normalizedValues = widget.values.map((v) {
      // 기존 값이 0-5 범위라면 0-10으로 변환
      return (v / 5 * 10).clamp(0.0, 10.0);
    }).toList();

    // 초기 애니메이션 시작
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasStarted) {
        _startAnimation();
      }
    });

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        // 애니메이션에 따라 값 조정
        final animatedValues = normalizedValues.map((v) {
          return v * _animation.value;
        }).toList();

        return LayoutBuilder(
          builder: (context, constraints) {
            final chartSize = Size(constraints.maxWidth, constraints.maxHeight);
            final chartCenter = Offset(chartSize.width / 2, chartSize.height / 2);
            final chartRadius = min(chartSize.width, chartSize.height) / 2 * 0.75;

            return CustomPaint(
              size: chartSize,
              painter: _CustomRadarChartPainter(
                labels: widget.labels,
                values: animatedValues,
                center: chartCenter,
                radius: chartRadius,
                animationValue: _animation.value,
              ),
            );
          },
        );
      },
    );
  }
}

// ✅ 커스텀 레이더 차트 페인터 (완전 커스텀)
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

    // ✅ 동심원 그리드만 (항목 라인 없음, 수치 없음, 투명도 30%)
    final gridCirclePaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white.withOpacity(0.3)
      ..strokeWidth = 1;

    // 동심원 5개 레벨
    for (int level = 1; level <= 5; level++) {
      final r = radius * (level / 5);
      canvas.drawCircle(center, r, gridCirclePaint);
    }

    // ✅ 데이터 경로 생성 (애니메이션 적용)
    final dataPath = Path();
    for (int i = 0; i < values.length; i++) {
      final value = (values[i] / 10).clamp(0.0, 1.0) * animationValue; // 0-10 범위를 0-1로 정규화
      final angleOffset = angle * i - pi / 2;
      final x = center.dx + radius * value * cos(angleOffset);
      final y = center.dy + radius * value * sin(angleOffset);

      if (i == 0) {
        dataPath.moveTo(x, y);
      } else {
        dataPath.lineTo(x, y);
      }
    }

    if (values.length > 2) {
      dataPath.close();
    }

    // ✅ RadialGradient 적용 (가운데 진한 파란색 → 바깥 연한 파란색, 투명도 30%)
    if (animationValue > 0) {
      final gradient = RadialGradient(
        center: Alignment.center,
        radius: 1.0,
        colors: [
          const Color(0xFF1E3A8A).withOpacity(0.3), // 진한 파란색 (가운데) - 투명도 30%
          const Color(0xFF3B82F6).withOpacity(0.3), // 중간 파란색 - 투명도 30%
          const Color(0xFF60A5FA).withOpacity(0.3), // 연한 파란색 (바깥) - 투명도 30%
          const Color(0xFF93C5FD).withOpacity(0.3), // 매우 연한 파란색 (가장 바깥) - 투명도 30%
        ],
        stops: const [0.0, 0.3, 0.7, 1.0],
      );

      final fillPaint = Paint()
        ..shader = gradient.createShader(
          Rect.fromCircle(center: center, radius: radius),
        )
        ..style = PaintingStyle.fill;

      canvas.drawPath(dataPath, fillPaint);
    }

    // ✅ 레이블 표시 (항목 라인 없이)
    for (int i = 0; i < labels.length; i++) {
      final labelAngle = angle * i - pi / 2;
      final textX = center.dx + (radius + 20) * cos(labelAngle);
      final textY = center.dy + (radius + 20) * sin(labelAngle);

      final textPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style:  TextStyle(
            color: Colors.white,
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
            fontFamily: 'NotoSansKR',
            shadows: [
              Shadow(
                color: Colors.black,
                blurRadius: 6,
                offset: Offset(0, 0),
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

// ✅ 애니메이션이 있는 레이더 차트 페인터
class _AnimatedRadarPainter extends CustomPainter {
  final List<String> labels;
  final List<double> values;
  final double animationValue;
  final bool showPoints;

  _AnimatedRadarPainter(
    this.labels,
    this.values, {
    this.animationValue = 1.0,
    this.showPoints = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.38; // 제공된 코드 스타일
    final angle = (2 * pi) / labels.length;

    // 그리드 라인 (중앙에서 외곽으로) - Glass 느낌
    final gridLinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white.withOpacity(0.15)
      ..strokeWidth = 1;

    for (int i = 0; i < labels.length; i++) {
      final x = center.dx + radius * cos(angle * i - pi / 2);
      final y = center.dy + radius * sin(angle * i - pi / 2);
      canvas.drawLine(center, Offset(x, y), gridLinePaint);
    }

    // 동심원 그리드 - Glass 느낌 (4개 레벨)
    final gridCirclePaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white.withOpacity(0.15)
      ..strokeWidth = 1;
      
    for (int level = 1; level <= 4; level++) {
      final r = radius * (level / 4);
      canvas.drawCircle(center, r, gridCirclePaint);
    }

    // ✅ 애니메이션된 데이터 경로 (중심에서 점수 포인트까지)
    final dataPath = Path();
    final animatedValues = <Offset>[];
    
    for (int i = 0; i < values.length; i++) {
      final value = (values[i] / 5).clamp(0.0, 1.0) * animationValue;
      final angleOffset = angle * i - pi / 2;
      final x = center.dx + radius * value * cos(angleOffset);
      final y = center.dy + radius * value * sin(angleOffset);
      animatedValues.add(Offset(x, y));
      
      // 중심에서 점수 포인트까지 선 그리기 (애니메이션)
      if (animationValue > 0) {
        final linePaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white.withOpacity(0.4);
        canvas.drawLine(center, Offset(x, y), linePaint);
      }
      
      if (i == 0)
        dataPath.moveTo(x, y);
      else
        dataPath.lineTo(x, y);
    }
    
    if (animatedValues.length > 2) {
    dataPath.close();
    }

    // ✅ SweepGradient 채우기 (파란색 → 노란색) - 제공된 코드 스타일
    if (animationValue > 0 && animatedValues.length > 2) {
      final gradient = SweepGradient(
        colors: [
          const Color(0xFF4E79A7), // 파란색
          const Color(0xFFEAB349), // 노란색
        ],
        startAngle: 0,
        endAngle: 3.14 * 2,
      );

    final fillPaint = Paint()
        ..shader = gradient.createShader(
          Rect.fromCircle(center: center, radius: radius),
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12) // Glow 효과
      ..style = PaintingStyle.fill;
      
      // 애니메이션에 따라 채우기
      if (animationValue >= 1.0) {
    canvas.drawPath(dataPath, fillPaint);
      } else {
        // 애니메이션 중일 때는 경로를 부분적으로만 그리기
        final animatedPath = Path();
        for (int i = 0; i < animatedValues.length; i++) {
          if (i == 0) {
            animatedPath.moveTo(animatedValues[i].dx, animatedValues[i].dy);
          } else {
            animatedPath.lineTo(animatedValues[i].dx, animatedValues[i].dy);
          }
        }
        if (animatedValues.length > 2) {
          animatedPath.close();
        }
        canvas.drawPath(animatedPath, fillPaint);
      }
    }

    // ✅ 외곽선 (애니메이션)
    if (animationValue > 0) {
    final outlinePaint = Paint()
        ..color = Colors.white
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(dataPath, outlinePaint);
    }

    // ✅ 점수 포인트 (애니메이션) - showPoints가 true일 때만 표시
    if (showPoints) {
      for (int i = 0; i < animatedValues.length; i++) {
        // 흰색 원
        final pointPaint = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill;
        canvas.drawCircle(animatedValues[i], 4, pointPaint);
        
        // 노란색 외곽선
        final pointOutlinePaint = Paint()
          ..color = const Color(0xFFEAB349)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
        canvas.drawCircle(animatedValues[i], 4, pointOutlinePaint);
      }
    }

    // ✅ 레이블 표시
    for (int i = 0; i < labels.length; i++) {
      final labelAngle = angle * i - pi / 2;
      final textX = center.dx + (radius + 20) * cos(labelAngle);
      final textY = center.dy + (radius + 20) * sin(labelAngle);

      final textPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            fontFamily: 'NotoSansKR',
            shadows: [
              Shadow(
                color: Colors.black,
                blurRadius: 3,
                offset: Offset(1, 1),
              ),
            ],
          ),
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
  bool shouldRepaint(covariant _AnimatedRadarPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.labels != labels ||
        oldDelegate.values != values ||
        oldDelegate.showPoints != showPoints;
  }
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
