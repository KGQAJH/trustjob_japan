//기업 로그인 > 유저 카드
import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'components/top_navigation_bar_nomal_form.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart'; // ML Kit for Face
import 'face.dart'; // face.dart 파일 (관상 로직) import
import 'package:path_provider/path_provider.dart'; // 임시 디렉토리
import 'package:flutter_svg/flutter_svg.dart'; // ⬅️ 배지 SVG 렌더링용
import 'package:video_player/video_player.dart';
import 'components/watermarked_image.dart';
import 'chat_detail_page.dart'; // ✅ 채팅 상세 페이지 import (경로 맞게 조정)
import 'package:trustjob/utils/summary_cache.dart'; // ⬅️ 추가
import 'widgets/safe_network_image.dart';
import 'package:url_launcher/url_launcher.dart'; // ✅ 포트폴리오 다운로드용
import 'portfolio_viewer_page.dart'; // ✅ 포트폴리오 뷰어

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

class _MatchUserCardFromCorpState extends State<MatchUserCardFromCorp> {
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
  bool _isLoading = true;

  bool hasUserApplied = false; // ✅ 유저가 이 기업에 지원했는가
  bool isMutualChatReady = false; // ✅ 쌍방 매칭 여부(기업찜 + 유저지원)
  late final String _cacheKey;
  bool _summaryRequested = false; // ✅ AI 요약 중복 호출 방지
  bool hasPortfolio = false; // ✅ 유저가 포트폴리오를 등록했는가
  String? portfolioUrl; // ✅ 포트폴리오 파일 URL

