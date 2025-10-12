import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
import 'components/top_navigation_bar_nomal_form_main.dart';
import 'components/bottom_nv.dart';
import 'widgets/rainbow_loading_ring.dart';
import 'widgets/safe_network_image.dart';
import 'daily_match_success_popup.dart';
import 'daily_work_corp.dart';
import 'popup/msgbox.dart';
import 'profile_corp.dart';

class DailyJobMatchCorp extends StatefulWidget {
  final String? corpId;

  const DailyJobMatchCorp({
    Key? key,
    this.corpId,
  }) : super(key: key);

  @override
  State<DailyJobMatchCorp> createState() => _DailyJobMatchCorpState();
}

class _DailyJobMatchCorpState extends State<DailyJobMatchCorp>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // 기업 기본 정보
  String? currentCorpId;
  String corpName = '';
  String corpImage = '';
  String address = '';
  String representativeName = '';
  String businessType = '';

  // corp_target에서 가져온 기존 조건
  List<String> existingJobs = [];
  List<String> existingLocations = [];
  String existingPay = '';
  String existingWorkType = '';

  // 선택된 매칭 직무
  String selectedJobCategory = '상관없어요'; // '상관없어요' 또는 직무명
  String? selectedJob;
  String matchSummary = ''; // summary 입력 필드
  
  // 추가 매칭 조건
  String hopePay = ''; // 희망 급여
  int minimumWage = 10030; // 2025년 최저시급
  String payType = '시급'; // 급여 타입: 시급, 일급, 건당
  int workHours = 0; // 근무 시간 (0~24시간)
  
  // 급여 입력 컨트롤러
  final TextEditingController _payController = TextEditingController();
  final FocusNode _payFocusNode = FocusNode();

  // 로딩 상태
  bool isLoading = true;
  bool isMatching = false;
  bool hasCorpInfo = false;

  // 조건 완성도
  bool isConditionComplete = false;

  // 매칭 진행 상태
  bool isMatchInProgress = false;
  DateTime? matchStartTime;
  Timer? matchTimer;

  // 스크롤 상태
  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _initialize();
    
    // 급여 입력 포커스 리스너
    _payFocusNode.addListener(() {
      setState(() {}); // 포커스 변경 시 UI 업데이트
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    _payController.dispose();
    _payFocusNode.dispose();
    matchTimer?.cancel();
    super.dispose();
  }

  Future<void> _initialize() async {
    await _loadCorpId();
    if (currentCorpId != null && currentCorpId!.isNotEmpty) {
      await _loadAllData();
    } else {
      setState(() => isLoading = false);
    }
  }

  Future<void> _loadCorpId() async {
    if (widget.corpId != null) {
      currentCorpId = widget.corpId;
    } else {
      final prefs = await SharedPreferences.getInstance();
      currentCorpId = prefs.getString('corpId');
    }
  }

  Future<void> _loadAllData() async {
    await _loadCorpData();
    await _loadExistingConditions();
    _checkConditions();
    _checkCorpInfo();
    await _checkMatchInProgress();
    setState(() => isLoading = false);
  }

  /// 매칭 진행 중인지 확인
  Future<void> _checkMatchInProgress() async {
    try {
      print('=== 매칭 상태 확인 시작 (Corp) ===');
      print('corpId: $currentCorpId');

      final response = await http.get(
        Uri.parse('http://15.165.253.125:3000/daily_match/check_status?corpId=$currentCorpId&userType=corp'),
      );

      print('check_status Response status: ${response.statusCode}');
      print('check_status Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));

        print('matchState: ${data['matchState']}');
        print('working: ${data['working']}');
        print('pay_state: ${data['pay_state']}');
        print('isInProgress: ${data['isInProgress']}');
        print('matchData: ${data['matchData']}');

        // 작업 페이지 바텀시트 표시 조건:
        // 1. match_state가 'complete' (매칭 완료)
        // 2. working이 'start' (작업 시작) 또는 'end' (작업 종료)
        // 3. pay_state가 'complete'가 아닌 경우 (페이 완료되면 바텀시트 불필요)
        if (data['matchState'] == 'complete' &&
            data['matchData'] != null &&
            (data['working'] == 'start' || data['working'] == 'end') &&
            data['pay_state'] != 'complete') {
          print('✅ 작업 진행 중 상태 감지! 바텀시트 표시 예약');
          print('working: ${data['working']}, pay_state: ${data['pay_state']}');

          // 페이지 로드 후 바텀시트 표시
          WidgetsBinding.instance.addPostFrameCallback((_) {
            print('PostFrameCallback 실행, mounted: $mounted');
            if (mounted) {
              print('바텀시트 표시 시작 - matchId: ${data['matchData']['matchId']}');
              showDailyWorkCorpBottomSheet(
                context,
                data['matchData']['matchId'],
                data['matchData'],
              );
              print('바텀시트 표시 완료');
            } else {
              print('❌ mounted가 false여서 바텀시트 표시 불가');
            }
          });
        } else if (data['isInProgress'] == true) {
          print('매칭 대기 중 상태');
          setState(() {
            isMatchInProgress = true;
            matchStartTime = DateTime.parse(data['startTime']);
            _startMatchTimer();
          });
        } else {
          print('매칭 없음 또는 작업 완료됨');
        }
      }
    } catch (e, stackTrace) {
      print('❌ 매칭 상태 확인 실패: $e');
      print('Stack trace: $stackTrace');
      debugPrint('매칭 상태 확인 실패: $e');
    }
  }

  /// 매칭 타이머 시작
  void _startMatchTimer() {
    matchTimer?.cancel();
    matchTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (matchStartTime != null) {
        final elapsed = DateTime.now().difference(matchStartTime!);
        if (elapsed.inMinutes >= 5) {
          // 5분 경과 시 자동 취소
          _cancelMatch();
        } else {
          setState(() {});
        }
      }
    });
  }

  /// 매칭 취소
  Future<void> _cancelMatch() async {
    try {
      final response = await http.post(
        Uri.parse('http://15.165.253.125:3000/daily_match/cancel'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'corpId': currentCorpId,
          'userType': 'corp',
        }),
      );

      if (response.statusCode == 200) {
        setState(() {
          isMatchInProgress = false;
          matchStartTime = null;
          matchTimer?.cancel();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('매칭이 취소되었습니다.')),
        );
      }
    } catch (e) {
      debugPrint('매칭 취소 실패: $e');
    }
  }

  /// 매칭 진행 시간 포맷
  String _getMatchElapsedTime() {
    if (matchStartTime == null) return '00:00';
    final elapsed = DateTime.now().difference(matchStartTime!);
    final minutes = elapsed.inMinutes;
    final seconds = elapsed.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// 기업 정보 완성도 체크
  void _checkCorpInfo() {
    hasCorpInfo = corpName.isNotEmpty &&
                  representativeName.isNotEmpty &&
                  address.isNotEmpty &&
                  businessType.isNotEmpty;

    // 🔍 디버깅 로그
    debugPrint('========== 진입 조건 체크 ==========');
    debugPrint('corpName.isNotEmpty: ${corpName.isNotEmpty} (값: "$corpName")');
    debugPrint('representativeName.isNotEmpty: ${representativeName.isNotEmpty} (값: "$representativeName")');
    debugPrint('address.isNotEmpty: ${address.isNotEmpty} (값: "$address")');
    debugPrint('businessType.isNotEmpty: ${businessType.isNotEmpty} (값: "$businessType")');
    debugPrint('hasCorpInfo: $hasCorpInfo');
    debugPrint('===================================');
  }

  /// 기업 기본 정보 로드
  Future<void> _loadCorpData() async {
    try {
      final response = await http.get(
        Uri.parse('http://15.165.253.125:3000/company/$currentCorpId'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));

        if (mounted) {
          setState(() {
            corpName = data['business_name'] ?? '기업명 없음';
            address = data['address'] ?? '';
            representativeName = data['representative_name'] ?? '';
            businessType = data['business_type'] ?? '';
          });

          // 🔍 디버깅 로그
          debugPrint('========== Corp 정보 로드 ==========');
          debugPrint('corpName: "$corpName"');
          debugPrint('address: "$address"');
          debugPrint('representativeName: "$representativeName"');
          debugPrint('businessType: "$businessType"');
          debugPrint('===================================');
        }

        // 기업 이미지 가져오기
        await _loadCorpImage();
      }
    } catch (e) {
      debugPrint('기업 정보 로드 실패: $e');
    }
  }

  /// 기업 프로필 이미지 로드
  Future<void> _loadCorpImage() async {
    try {
      final response = await http.get(
        Uri.parse(
            'http://15.165.253.125:3000/uploaded_images_corp?corp_id=$currentCorpId'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> images =
            jsonDecode(utf8.decode(response.bodyBytes));
        if (images.isNotEmpty && mounted) {
          setState(() {
            corpImage = images[0]['image_url'] ?? '';
          });
        }
      }
    } catch (e) {
      debugPrint('기업 이미지 로드 실패: $e');
    }
  }

  /// corp_target에서 기존 조건 확인
  Future<void> _loadExistingConditions() async {
    try {
      final response = await http.get(
        Uri.parse(
            'http://15.165.253.125:3000/corp_target?corp_id=$currentCorpId'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));

        if (data.isNotEmpty && mounted) {
          final target = data[0];

          setState(() {
            existingJobs = _parseList(target['jobs']);
            existingLocations = _parseList(target['locations']);
            existingPay = target['pay'] ?? '';
            existingWorkType = _parseList(target['work_types']).join(', ');

            // 기존 데이터가 있으면 조건 완성
            isConditionComplete = existingJobs.isNotEmpty;

            // 첫 번째 직무를 기본 선택
            if (existingJobs.isNotEmpty) {
              selectedJob = existingJobs[0];
            }
          });
        }
      }
    } catch (e) {
      debugPrint('기존 조건 로드 실패: $e');
    }
  }

  /// JSON 문자열 또는 배열을 List<String>으로 파싱
  List<String> _parseList(dynamic value) {
    if (value == null) return [];

    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }

    if (value is String) {
      try {
        if (value.trim().startsWith('[')) {
          final decoded = jsonDecode(value);
          if (decoded is List) {
            return decoded.map((e) => e.toString()).toList();
          }
        }
        return value.split(',').map((s) => s.trim()).toList();
      } catch (e) {
        return [value];
      }
    }

    return [];
  }

  /// 조건 완성도 확인
  void _checkConditions() {
    setState(() {
      isConditionComplete = selectedJobCategory.isNotEmpty &&
          address.isNotEmpty &&
          (hopePay.isNotEmpty || hopePay == 'minimum');
    });
  }

  /// 매칭 시작
  Future<void> _startMatching() async {
    if (!isConditionComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('매칭 조건을 먼저 선택해주세요.')),
      );
      return;
    }

    setState(() => isMatching = true);

    try {
      // 3초 대기 (로딩 애니메이션)
      await Future.delayed(const Duration(seconds: 3));

      final response = await http.post(
        Uri.parse('http://15.165.253.125:3000/daily_match/corp'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({
          'corpId': currentCorpId,
          'selectedJob': selectedJobCategory == '상관없어요' ? null : selectedJobCategory,
          'address': address,
          'pay': hopePay == 'minimum' ? '10030' : hopePay, // 최저시급은 10030으로 변환
          'payType': payType, // 급여 타입 추가
          'workHours': workHours, // 근무 시간 추가
          'summary': matchSummary.isEmpty ? null : matchSummary,
        }),
      );

      if (response.statusCode == 200) {
        final matchData = jsonDecode(utf8.decode(response.bodyBytes));

        setState(() {
          isMatching = false;
          isMatchInProgress = true;
          matchStartTime = DateTime.now();
        });

        // 매칭 타이머 시작
        _startMatchTimer();

        // 매칭 성공 팝업 표시
        _showMatchSuccessPopup(matchData);
      } else if (response.statusCode == 409) {
        setState(() => isMatching = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('오늘은 이미 매칭을 진행했습니다.')),
        );
      } else {
        setState(() => isMatching = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('매칭 실패: ${response.body}')),
        );
      }
    } catch (e) {
      setState(() => isMatching = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('매칭 중 오류 발생: $e')),
      );
    }
  }

  /// 매칭 성공 팝업 표시
  void _showMatchSuccessPopup(Map<String, dynamic> matchData) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => DailyMatchSuccessPopup(
        currentUserType: 'corp',
        matchData: matchData,
        onAccept: (String matchState) {
          print('onAccept 콜백 호출됨 - matchState: $matchState');
          // 상태 갱신
          setState(() {
            isMatchInProgress = false;
          });

          // 매칭이 완료되었거나 테스트용으로 한쪽만 수락해도 바텀시트 표시
          if (matchState == 'complete' || matchState == 'user_accept' || matchState == 'corp_accept') {
            print('부모 컨텍스트에서 바텀시트 표시 예정');
            // 약간의 딜레이 후 부모 컨텍스트에서 바텀시트 표시
            Future.delayed(const Duration(milliseconds: 300), () {
              if (mounted) {
                print('부모 컨텍스트에서 바텀시트 표시 시작');
                showDailyWorkCorpBottomSheet(context, matchData['matchId'], matchData);
              } else {
                print('부모 컨텍스트가 unmounted 상태');
              }
            });
          }
        },
        onReject: () {
          print('onReject 콜백 호출됨');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double navHeight = media.padding.top + 60.h + 24.h; // top padding + title area + tab area

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '매칭',
        currentUserType: 'corp',
      ),
      body: Stack(
        children: [
          // 스크롤 컨텐츠 (네비게이션 높이만큼 padding 추가)
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: navHeight),
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (ScrollNotification notification) {
                      if (notification is ScrollUpdateNotification) {
                        final bool scrolled = notification.metrics.pixels > 10;
                        if (scrolled != _isScrolled) {
                          setState(() {
                            _isScrolled = scrolled;
                          });
                        }
                      }
                      return false;
                    },
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        // 매칭 탭
                        _buildMatchTab(),
                        // 히스토리 탭
                        _buildHistoryTab(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 그라데이션 오버레이 (스크롤 시에만 표시)
          if (_isScrolled)
            Positioned(
              top: navHeight,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 50.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.15),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 네비게이션 바 (최상단에 덮어씌우기)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopNavigationBarNomalFormMain(
              title: '매칭',
              currentUserType: 'corp',
              tabs: const [
                Tab(text: '매칭'),
                Tab(text: '히스토리'),
              ],
              tabController: _tabController,
              isScrolled: _isScrolled,
            ),
          ),
        ],
      ),
    );
  }

  /// 매칭 탭
  Widget _buildMatchTab() {
    if (isLoading) {
      return _buildSkeletonUI();
    }

    // 정보 미입력 체크
    if (!hasCorpInfo) {
      return _buildNoInfoScreen();
    }

    if (isMatching) {
      return _buildMatchingScreen();
    }

    return _buildConditionScreen();
  }

  /// 히스토리 탭
  Widget _buildHistoryTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 80.sp, color: Colors.grey),
          SizedBox(height: 16.h),
          Text(
            '매칭 히스토리',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            '아직 매칭 히스토리가 없습니다.',
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.grey[600],
              fontFamily: 'NotoSansKR',
            ),
          ),
        ],
      ),
    );
  }

  /// 정보 미입력 화면
  Widget _buildNoInfoScreen() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      msgbox(
        context,
        '정보 입력 필요',
        '앗! 아직 정보를 모두 입력하지 않으셨군요!\n'
            '정보를 입력하지 않으면 매칭 기능을 사용할 수 없습니다. 😭',
        true,
        () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CorpProfile(corpId: currentCorpId ?? ''),
            ),
          );
        },
      );
    });

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.warning_amber_rounded, size: 80.sp, color: Colors.orange),
          SizedBox(height: 16.h),
          Text(
            '정보를 입력해주세요',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
            ),
          ),
        ],
      ),
    );
  }

  /// 스켈레톤 UI
  Widget _buildSkeletonUI() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(20.r),
        child: Column(
          children: [
            SizedBox(height: 20.h),
            // 프로필 사진
            Container(
              width: 150.w,
              height: 150.w,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 16.h),
            // 이름
            Container(
              width: 200.w,
              height: 24.h,
              color: Colors.white,
            ),
            SizedBox(height: 8.h),
            // 주소
            Container(
              width: 150.w,
              height: 16.h,
              color: Colors.white,
            ),
            SizedBox(height: 32.h),
            // 드롭다운
            Container(
              width: double.infinity,
              height: 56.h,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            SizedBox(height: 24.h),
            // 조건 박스
            Container(
              width: double.infinity,
              height: 150.h,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 조건 확인 화면
  Widget _buildConditionScreen() {
    return Stack(
      children: [
        SingleChildScrollView(
          controller: _scrollController,
          padding: EdgeInsets.only(left: 20.r, right: 20.r, top: 20.r, bottom: 150.h),
          child: Column(
            children: [
              SizedBox(height: 20.h),

              // 기업 로고
              Container(
                width: 120.w,
                height: 120.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: SafeNetworkImage(
                    imageUrl: corpImage,
                    fit: BoxFit.cover,
                    errorWidget: Icon(
                      Icons.business,
                      size: 60.sp,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ),

              SizedBox(height: 12.h),

              // 기업명
              Text(
                corpName,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                ),
              ),

              SizedBox(height: 16.h),

              // 위치 정보 카드
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue.shade50, Colors.blue.shade100],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(Icons.location_on, size: 24.sp, color: Colors.blue.shade700),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(
                        address.isNotEmpty ? address : '주소 정보 없음',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue.shade900,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 24.h),

              // 기업 소개 섹션
              _buildSummarySection(),

              SizedBox(height: 20.h),

              // 직무 카테고리 탭
              _buildJobCategoryTabs(),

              SizedBox(height: 20.h),

              // 희망 급여
              _buildPaySection(),

              SizedBox(height: 20.h),

              // 워크 타임
              _buildWorkTimeSection(),

              SizedBox(height: 20.h),
            ],
          ),
        ),

        // 하단 고정 버튼 영역
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _buildBottomButtonArea(),
        ),
      ],
    );
  }

  /// 기업 소개 섹션
  Widget _buildSummarySection() {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '📄 기업 소개 (선택)',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
            ),
          ),
          SizedBox(height: 12.h),
          TextField(
            maxLines: 3,
            maxLength: 200,
            onChanged: (value) {
              setState(() {
                matchSummary = value;
              });
            },
            decoration: InputDecoration(
              hintText: '기업을 간단히 소개해주세요',
              hintStyle: TextStyle(
                fontSize: 14.sp,
                color: Colors.grey[400],
                fontFamily: 'NotoSansKR',
              ),
              filled: true,
              fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: BorderSide(color: Colors.blue.shade400, width: 1),
              ),
              isDense: true,
            ),
            style: TextStyle(
              fontSize: 14.sp,
              fontFamily: 'NotoSansKR',
            ),
          ),
        ],
      ),
    );
  }

  /// 직무 카테고리 탭
  Widget _buildJobCategoryTabs() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(16.r),
            child: Text(
              '💼 구하는 직무',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
          Container(
            height: 50.h,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              children: [
                // "상관없어요" 탭
                _buildCategoryTab('상관없어요'),
                SizedBox(width: 8.w),
                // 기존 직무들
                ...existingJobs.map((job) {
                  return Padding(
                    padding: EdgeInsets.only(right: 8.w),
                    child: _buildCategoryTab(job),
                  );
                }).toList(),
                // "추가하기" 버튼
                GestureDetector(
                  onTap: _showAddJobDialog,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: Colors.grey.shade300,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.add, size: 16.sp, color: Colors.grey.shade600),
                        SizedBox(width: 4.w),
                        Text(
                          '추가하기',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade600,
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
        ],
      ),
    );
  }

  /// 직무 추가 다이얼로그
  void _showAddJobDialog() {
    final TextEditingController jobController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          title: Text(
            '직무 추가',
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: jobController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: '직무명을 입력하세요',
                  hintStyle: TextStyle(
                    fontSize: 14.sp,
                    color: Colors.grey[400],
                    fontFamily: 'NotoSansKR',
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    borderSide: BorderSide(color: Colors.blue.shade400),
                  ),
                ),
                style: TextStyle(
                  fontSize: 14.sp,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(
                '취소',
                style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.grey.shade600,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final jobName = jobController.text.trim();
                if (jobName.isNotEmpty && !existingJobs.contains(jobName)) {
                  setState(() {
                    existingJobs.add(jobName);
                    selectedJobCategory = jobName;
                    _checkConditions();
                  });
                  Navigator.of(context).pop();
                } else if (existingJobs.contains(jobName)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('이미 존재하는 직무입니다.')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
              ),
              child: Text(
                '추가',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// 카테고리 탭 버튼
  Widget _buildCategoryTab(String category) {
    final isSelected = selectedJobCategory == category;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedJobCategory = category;
          _checkConditions();
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [Colors.blue.shade400, Colors.blue.shade600],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected ? null : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: isSelected ? Colors.blue.shade700 : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          category,
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : Colors.grey.shade700,
            fontFamily: 'NotoSansKR',
          ),
        ),
      ),
    );
  }

  /// 희망 급여 섹션
  Widget _buildPaySection() {
    // 선택된 탭 확인
    bool isMinimumWageSelected = hopePay == 'minimum';
    
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '💰 제공 급여',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
            ),
          ),
          SizedBox(height: 16.h),
          
          // 급여 타입 선택 탭
          Row(
            children: [
              _buildPayTypeTab('시급'),
              SizedBox(width: 8.w),
              _buildPayTypeTab('일급'),
              SizedBox(width: 8.w),
              _buildPayTypeTab('건당'),
            ],
          ),
          SizedBox(height: 16.h),
          
          // 탭 영역
          Row(
            children: [
              // 최저시급 탭
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      hopePay = 'minimum';
                      _checkConditions();
                    });
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    decoration: BoxDecoration(
                      gradient: isMinimumWageSelected
                          ? LinearGradient(
                              colors: [Colors.blue.shade400, Colors.blue.shade600],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                      color: isMinimumWageSelected ? null : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: isMinimumWageSelected ? Colors.blue.shade700 : Colors.grey.shade300,
                        width: isMinimumWageSelected ? 2 : 1,
                      ),
                      boxShadow: isMinimumWageSelected
                          ? [
                              BoxShadow(
                                color: Colors.blue.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      '최저 시급',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: isMinimumWageSelected ? FontWeight.bold : FontWeight.w500,
                        color: isMinimumWageSelected ? Colors.white : Colors.grey.shade700,
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              
              // 급여 입력 탭
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: !isMinimumWageSelected && (_payFocusNode.hasFocus || (hopePay.isNotEmpty && hopePay != 'minimum'))
                          ? Colors.blue.shade400 
                          : Colors.grey.shade300,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _payController,
                          focusNode: _payFocusNode,
                          keyboardType: TextInputType.number,
                          onTap: () {
                            // 입력 필드 클릭 시 최저시급 선택 해제
                            if (isMinimumWageSelected) {
                              setState(() {
                                hopePay = '';
                                _payController.clear();
                              });
                            }
                          },
                          onChanged: (value) {
                            // 숫자만 추출
                            String numbers = value.replaceAll(RegExp(r'[^0-9]'), '');
                            
                            if (numbers.isNotEmpty) {
                              // 천 단위 콤마 추가
                              final formatter = RegExp(r'(\d)(?=(\d{3})+(?!\d))');
                              String formatted = numbers.replaceAllMapped(
                                formatter,
                                (Match m) => '${m[1]},',
                              );
                              
                              // DB에는 숫자만 저장
                              hopePay = numbers;
                              
                              // TextField 업데이트 (커서 위치 유지)
                              final cursorPos = formatted.length;
                              _payController.value = TextEditingValue(
                                text: formatted,
                                selection: TextSelection.collapsed(offset: cursorPos),
                              );
                            } else {
                              hopePay = '';
                            }
                            
                            _checkConditions();
                          },
                          decoration: InputDecoration(
                            hintText: '입력하세요',
                            hintStyle: TextStyle(
                              fontSize: 14.sp,
                              color: Colors.grey[400],
                              fontFamily: 'NotoSansKR',
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                      ),
                      Text(
                        '원',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          
          // 최저시급 선택 시 설명 표시
          if (isMinimumWageSelected) ...[
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16.sp, color: Colors.blue.shade700),
                  SizedBox(width: 8.w),
                  Text(
                    '*현재 최저시급 : 10,030원',
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: Colors.blue.shade900,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 급여 타입 탭 버튼
  Widget _buildPayTypeTab(String type) {
    final isSelected = payType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            payType = type;
          });
        },
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 10.h),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    colors: [Colors.blue.shade400, Colors.blue.shade600],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isSelected ? null : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(
              color: isSelected ? Colors.blue.shade700 : Colors.grey.shade300,
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            type,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? Colors.white : Colors.grey.shade700,
              fontFamily: 'NotoSansKR',
            ),
          ),
        ),
      ),
    );
  }

  /// 워크 타임 섹션
  Widget _buildWorkTimeSection() {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '⏰ 워크 타임',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
            ),
          ),
          SizedBox(height: 16.h),
          
          // 프로그레스바 (24개의 직사각형)
          Row(
            children: List.generate(24, (index) {
              final hour = index + 1;
              final isSelected = hour <= workHours;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      // 클릭한 위치까지 선택
                      workHours = hour;
                    });
                  },
                  child: Container(
                    height: 40.h,
                    margin: EdgeInsets.only(right: index < 23 ? 2.w : 0),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.blue.shade300, // 연한 파란색 (위)
                                Colors.blue.shade700, // 진한 파란색 (아래)
                              ],
                            )
                          : null,
                      color: isSelected ? null : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(0),
                    ),
                  ),
                ),
              );
            }),
          ),
          
          SizedBox(height: 12.h),
          
          // 선택된 시간 표시
          Center(
            child: Text(
              workHours == 0 
                  ? '시간을 선택해주세요'
                  : '총 $workHours시간 선택됨',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                color: workHours == 0 ? Colors.grey.shade600 : Colors.blue.shade800,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 하단 고정 버튼 영역
  Widget _buildBottomButtonArea() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.all(20.r),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 경고 메시지
          if (!isConditionComplete)
            Container(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              margin: EdgeInsets.only(bottom: 12.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.red, size: 20.sp),
                  SizedBox(width: 8.w),
                  Text(
                    '매칭 조건을 설정해주세요!',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                ],
              ),
            ),
          
          // 매칭 시작 버튼
          ElevatedButton(
            onPressed: isConditionComplete ? _startMatching : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: isConditionComplete ? Colors.blue.shade600 : Colors.grey.shade300,
              foregroundColor: Colors.white,
              minimumSize: Size(double.infinity, 56.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
              elevation: isConditionComplete ? 3 : 0,
            ),
            child: Text(
              '인재 찾기 시작',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 매칭 중 화면 (로딩)
  Widget _buildMatchingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 무지개 로딩 링
          RainbowLoadingRing(
            child: Container(
              width: 200.w,
              height: 200.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: ClipOval(
                child: SafeNetworkImage(
                  imageUrl: corpImage,
                  fit: BoxFit.cover,
                  errorWidget: Icon(
                    Icons.business,
                    size: 100.sp,
                    color: Colors.grey,
                  ),
                ),
              ),
            ),
          ),

          SizedBox(height: 40.h),

          Text(
            '최적의 인재를 찾는 중...',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
            ),
          ),

          SizedBox(height: 16.h),

          Text(
            '💡 AI가 매칭 조건에 맞는\n최적의 인재를 찾고 있어요',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.grey[600],
              fontFamily: 'NotoSansKR',
            ),
          ),

          SizedBox(height: 30.h),

          // 매칭 진행 시간 표시
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(color: Colors.orange.shade300),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.access_time, color: Colors.orange[700], size: 18.sp),
                SizedBox(width: 8.w),
                Text(
                  '매칭 진행 중: ${_getMatchElapsedTime()} / 05:00',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange[900],
                    fontFamily: 'NotoSansKR',
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 20.h),

          // 매칭 취소 버튼
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 40.w),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _cancelMatch,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
                child: Text(
                  '매칭 취소',
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 조건 아이템 위젯
  Widget _buildConditionItem(String label, String value, bool isComplete) {
    return Row(
      children: [
        Icon(
          isComplete ? Icons.check_circle : Icons.cancel,
          color: isComplete ? Colors.green : Colors.red,
          size: 20.sp,
        ),
        SizedBox(width: 8.w),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.bold,
            fontFamily: 'NotoSansKR',
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 14.sp,
              fontFamily: 'NotoSansKR',
            ),
          ),
        ),
      ],
    );
  }
}
