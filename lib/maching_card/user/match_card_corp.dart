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
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

/// 이름 마스킹 함수: 첫 글자만 보이고 나머지는 '*'로 표시
/// 예: "홍길동" → "홍**", "김철수" → "김**"
String _maskUserName(String? name) {
  if (name == null || name.isEmpty) return '익명';
  if (name.length == 1) return name;
  return '${name[0]}${'*' * (name.length - 1)}';
}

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
    with TickerProviderStateMixin {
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
  bool _showFaceDetail = false; // ✅ 관상 세부 분석 표시 여부

  // ✅ 애니메이션 컨트롤러
  late AnimationController _animationController;
  late Animation<double> _chartAnimation; // 차트 애니메이션
  late Animation<double> _textAnimation; // 텍스트 애니메이션
  late Animation<double> _gaugeAnimation; // 게이지 애니메이션
  bool _hasAnimated = false; // ✅ 애니메이션 실행 여부
  
  // ✅ 보라색 공 애니메이션
  late AnimationController _ballAnimationController;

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
  final GlobalKey _matchScoreKey = GlobalKey(); // ✅ 매칭 점수 섹션 키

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

    // ✅ 매칭 점수 애니메이션 초기화
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 3000), // ✅ 애니메이션 속도 느리게 조정
      vsync: this,
    );

    // 차트 애니메이션: 0~1 (포인트 찍히기 + 연결 + 색 채우기)
    _chartAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 1.0, curve: Curves.easeOut), // 전체 구간 사용
      ),
    );

    // 텍스트 애니메이션: 0~1 (위에서 아래로)
    _textAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
      ),
    );

    // 게이지 애니메이션: 0~1 (왼쪽에서 오른쪽으로 출렁거림)
    _gaugeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.4, 1.0, curve: Curves.elasticOut),
      ),
    );

    // ✅ 보라색 공 애니메이션 초기화 (Toss 로딩 느낌)
    _ballAnimationController = AnimationController(
      duration: const Duration(seconds: 400), // 0.3배속 (매우 느린 재생 속도)
      vsync: this,
    )..repeat(); // 반복 재생

    summaryText = widget.summaryText;
    isLiked = widget.userData['isLiked'] ?? widget.isLiked;
    _user = widget.userData ?? {};
    _score = widget.matchScore ?? {};
    // ✅ hasApplied 초기값 설정 (유저가 기업에 지원했는지 여부)
    hasUserApplied = widget.userData['hasApplied'] == true;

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

    // ✅ 스크롤 감지 - 매칭 점수 섹션으로 포커스 이동 시 애니메이션 시작
    _scrollController.addListener(_checkScrollPosition);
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
        Uri.parse('${AppConfig.apiBaseUrl}/InquireUser/view'),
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
    _animationController.dispose(); // ✅ 애니메이션 컨트롤러 정리
    _ballAnimationController.dispose(); // ✅ 보라색 공 애니메이션 컨트롤러 정리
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
      // 광고 데이터에는 일부 필드가 누락될 수 있으므로 항상 서버에서 가져오기
      await _fetchDetailFromServer();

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
    // ✅ userId로 직접 유저 상세 정보 가져오기
    final url = Uri.parse("${AppConfig.apiBaseUrl}/InquireUser/${widget.userId}");
    final res = await http.get(url);
    if (res.statusCode == 200) {
      final jsonResult = jsonDecode(res.body);
      if (jsonResult['success'] == true && jsonResult['data'] != null) {
        final data = jsonResult['data'] as Map<String, dynamic>;
        final users = data['users'] as Map<String, dynamic>? ?? {};
        final userEducation = data['user_education'] as List? ?? [];
        final userCareer = data['user_career'] as List? ?? [];
        final jobPreferences = data['job_preferences'] as Map<String, dynamic>? ?? {};
        final userKeywords = data['user_keywords'] as Map<String, dynamic>? ?? {};
        final userFiles = data['user_files'] as List? ?? [];
        
        // 이미지 URL 추출 (user_files에서 image 타입만)
        final imageFiles = userFiles.where((f) => f['file_type'] == 'image').toList();
        final imageUrls = imageFiles.map((f) => f['compressed_s3_url'] ?? f['original_s3_url'] ?? '').where((url) => url.isNotEmpty).toList();
        
        // (A) age 없으면 birthdate 로 계산
        final birthdate = users['birthdate'] ?? _user['birthdate'];
        if (birthdate != null) {
          final age = _calcAge(birthdate);
          if (age != null) {
            users['age'] = age;
          }
        }
        
        if (mounted) {
          setState(() {
            // ✅ 서버 데이터를 기존 데이터와 병합 (광고 데이터의 일부 정보 보존)
            final mergedUser = Map<String, dynamic>.from(_user);
            
            // 기본 정보
            mergedUser.addAll({
              'userId': widget.userId,
              'userName': users['name'] ?? mergedUser['userName'],
              'birthdate': users['birthdate'] ?? mergedUser['birthdate'],
              'gender': users['gender'] ?? mergedUser['gender'],
              'nationality': users['nationality'] ?? mergedUser['nationality'],
              'address': users['address'] ?? mergedUser['address'],
              // 이미지 (user_image 또는 user_files에서)
              'userImage1': users['user_image'] ?? (imageUrls.isNotEmpty ? imageUrls[0] : mergedUser['userImage1']),
              'userImage2': imageUrls.length > 1 ? imageUrls[1] : mergedUser['userImage2'],
              'userImage3': imageUrls.length > 2 ? imageUrls[2] : mergedUser['userImage3'],
              'userImage4': imageUrls.length > 3 ? imageUrls[3] : mergedUser['userImage4'],
              'userImage5': imageUrls.length > 4 ? imageUrls[4] : mergedUser['userImage5'],
              // 학력 (첫 번째 학력 정보)
              'userSchool': userEducation.isNotEmpty ? userEducation[0]['school_name'] : mergedUser['userSchool'],
              'userSchoolLevel': userEducation.isNotEmpty ? userEducation[0]['level'] : mergedUser['userSchoolLevel'],
              'userSchoolState': userEducation.isNotEmpty ? userEducation[0]['state'] : mergedUser['userSchoolState'],
              // 희망 구직
              'userJobs': jobPreferences['jobs'] ?? mergedUser['userJobs'],
              'userWorkTypes': jobPreferences['work_types'] ?? mergedUser['userWorkTypes'],
              'userPay': jobPreferences['pay'] ?? mergedUser['userPay'],
              'userPeriod': jobPreferences['period'] ?? mergedUser['userPeriod'],
              'userDate': jobPreferences['date'] ?? mergedUser['userDate'],
              // 자기소개
              'userIntro': userKeywords['self_intro'] ?? mergedUser['userIntro'],
              'userIntro2': userKeywords['self_intro2'] ?? mergedUser['userIntro2'],
              'userIntro3': userKeywords['self_intro3'] ?? mergedUser['userIntro3'],
              // 기타
              'userMbti': userKeywords['mbti'] ?? mergedUser['userMbti'],
              'userExp': userKeywords['job_experience'] ?? mergedUser['userExp'],
              'userAppeal': userKeywords['appeal_status'] ?? mergedUser['userAppeal'],
              'smoke': userKeywords['smoke'] ?? mergedUser['smoke'],
              'drunk': userKeywords['drunk'] ?? mergedUser['drunk'],
              'religion': userKeywords['religion'] ?? mergedUser['religion'],
              'specialty': userKeywords['specialty'] ?? mergedUser['specialty'],
              'height': userKeywords['height'] ?? mergedUser['height'],
              'body': userKeywords['body'] ?? mergedUser['body'],
              'face': userKeywords['face'] ?? mergedUser['face'],
              // 경력
              'user_career': userCareer.isNotEmpty ? userCareer : mergedUser['user_career'],
              'careerCount': data['careerCount'] ?? mergedUser['careerCount'] ?? 0,
              // 배지 정보
              'hasGrad': data['hasGrad'] ?? mergedUser['hasGrad'] ?? false,
              'hasCert': data['hasCert'] ?? mergedUser['hasCert'] ?? false,
              'hasPort': data['hasPort'] ?? mergedUser['hasPort'] ?? false,
            });
            
            // age 계산
            if (mergedUser['age'] == null && mergedUser['birthdate'] != null) {
              final age = _calcAge(mergedUser['birthdate']);
              if (age != null) {
                mergedUser['age'] = age;
              }
            }
            
            _user = mergedUser;
            // 매칭 점수는 기존 데이터 유지 (광고 데이터 또는 widget에서 전달된 값)
            _score = widget.matchScore.isNotEmpty ? widget.matchScore : _score;
            badgeAssets = _determineBadges(_user);
            // ✅ _isLoading은 _loadAllData()에서 관리
            // ✅ 포트폴리오 정보 갱신
            hasPortfolio = data['hasPort'] == true || mergedUser['hasPort'] == true;
            portfolioUrl = data['portfolioUrl'] ?? data['portfolio_url'] ?? mergedUser['portfolioUrl'] ?? mergedUser['portfolio_url'];
          });
        }
      } else {
        debugPrint('[FETCH-DETAIL] User detail API returned error');
      }
    } else {
      debugPrint('[FETCH-DETAIL] Server error: ${res.statusCode}');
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
        Uri.parse("${AppConfig.apiBaseUrl}/ai/summarize"),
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
          "${AppConfig.apiBaseUrl}/user_apply/check?user_id=$userId&corp_id=$corpId");
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          // ✅ 숫자 1 또는 boolean true 둘 다 처리
          hasUserApplied = data['applied'] == 1 || data['applied'] == true;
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
          "${AppConfig.apiBaseUrl}/favorites_corp/corp?corp_id=$corpId");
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
            showIcon: !isWhiteText, // ✅ AI 분석(흰색 텍스트)에서는 아이콘 숨김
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
            showIcon: !isWhiteText, // ✅ AI 분석(흰색 텍스트)에서는 아이콘 숨김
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
            showIcon: !isWhiteText, // ✅ AI 분석(흰색 텍스트)에서는 아이콘 숨김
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

    // 파싱 실패 시 원본 텍스트 표시
    if (widgets.isEmpty) {
      return Text(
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
    bool isWhiteText = false,
    bool showIcon = true, // ✅ 아이콘 표시 여부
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
                    color: iconColor, // ✅ 강점, 주의점, 추천 색상 유지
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
        '${AppConfig.apiBaseUrl}/portfolio/download/${widget.userId}';

    debugPrint('[PORTFOLIO] Opening viewer for userId=${widget.userId}');
    debugPrint('[PORTFOLIO] API URL: $portfolioApiUrl');

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PortfolioViewerPage(
          userId: widget.userId.toString(),
          userName: _maskUserName(widget.userData['userName']?.toString()), // ✅ 이름 마스킹 처리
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

    final url = Uri.parse("${AppConfig.apiBaseUrl}/favorites_corp");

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

    // 직종 처리: 상위 항목 제거, 하위 항목만 표시
    String _jobFromTarget(Map<String, dynamic> data) {
      final rawJobs = data['userJobs'] ?? data['jobs'];
      debugPrint('[직종처리] rawJobs type: ${rawJobs.runtimeType}, value: $rawJobs');
      
      if (rawJobs == null) {
        debugPrint('[직종처리] rawJobs is null, returning "-"');
        return '-';
      }
      
      List<String> jobList = [];
      if (rawJobs is String) {
        try {
          final decoded = jsonDecode(rawJobs);
          if (decoded is List) {
            jobList = decoded.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
          } else {
            jobList = rawJobs.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          }
        } catch (_) {
          jobList = rawJobs.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        }
      } else if (rawJobs is List) {
        jobList = rawJobs.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
      }
      
      debugPrint('[직종처리] 파싱된 jobList: $jobList');
      
      if (jobList.isEmpty) {
        debugPrint('[직종처리] jobList is empty, returning "-"');
        return '-';
      }
      
      // 상위 항목 목록 (PopupSelectJob.categorizedItems의 키 목록)
      final parentCategories = [
        '서비스직', '사무직', '생산/기술직', 'IT/개발', '디자인', '영업/판매',
        '건설/건축', '의료/보건', '교육', '미디어', '전문직', '기타'
      ];
      
      // 각 직종에서 상위 항목 제거 처리
      final List<String> filteredJobs = [];
      for (final job in jobList) {
        debugPrint('[직종처리] 처리 중인 직종: "$job"');
        
        // 1. 정확히 상위 항목과 일치하는 경우 제거
        if (parentCategories.contains(job)) {
          debugPrint('[직종처리] 상위 항목으로 제거: "$job"');
          continue;
        }
        
        // 2. "상위항목 하위항목" 형식인 경우 하위 항목만 추출
        // 예: "IT/개발 웹개발" -> "웹개발"
        bool foundParent = false;
        for (final parent in parentCategories) {
          if (job.startsWith('$parent ')) {
            final childJob = job.substring(parent.length + 1).trim();
            if (childJob.isNotEmpty) {
              debugPrint('[직종처리] "$job" -> "$childJob" (상위 항목 "$parent" 제거)');
              filteredJobs.add(childJob);
              foundParent = true;
              break;
            }
          }
        }
        
        // 3. 상위 항목이 포함되지 않은 경우 그대로 추가
        if (!foundParent) {
          debugPrint('[직종처리] 그대로 추가: "$job"');
          filteredJobs.add(job);
        }
      }
      
      debugPrint('[직종처리] 최종 filteredJobs: $filteredJobs');
      
      if (filteredJobs.isEmpty) {
        debugPrint('[직종처리] filteredJobs is empty, returning "-"');
        return '-';
      }
      
      final result = filteredJobs.join(', ');
      debugPrint('[직종처리] 최종 결과: "$result"');
      return result;
    }
    
    final jobStr = _jobFromTarget(_user);
    debugPrint('[직종처리] 최종 jobStr: "$jobStr"');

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
                  // ✅ 최상단 이미지 (지원한 경우에만 표시, 미지원 시 블러 처리)
                  _buildConditionalImage(_user['userImage1']),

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
                        _buildTextItem("이름", _maskUserName(widget.userData['userName']?.toString())), // ✅ 이름 마스킹 처리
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
                    _buildConditionalImage(_user['userImage2']),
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
                    _buildConditionalImage(_user['userImage3']),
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
                    _buildConditionalImage(_user['userImage4']),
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
                    _buildConditionalImage(_user['userImage5']),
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
                  // ✅ 유리 효과 차트 + 상위 항목 통합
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
                    
                    // 매칭 점수 차트용 변수 (validScores가 있을 때만 사용)
                    final labels = validScores.isNotEmpty
                        ? validScores.keys.map<String>((k) => _prettyKey(k)).toList()
                        : <String>[];
                    final values = validScores.isNotEmpty
                        ? validScores.values.map<double>((v) => v.toDouble()).toList()
                        : <double>[];
                    
                    // 상위/하위 항목 계산 (validScores가 있을 때만)
                    final Map<String, num> scores = Map<String, num>.from(
                        widget.matchScore['detail'] ?? {});
                    final top3 = validScores.isNotEmpty ? _topN(scores, 3) : <MapEntry<String, num>>[];
                    final bottom2 = validScores.isNotEmpty ? _bottomN(scores, 2) : <MapEntry<String, num>>[];
                    
                    return Column(
                      children: [
                        // ✅ 외부 프레임: 가로 전체, 그라데이션 배경 (리퀴드 글래스) - 버튼 영역 끝까지
                        Container(
                          key: _matchScoreKey,
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 0), // 하단 margin 제거하여 버튼 영역까지 채움
                          padding: EdgeInsets.only(
                            top: 24,
                            bottom: 24 + _bottomButtonTotalHeight + MediaQuery.of(context).padding.bottom, // 버튼 영역 뒤까지 이어지도록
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
                              
                              return Stack(
                                clipBehavior: Clip.none,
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
                                          // 애니메이션 값을 연속적으로 증가하도록 수정 (반복 시에도 끊김 없음)
                                          final animValue = _ballAnimationController.value;
                                          // 무리수 주파수를 사용하여 패턴이 반복되지 않도록 함
                                          final t = animValue * 2 * pi * 100.0; // 큰 배수로 확장하여 긴 주기 생성
                                          
                                          // Lissajous 곡선과 여러 파형을 조합하여 다양한 방향으로 이동
                                          // 가로, 세로, 대각선 등 다양한 방향으로 자연스럽게 전환
                                          
                                          // X축: 여러 주파수를 조합하여 가로, 대각선 이동 (무리수 주파수 사용)
                                          final xWave1 = sin(t * 0.3 + 0.5 + animValue * 10.0) * 0.4; // 느린 가로 이동 + 연속성 보장
                                          final xWave2 = cos(t * 0.7 + 1.2 + animValue * 15.0) * 0.3; // 중간 속도
                                          final xWave3 = sin(t * 1.1 + 2.1 + animValue * 20.0) * 0.2; // 빠른 미세 조정
                                          final xWave4 = cos(t * 0.5 + 3.4 + animValue * 25.0) * 0.1; // 추가 부드러움
                                          
                                          // Y축: 다른 주파수로 세로, 대각선 이동 (무리수 주파수 사용)
                                          final yWave1 = cos(t * 0.4 + 0.8 + animValue * 12.0) * 0.4; // 느린 세로 이동 + 연속성 보장
                                          final yWave2 = sin(t * 0.6 + 1.5 + animValue * 18.0) * 0.3; // 중간 속도
                                          final yWave3 = cos(t * 0.9 + 2.8 + animValue * 22.0) * 0.2; // 빠른 미세 조정
                                          final yWave4 = sin(t * 0.55 + 4.2 + animValue * 28.0) * 0.1; // 추가 부드러움
                                          
                                          // Lissajous 곡선 효과 (대각선 이동)
                                          final lissajousX = sin(t * 0.8 + 0.3 + animValue * 30.0) * 0.15;
                                          final lissajousY = cos(t * 0.8 + 0.3 + animValue * 30.0) * 0.15;
                                          
                                          // 모든 파형을 합산하여 0.0 ~ 1.0 범위로 정규화
                                          final xSum = xWave1 + xWave2 + xWave3 + xWave4 + lissajousX;
                                          final ySum = yWave1 + yWave2 + yWave3 + yWave4 + lissajousY;
                                          
                                          // -1.0 ~ 1.0 범위를 0.0 ~ 1.0으로 변환 (구석까지 이동)
                                          final baseX = ((xSum + 1.0) / 2.0).clamp(0.0, 1.0);
                                          final baseY = ((ySum + 1.0) / 2.0).clamp(0.0, 1.0);
                                          
                                          // 공들의 정보 (색상, 기본 크기, 오프셋)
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
                                          
                                          // 회전 효과를 위한 각도 계산 (각 공마다 다른 속도)
                                          final rotationAngle = t * (0.5 + index * 0.3);
                                          
                                          // 크기 변화 애니메이션 (한 개가 커지면 다른 2개가 작아지게)
                                          // sin 파형을 사용하여 0~1 사이를 순환
                                          final sizePhase = (sin(t * 0.5 + index * (2 * pi / 3)) + 1) / 2; // 0~1 범위
                                          // 현재 공의 크기: sizePhase가 1에 가까울수록 크게
                                          final currentSizeMultiplier = 0.7 + (sizePhase * 0.6); // 0.7 ~ 1.3 배
                                          final ballSize = baseSize * currentSizeMultiplier;
                                          
                                          // 중심 위치에서 약간씩 오프셋을 추가하여 합쳐진 느낌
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
                                  // ✅ 글래스 프레임들 (Column으로 세로 배치) - 앞에 배치
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      // ✅ 1. 매칭 점수 (글래스 프레임) - validScores가 있을 때만 표시
                                      if (validScores.isNotEmpty)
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
                                                  animation: _chartAnimation, // ✅ 차트 애니메이션 전달
                                                ),
                                              ),
                                              const SizedBox(height: 28),
                                              // 상위 항목 Top 3개 (리퀴드 글래스 스타일)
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
                                                  // 하위 항목 (리퀴드 글래스 스타일)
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
                                      // ✅ 매칭 점수가 없을 때 안내 메시지
                                      if (validScores.isEmpty) ...[
                                        GlassFrameWithRefraction(
                                          padding: const EdgeInsets.all(20),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              _SlideDownText(
                                                animation: _textAnimation,
                                                delay: 0.0,
                                                child: Padding(
                                                  padding: const EdgeInsets.only(bottom: 16),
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
                                              ClipRRect(
                                                borderRadius: BorderRadius.circular(8),
                                                child: BackdropFilter(
                                                  filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                                                  child: Container(
                                                    padding: const EdgeInsets.all(16),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white.withOpacity(0.15),
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                    child: Row(
                                                      children: [
                                                        Icon(Icons.info_outline, color: Colors.white.withOpacity(0.9), size: 20),
                                                        const SizedBox(width: 8),
                                                        Expanded(
                                                          child: Text(
                                                            "매칭 정보가 없습니다.\n기업 정보를 입력하면 매칭 점수를 확인할 수 있습니다.",
                                                            style: TextStyle(
                                                              fontSize: 13.sp,
                                                              color: Colors.white,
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
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 20),
                                      ],
                              const SizedBox(height: 20),
                              // ✅ 2. AI 분석 (글래스 프레임) - 항상 표시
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
                              const SizedBox(height: 20),
                              // ✅ 3. 관상 분석 (글래스 프레임) - 항상 표시
                              GlassFrameWithRefraction(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // 관상 분석 타이틀
                                        _SlideDownText(
                                          animation: _textAnimation,
                                          delay: 0.2,
                                          child: Padding(
                                            padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      "관상 분석",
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
                                        // 관상 분석 내용
                                        Builder(
                      builder: (_) {
                        if (faceScore != null && faceComment != null) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 총점 표시 (게이지 바)
                              Row(
                                children: [
                                                      Text(
                                    "업무 적합도",
                                    style: TextStyle(
                                                          fontSize: 16.sp,
                                      fontWeight: FontWeight.w600,
                                                          color: Colors.white,
                                                          shadows: [
                                                            Shadow(
                                                              color: Colors.black.withOpacity(0.3),
                                                              blurRadius: 4,
                                                              offset: const Offset(0, 1),
                                                            ),
                                                          ],
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    "$faceScore점",
                                    style: TextStyle(
                                                          fontSize: 18.sp,
                                      fontWeight: FontWeight.bold,
                                      color: faceScore! >= 80 ? const Color(0xFF4CAF50)
                                          : faceScore! >= 60 ? const Color(0xFFFF9800)
                                          : const Color(0xFFF44336),
                                                          shadows: [
                                                            Shadow(
                                                              color: Colors.black.withOpacity(0.3),
                                                              blurRadius: 4,
                                                              offset: const Offset(0, 1),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      // ▼ 버튼
                                                      GestureDetector(
                                                        onTap: () {
                                                          setState(() {
                                                            _showFaceDetail = !_showFaceDetail;
                                                          });
                                                        },
                                                        child: Icon(
                                                          _showFaceDetail ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                                                          color: Colors.white,
                                                          size: 24,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                                                  // 게이지 바 (출렁거리는 애니메이션)
                                                  AnimatedBuilder(
                                                    animation: _gaugeAnimation,
                                                    builder: (context, child) {
                                                      // 출렁거리는 효과를 위한 값 계산
                                                      final baseValue = faceScore!.toDouble() / 100.0;
                                                      final elasticValue = _gaugeAnimation.value;
                                                      // ElasticOut 효과로 출렁거림 (더 자연스러운 효과)
                                                      final overshoot = 1.0 - elasticValue;
                                                      final bounce = sin(overshoot * pi * 3) * 0.08 * overshoot;
                                                      final animatedValue = (baseValue * elasticValue + bounce).clamp(0.0, min(1.0, baseValue * 1.1)).toDouble();
                                                      
                                                      return ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                                          value: animatedValue,
                                  minHeight: 8,
                                                          backgroundColor: Colors.white.withOpacity(0.2),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    faceScore! >= 80 ? const Color(0xFF4CAF50)
                                        : faceScore! >= 60 ? const Color(0xFFFF9800)
                                        : const Color(0xFFF44336),
                                  ),
                                ),
                                                      );
                                                    },
                              ),
                                                  // 항목별 점수 (버튼 클릭 시 표시)
                                                  if (_showFaceDetail && faceDetailScores != null) ...[
                              const SizedBox(height: 16),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: faceDetailScores!.entries.map((e) {
                                    final maxScore = e.key == '눈' ? 25
                                        : e.key == '얼굴형' ? 20
                                        : e.key == '입술' || e.key == '코' ? 15
                                        : 10;
                                    final percentage = (e.value / maxScore * 100).round();
                                                        return ClipRRect(
                                                          borderRadius: BorderRadius.circular(16),
                                                          child: BackdropFilter(
                                                            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                                                            child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                                                color: percentage >= 70 
                                                                    ? const Color(0xFF4CAF50).withOpacity(0.3)
                                                                    : percentage >= 50 
                                                                    ? const Color(0xFFFF9800).withOpacity(0.3)
                                                                    : const Color(0xFFF44336).withOpacity(0.3),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: percentage >= 70 ? const Color(0xFF4CAF50)
                                              : percentage >= 50 ? const Color(0xFFFF9800)
                                              : const Color(0xFFF44336),
                                                                  width: 1,
                                        ),
                                      ),
                                      child: Text(
                                        "${e.key} ${e.value}",
                                        style: TextStyle(
                                                                  fontSize: 12.sp,
                                                                  color: Colors.white,
                                                                  fontWeight: FontWeight.w600,
                                                                  shadows: [
                                                                    Shadow(
                                                                      color: Colors.black.withOpacity(0.3),
                                                                      blurRadius: 2,
                                                                      offset: const Offset(0, 1),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                                    const SizedBox(height: 16),
                                                  ],
                                                  const SizedBox(height: 16),
                                                  // 세부 분석 (기존 요약만 표시)
                                                  if (faceDetailScores != null) ...[
                                                    Text(
                                                      "세부 분석",
                                                      style: TextStyle(
                                                        fontSize: 15.sp,
                                                        fontWeight: FontWeight.w600,
                                                        color: Colors.white,
                                                        shadows: [
                                                          Shadow(
                                                            color: Colors.black.withOpacity(0.3),
                                                            blurRadius: 4,
                                                            offset: const Offset(0, 1),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                const SizedBox(height: 12),
                              ],
                              // 상세 분석 결과
                              if (faceDetailAnalysis != null && faceDetailAnalysis!.isNotEmpty) ...[
                                                    ClipRRect(
                                                      borderRadius: BorderRadius.circular(8),
                                                      child: BackdropFilter(
                                                        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                                                        child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                                            color: Colors.white.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    faceDetailAnalysis!,
                                                            style: TextStyle(
                                                              fontSize: 13.sp,
                                                              color: Colors.white,
                                      height: 1.4,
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
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              // 코멘트
                                                  ClipRRect(
                                                    borderRadius: BorderRadius.circular(8),
                                                    child: BackdropFilter(
                                                      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                                                      child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                                          color: faceScore! >= 80 
                                                              ? const Color(0xFF4CAF50).withOpacity(0.2)
                                                              : faceScore! >= 60 
                                                              ? const Color(0xFFFF9800).withOpacity(0.2)
                                                              : const Color(0xFFF44336).withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  faceComment!,
                                  style: TextStyle(
                                                            fontSize: 13.sp,
                                                            color: Colors.white,
                                    height: 1.5,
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
                                ),
                              ),
                            ],
                          );
                        } else {
                                              return ClipRRect(
                                                borderRadius: BorderRadius.circular(8),
                                                child: BackdropFilter(
                                                  filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                                                  child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                                                      color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                                                    child: Row(
                              children: [
                                                        Icon(Icons.info_outline, color: Colors.white.withOpacity(0.9), size: 20),
                                                        const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    "관상을 파악할 수 없습니다.\n정면 사진이 필요합니다.",
                                                            style: TextStyle(
                                                              fontSize: 13.sp,
                                                              color: Colors.white,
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
                                                    ),
                                                  ),
                            ),
                          );
                        }
                      },
                    ),
                                      ],
                                    ),
                              ),
                                    ],
                                  ),
                                ],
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

  // ✅ 조건부 이미지 빌드 (지원한 경우에만 이미지 표시, 미지원 시 블러 처리)
  Widget _buildConditionalImage(String? imageUrl) {
    // 이미지 URL이 없으면 기본 이미지 표시
    if (imageUrl == null || imageUrl.isEmpty) {
      return SizedBox(
        width: double.infinity,
        height: 550,
        child: Container(
          color: Colors.grey[300],
          alignment: Alignment.center,
          child: Image.asset(
            'assets/icon_img/match/no_img_user.png',
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    // 유저가 이 기업에 지원한 경우에만 실제 이미지 표시
    if (hasUserApplied) {
      return _buildImage(imageUrl);
    }

    // 미지원 시 블러 처리된 이미지 표시
    return SizedBox(
      width: double.infinity,
      height: 550,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 블러 처리된 이미지
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: WatermarkedNetworkImage(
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
            ),
          ),
          // 안내 메시지 오버레이
          Container(
            color: Colors.black.withOpacity(0.3),
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 48,
                  color: Colors.white.withOpacity(0.9),
                ),
                const SizedBox(height: 12),
                Text(
                  '지원한 유저만 사진을 볼 수 있습니다',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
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
    dynamic rawCareer = _user['user_career'];
    
    debugPrint('[경력섹션] ========== 경력 데이터 추적 시작 ==========');
    debugPrint('[경력섹션] _user keys: ${_user.keys.toList()}');
    debugPrint('[경력섹션] user_career: ${_user['user_career']} (type: ${_user['user_career']?.runtimeType})');
    debugPrint('[경력섹션] career: ${_user['career']} (type: ${_user['career']?.runtimeType})');
    debugPrint('[경력섹션] job_experience: ${_user['job_experience']} (type: ${_user['job_experience']?.runtimeType})');
    debugPrint('[경력섹션] careerCount: ${_user['careerCount']}');

    // career 필드도 확인 (백엔드에서 user_career 테이블 데이터)
    if (rawCareer == null || (rawCareer is List && rawCareer.isEmpty)) {
      debugPrint('[경력섹션] user_career가 없거나 비어있음, career 필드 확인');
      rawCareer = _user['career'];
    }

    // 둘 다 없으면 job_experience 확인 (user_keywords 테이블 데이터)
    if (rawCareer == null || (rawCareer is List && rawCareer.isEmpty)) {
      debugPrint('[경력섹션] career도 없거나 비어있음, job_experience 필드 확인');
      rawCareer = _user['job_experience'];
    }

    debugPrint('[경력섹션] 최종 rawCareer type: ${rawCareer.runtimeType}');
    debugPrint('[경력섹션] 최종 rawCareer value: $rawCareer');

    if (rawCareer != null) {
      debugPrint('[경력섹션] rawCareer가 null이 아님, 파싱 시작');
      
      if (rawCareer is List) {
        debugPrint('[경력섹션] rawCareer는 List 타입, 길이: ${rawCareer.length}');
        // 이미 List인 경우
        careerList = rawCareer
            .asMap()
            .entries
            .map((entry) {
              final index = entry.key;
              final item = entry.value;
              debugPrint('[경력섹션] List[$index] type: ${item.runtimeType}, value: $item');
              
              if (item is Map) {
                final map = Map<String, dynamic>.from(item);
                debugPrint('[경력섹션] List[$index] 파싱 성공: company=${map['company']}, task=${map['task']}, duration=${map['duration']}');
                return map;
              } else if (item is String && item.trim().isNotEmpty) {
                // 문자열인 경우 JSON 파싱 시도
                try {
                  final decoded = jsonDecode(item);
                  if (decoded is Map) {
                    final map = Map<String, dynamic>.from(decoded);
                    debugPrint('[경력섹션] List[$index] JSON 파싱 성공: company=${map['company']}, task=${map['task']}, duration=${map['duration']}');
                    return map;
                  }
                } catch (e) {
                  debugPrint('[경력섹션] List[$index] JSON 파싱 실패: $e');
                }
              }
              debugPrint('[경력섹션] List[$index] 파싱 실패, 빈 Map 반환');
              return <String, dynamic>{};
            })
            .where((item) {
              final hasCompany = item['company']?.toString().trim().isNotEmpty == true;
              final hasTask = item['task']?.toString().trim().isNotEmpty == true;
              final hasDuration = item['duration']?.toString().trim().isNotEmpty == true;
              final isValid = item.isNotEmpty && (hasCompany || hasTask || hasDuration);
              debugPrint('[경력섹션] 필터링: company=$hasCompany, task=$hasTask, duration=$hasDuration, isValid=$isValid');
              return isValid;
            })
            .toList();
      } else if (rawCareer is String && rawCareer.trim().isNotEmpty) {
        debugPrint('[경력섹션] rawCareer는 String 타입, JSON 파싱 시도');
        // JSON 문자열인 경우 파싱
        try {
          final decoded = jsonDecode(rawCareer);
          debugPrint('[경력섹션] JSON 파싱 성공, type: ${decoded.runtimeType}');
          
          if (decoded is List) {
            debugPrint('[경력섹션] decoded는 List, 길이: ${decoded.length}');
            careerList = decoded
                .asMap()
                .entries
                .map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  debugPrint('[경력섹션] decoded[$index]: $item');
                  
                  if (item is Map) {
                    final map = Map<String, dynamic>.from(item);
                    debugPrint('[경력섹션] decoded[$index] 파싱 성공: company=${map['company']}, task=${map['task']}, duration=${map['duration']}');
                    return map;
                  }
                  return <String, dynamic>{};
                })
                .where((item) =>
                    item.isNotEmpty &&
                    (item['company']?.toString().trim().isNotEmpty == true ||
                     item['task']?.toString().trim().isNotEmpty == true ||
                     item['duration']?.toString().trim().isNotEmpty == true))
                .toList();
          } else if (decoded is Map) {
            debugPrint('[경력섹션] decoded는 Map (단일 경력 객체)');
            // 단일 경력 객체인 경우
            final map = Map<String, dynamic>.from(decoded);
            debugPrint('[경력섹션] 단일 경력: company=${map['company']}, task=${map['task']}, duration=${map['duration']}');
            careerList = [map];
          }
        } catch (e) {
          debugPrint('[경력섹션] JSON 파싱 실패: $e');
          debugPrint('[경력섹션] rawCareer 문자열: $rawCareer');
        }
      } else if (rawCareer is Map) {
        debugPrint('[경력섹션] rawCareer는 Map 타입 (단일 경력 객체)');
        // 단일 경력 객체인 경우
        final map = Map<String, dynamic>.from(rawCareer);
        debugPrint('[경력섹션] 단일 경력: company=${map['company']}, task=${map['task']}, duration=${map['duration']}');
        careerList = [map];
      } else {
        debugPrint('[경력섹션] 알 수 없는 타입: ${rawCareer.runtimeType}');
      }
    } else {
      debugPrint('[경력섹션] rawCareer가 null입니다');
    }

    debugPrint('[경력섹션] ========== 파싱 완료 ==========');
    debugPrint('[경력섹션] 파싱된 경력 수: ${careerList.length}');
    if (careerList.isNotEmpty) {
      for (int i = 0; i < careerList.length; i++) {
        debugPrint('[경력섹션] 경력[$i]: company=${careerList[i]['company']}, task=${careerList[i]['task']}, duration=${careerList[i]['duration']}');
      }
    } else {
      debugPrint('[경력섹션] ⚠️ 경력 리스트가 비어있습니다!');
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
    debugPrint('[경력항목] ========== 경력 항목 빌드 시작 ==========');
    debugPrint('[경력항목] career 전체: $career');
    debugPrint('[경력항목] career keys: ${career.keys.toList()}');
    
    // null이나 빈 문자열 체크
    final companyRaw = career['company'];
    debugPrint('[경력항목] companyRaw: $companyRaw (type: ${companyRaw.runtimeType})');
    final company = (companyRaw != null && companyRaw.toString().trim().isNotEmpty) 
        ? companyRaw.toString().trim() 
        : null;
    debugPrint('[경력항목] company 최종: $company');
    
    final taskRaw = career['task'];
    debugPrint('[경력항목] taskRaw: $taskRaw (type: ${taskRaw.runtimeType})');
    final task = (taskRaw != null && taskRaw.toString().trim().isNotEmpty) 
        ? taskRaw.toString().trim() 
        : null;
    debugPrint('[경력항목] task 최종: $task');
    
    final durationRaw = career['duration'];
    debugPrint('[경력항목] durationRaw: $durationRaw (type: ${durationRaw.runtimeType})');
    final durationStr = (durationRaw != null && durationRaw.toString().trim().isNotEmpty) 
        ? durationRaw.toString().trim() 
        : null;
    debugPrint('[경력항목] durationStr 최종: $durationStr');

    // duration에 개월 수 추가 (예: "2000. 01. 24 ~ 2000. 01. 28" -> "2000. 01. 24 ~ 2000. 01. 28 (0개월)")
    String? displayDuration = durationStr;
    if (durationStr != null && durationStr != '-' && !durationStr.contains('재직 중') && !durationStr.contains('재직중')) {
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
            child: SingleChildScrollView(
              child: content,
            ),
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
class _FlRadarChart extends StatelessWidget {
  final List<String> labels;
  final List<double> values;
  final Animation<double>? animation; // ✅ 외부 애니메이션 값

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

    // ✅ 동심원 그리드 (리퀴드 글래스 스타일 - 더 명확한 그리드)
    final gridCirclePaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white.withOpacity(0.4)
      ..strokeWidth = 1.5;

    // 동심원 5개 레벨
    for (int level = 1; level <= 5; level++) {
      final r = radius * (level / 5);
      canvas.drawCircle(center, r, gridCirclePaint);
    }

    // ✅ 데이터 경로 생성 (애니메이션 적용 - 포인트 순차적으로 찍기)
    final dataPoints = <Offset>[];
    
    // 각 포인트가 순차적으로 나타나도록 애니메이션
    final pointCount = values.length;
    final pointAnimationRatio = 0.4; // 포인트 찍기 시간 비율
    final lineAnimationRatio = 0.4; // 선 연결 시간 비율
    final fillAnimationRatio = 0.2; // 색 채우기 시간 비율 (선이 완전히 그려진 후)
    
    // 포인트 찍기 단계
    for (int i = 0; i < values.length; i++) {
      final value = (values[i] / 10).clamp(0.0, 1.0); // 0-10 범위를 0-1로 정규화
      final angleOffset = angle * i - pi / 2;
      
      // 포인트별 애니메이션 진행도 계산 (순차적으로 나타남)
      final pointStartTime = (i / pointCount) * pointAnimationRatio;
      final pointEndTime = pointStartTime + (1.0 / pointCount) * pointAnimationRatio;
      final pointProgress = animationValue < pointStartTime 
          ? 0.0 
          : animationValue > pointEndTime 
              ? 1.0 
              : (animationValue - pointStartTime) / (pointEndTime - pointStartTime);
      
      final x = center.dx + radius * value * pointProgress * cos(angleOffset);
      final y = center.dy + radius * value * pointProgress * sin(angleOffset);
      final point = Offset(x, y);
      dataPoints.add(point);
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

    // ✅ RadialGradient 적용 (선이 완전히 그려진 후 중앙부터 색이 퍼지는 효과)
    final lineProgress = animationValue > pointAnimationRatio 
        ? ((animationValue - pointAnimationRatio) / lineAnimationRatio).clamp(0.0, 1.0)
        : 0.0;
    
    // 선이 완전히 그려진 후 (lineProgress >= 1.0)에만 색 채우기
    final lineCompleteTime = pointAnimationRatio + lineAnimationRatio; // 선이 완전히 그려진 시점
    
    if (lineProgress >= 1.0 && dataPoints.length > 2) {
      // 중앙부터 퍼지는 애니메이션 (선이 완전히 그려진 후 시작)
      // 선이 완전히 그려진 후부터 색이 채워지기 시작
      double fillProgress = 0.0;
      if (animationValue >= lineCompleteTime) {
        // 선이 완전히 그려진 후 남은 시간 동안 색이 채워짐
        fillProgress = ((animationValue - lineCompleteTime) / fillAnimationRatio).clamp(0.0, 1.0);
      }
      
      // 선이 완전히 그려졌으면 최소한 기본 색상 표시 (fillProgress가 0이어도)
      final effectiveFillProgress = fillProgress > 0 ? fillProgress : 1.0;
      
      // 색 채우기
      if (effectiveFillProgress > 0) {
        final gradient = RadialGradient(
          center: Alignment.center,
          radius: 1.0,
          colors: [
            const Color(0xFF60A5FA).withOpacity(0.5 * effectiveFillProgress), // 밝은 파란색 (가운데)
            const Color(0xFF93C5FD).withOpacity(0.4 * effectiveFillProgress), // 연한 파란색
            const Color(0xFFBFDBFE).withOpacity(0.3 * effectiveFillProgress), // 매우 연한 파란색 (바깥)
          ],
          stops: const [0.0, 0.5, 1.0],
        );

        final fillPaint = Paint()
          ..shader = gradient.createShader(
            Rect.fromCircle(center: center, radius: radius),
          )
          ..style = PaintingStyle.fill;

        // 완전히 닫힌 경로만 채우기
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

    // ✅ 레이블 표시 (더 나은 위치와 스타일)
    for (int i = 0; i < labels.length; i++) {
      final labelAngle = angle * i - pi / 2;
      // 레이블을 차트 바깥쪽에 배치 (더 넓은 간격)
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
          // ✅ 배경 확대 효과 (유리 확대경 효과)
          Positioned.fill(
            child: Transform.scale(
              scale: 1.05, // 약간 확대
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
          // ✅ 빛 굴절 효과 (무지개 그라데이션)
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

/// ✅ 빛 굴절 페인터 (무지개 효과)
class _RefractionPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 대각선 무지개 그라데이션
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.transparent,
          const Color(0xFF9C27B0).withOpacity(0.15), // 보라색
          const Color(0xFF2196F3).withOpacity(0.2), // 파란색
          const Color(0xFF00BCD4).withOpacity(0.15), // 청록색
          Colors.transparent,
        ],
        stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
      ).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      )
      ..style = PaintingStyle.fill;

    // 대각선 경로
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

    // 추가 하이라이트 (상단 왼쪽)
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
  final double delay; // 지연 시간 (0.0 ~ 1.0)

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