  @override
  void initState() {
    super.initState();
    debugPrint('[MATCH-PAGE] adType=${widget.adType} '
        'userId=${widget.userId} corpId=${widget.corpId}');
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

  /// ✅ 모든 필수 데이터를 병렬로 로드
  Future<void> _loadAllData() async {
    try {
      final List<Future> tasks = [];

      // 데이터가 없으면 서버에서 가져오기
      if (_user.isEmpty || _score.isEmpty) {
        tasks.add(_fetchDetailFromServer());
      }

      // 병렬로 모든 데이터 로드
      tasks.addAll([
        _analyzeFace(),
        _checkUserApplied(),
      ]);

      await Future.wait(tasks);

      // AI 요약 로드 (캐시 MISS인 경우만)
      final cached = SummaryCache().fetch(_cacheKey);
      if (cached == null || cached.isEmpty) {
        await _fetchSummaryText();
      }

      // ✅ 모든 데이터 로드 완료 후 화면 표시
      if (mounted) {
        setState(() {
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
      final imageUrl = widget.userData['userImage1'];
      if (imageUrl == null || imageUrl.isEmpty) {
        // 이미지가 없으면 분석 중단
        return;
      }

      // 1) 이미지 다운로드 -> 임시 파일로 저장
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode != 200) {
        print("[ERROR] 이미지 다운로드 실패: ${response.statusCode}");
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
        });
      } else {
        final face = faces.first;
        // face.dart의 calculateFortuneScore() 사용
        final result = calculateFortuneScore(face);

        setState(() {
          faceScore = result['totalScore'] as int?;
          faceComment = result['comment'] as String?;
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
          userName: _user['userName']?.toString() ?? '유저',
        ),
      ),
    );
  }

  Future<void> _toggleLike() async {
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

  /// 숏폼 뷰어 위젯
  Widget _buildShortform() {
    if (_videoController == null) return const SizedBox();

    return FutureBuilder(
      future: _initializeVideo,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator()); // 로딩 표시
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
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(
                '지원자가 서류를 보내고 있습니다.',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final _safeUser = _user ?? {};
    final detailScores = _score['detail'] ?? {};
    final totalScore = widget.matchScore['total'] ?? 0;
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
        child: Column(
          children: [
            // (1) 최상단 고정 영역
            TopNavigationBarNomalForm(
              title: "상세보기",
              onBack: () => Navigator.pop(context),
            ),

            // (3) 스크롤 가능한 내용
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_user['userImage1'] != null &&
                        _user['userImage1'].toString().isNotEmpty)
                      _buildImage(_user['userImage1']),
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
                                    if (i != count - 1)
                                      SizedBox(width: spacing),
                                  ]
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "💁🏻기본 정보",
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
                          _buildTextItem("👤 이름", _user['userName']),
                          _buildTextItem(
                              "🧑 성별", genderToString(_user['gender'])),
                          _buildTextItem("🎂 나이",
                              _user['age'] != null ? '${_user['age']}세' : null),
                          _buildTextItem("📍 거주지",
                              formatAddressToDistrict(_user['address'])),
                        ],
                      ),
                    ),

                    if (_user['userImage2'] != null &&
                        _user['userImage2'].toString().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _buildImage(_user['userImage2']),
                      const SizedBox(height: 10),
                    ],
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "🤞🏻희망 구직",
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
                          _buildTextItem("💼 구직직종", jobStr),
                          _buildTextItem("📋 구직타입", typeStr),
                          _buildTextItem("⏳ 근무기간", _user['userPeriod']),
                          _buildTextItem("📆 근무 가능 날짜", _user['userDate']),
                          _buildTextItem("💰 희망연봉", _user['userPay']),
                          _buildTextItem("💼 직무경험", expStr),
                        ],
                      ),
                    ),
                    if (_user['userImage3'] != null &&
                        _user['userImage3'].toString().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _buildImage(_user['userImage3']),
                      const SizedBox(height: 10),
                    ],

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "👍🏻내 소개",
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
                          _buildTextItem("🧠 MBTI", mbtiStr),
                          _buildTextItem("⭐ 특기", _user['specialty']),
                          _buildTextItem("😊 어필", appealStr),
                          _buildTextItem("🚬 흡연여부", _user['smoke']),
                          _buildTextItem("🍺 음주여부", _user['drunk']),
                          _buildTextItem("✝️ 종교", _user['religion']),
                        ],
                      ),
                    ),
                    if (_user['userImage4'] != null &&
                        _user['userImage4'].toString().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _buildImage(_user['userImage4']),
                      const SizedBox(height: 10),
                    ],

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "🎓내 학력",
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
                          _buildTextItem("🏫 졸업학교", _user['userSchool']),
                          _buildTextItem("🎓 최종학력", _user['userSchoolLevel']),
                          _buildTextItem("📚 학력상태", _user['userSchoolState']),
                        ],
                      ),
                    ),

                    if (_user['userImage5'] != null &&
                        _user['userImage5'].toString().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _buildImage(_user['userImage5']),
                      const SizedBox(height: 10),
                    ],

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "🎤나는...",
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
                              "✨ 나를 한줄로 표현해 주세요!", _user['userIntro']),
                          _buildTextItem(
                              "💼 나의 경험·경력을 이야기해 주세요!", _user['userIntro2']),
                          _buildTextItem("🌟 가치관·성격·일하는 방식을 이야기해 주세요!",
                              _user['userIntro3']),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),
                    // 🎥 숏폼 영상 표시
                    if (_isVideoReady && _controller.value.isInitialized)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: AspectRatio(
                          aspectRatio: _controller.value.aspectRatio,
                          child: VideoPlayer(_controller),
                        ),
                      )
                    else if (widget.corpShortformUrl?.isNotEmpty ?? false)
                      const Center(child: CircularProgressIndicator()),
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
                                : '해당 유저가 "지원"하지 않았어요!', // 비활성 시 "test"s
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
                              borderRadius: BorderRadius.circular(20), // 둥근 모서리
                            ),
                            backgroundColor: Colors.blue,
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
                      child: SizedBox(
                        width: 300,
                        height: 300,
                        child: CustomPaint(
                          painter: _RadarPainter(
                            detailScores.keys
                                .map<String>((k) => _prettyKey(k))
                                .toList(),
                            detailScores.values.map<double>((v) {
                              if (v is num) return v.toDouble();
                              return 0.0;
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Builder(builder: (_) {
                      // 서버/프론트에서 이미 있는 점수 맵을 사용하세요.
                      // 예: final Map<String, num> scores = {
                      //   'appeal': 72, 'jobExp': 81, 'location': 58, 'mbti': 47, 'career': 65, 'job': 54, 'workType': 69
                      // };
                      final Map<String, num> scores = Map<String, num>.from(
                          widget.matchScore?['detail'] ?? {});
                      if (scores.isEmpty) return const SizedBox.shrink();

                      final total =
                          (widget.matchScore?['total'] ?? 0).toString();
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

                    // ▶ AI 요약 (제목 + 카드)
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
                      child: _buildAISummary(summaryText),
                    ),
                    // (E) 관상 점수/코멘트 추가
                    const SizedBox(height: 20),

                    // (E) 관상 점수/코멘트 추가
                    const SizedBox(height: 8),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "관상 점수",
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
                                Text(
                                  "점수: $faceScore",
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  faceComment!,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            );
                          } else {
                            // 최소 3줄 높이 확보
                            return SizedBox(
                              height: 14 * 3 + 8, // 3줄(14px) + 여백
                              child: const Align(
                                alignment: Alignment.topLeft,
                                child: Text(
                                  "관상을 파악 할 수 없습니다",
                                  style: TextStyle(
                                      fontSize: 14, color: Colors.black),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Column(
                        children: [
                          ElevatedButton(
                            onPressed: _toggleLike,
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  isLiked ? Colors.grey : Colors.black,
                            ),
                            child: Text(
                              isLiked ? "찜 취소" : "찜하기",
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'NotoSansKR'),
                            ),
                          ),
                          const SizedBox(height: 8),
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

Widget _buildImage(String? imageUrl) => SizedBox(
      width: double.infinity, // 가로 꽉 채우기
      height: 400,
      child: imageUrl != null && imageUrl.isNotEmpty
          ? WatermarkedNetworkImage(
              imageUrl: imageUrl,
              width: double.infinity,
              height: 400,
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
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.black)),
          if (label.isNotEmpty) const SizedBox(height: 6),
          Text(value ?? "-",
              softWrap: true,
              style: const TextStyle(
                  color: Colors.black, fontFamily: 'NotoSansKR')),
        ],
      ),
    );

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

class _RadarPainter extends CustomPainter {
  final List<String> labels;
  final List<double> values;
  final Color seriesColor;

  _RadarPainter(this.labels, this.values,
      {this.seriesColor = const Color(0xFF4E79A7)});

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
      ..color = seriesColor.withOpacity(0.32)
      ..style = PaintingStyle.fill;
    canvas.drawPath(dataPath, fillPaint);

    final outlinePaint = Paint()
      ..color = seriesColor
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
          style: const TextStyle(
              color: Colors.black, fontSize: 12, fontFamily: 'NotoSansKR'),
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
