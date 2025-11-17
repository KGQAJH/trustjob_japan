import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
import 'package:geolocator/geolocator.dart';
import 'components/top_navigation_bar_nomal_form_main.dart';
import 'components/bottom_nv.dart';
import 'widgets/safe_network_image.dart';
import 'daily_match_success_popup.dart';
import 'daily_work_user.dart';
import 'popup/msgbox.dart';
import 'profile_user.dart';

class DailyJobMatchUser extends StatefulWidget {
  final String? userId;

  const DailyJobMatchUser({
    Key? key,
    this.userId,
  }) : super(key: key);

  @override
  State<DailyJobMatchUser> createState() => _DailyJobMatchUserState();
}

class _DailyJobMatchUserState extends State<DailyJobMatchUser>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // 유저 기본 정보
  String? currentUserId;
  String userName = '';
  String gender = '';
  int age = 0;
  String profileImage = '';
  String address = '';
  String selfIntro = '';

  // 경력 리스트
  List<Map<String, dynamic>> careerList = [];

  // 선택된 매칭 조건
  String selectedJobCategory = '상관없어요'; // '상관없어요' 또는 경력의 job_title
  String? selectedJobTitle;
  String? selectedCareerDuration;
  String matchSummary = ''; // summary 입력 필드

  // 추가 매칭 조건
  int careerMonths = 0; // 경력 개월 수 (자동 계산)
  String hopePay = ''; // 희망 급여
  int minimumWage = 9860; // 2024년 최저시급

  // 급여 입력 컨트롤러
  final TextEditingController _payController = TextEditingController();
  final FocusNode _payFocusNode = FocusNode();

  // 로딩 상태
  bool isLoading = true;
  bool isMatching = false;
  bool hasUserInfo = false;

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
    _payController.dispose();
    _payFocusNode.dispose();
    _scrollController.dispose();
    matchTimer?.cancel();
    super.dispose();
  }

  Future<void> _initialize() async {
    await _loadUserId();
    if (currentUserId != null && currentUserId!.isNotEmpty) {
      await _loadAllData();
    } else {
      setState(() => isLoading = false);
    }
  }

  Future<void> _loadUserId() async {
    if (widget.userId != null) {
      currentUserId = widget.userId;
    } else {
      final prefs = await SharedPreferences.getInstance();
      currentUserId = prefs.getString('userId');
    }
  }

  Future<void> _loadAllData() async {
    await _loadUserDataAndCareer();
    _checkConditions();
    _checkUserInfo();
    await _checkMatchInProgress();
    await _checkLocationMatch(); // 위치 정보 확인 추가
    setState(() => isLoading = false);
  }

  /// 매칭 진행 중인지 확인
  Future<void> _checkMatchInProgress() async {
    try {
      print('=== 매칭 상태 확인 시작 ===');
      print('userId: $currentUserId');

      final response = await http.get(
        Uri.parse(
            'https://api.itlab.io.kr/daily_match/check_status?userId=$currentUserId&userType=user'),
      );

      print('check_status Response status: ${response.statusCode}');
      print('check_status Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));

        print('=== API 응답 데이터 ===');
        print('matchState: ${data['matchState']}');
        print('working: ${data['working']}');
        print('pay_state: ${data['pay_state']}');
        print('isInProgress: ${data['isInProgress']}');
        print('matchData: ${data['matchData']}');
        print('==================');

        // 작업 페이지 바텀시트 표시 조건 체크
        // working: start(작업 시작), end(작업 종료)
        // match_state: complete(매칭 완료)
        print('\n=== 바텀시트 표시 조건 체크 ===');
        print(
            '조건 1 - matchState == "complete": ${data['matchState'] == 'complete'}');
        print('조건 2 - matchData != null: ${data['matchData'] != null}');
        print(
            '조건 3 - working == "start" or "end": ${data['working'] == 'start' || data['working'] == 'end'}');
        print(
            '조건 4 - pay_state != "complete": ${data['pay_state'] != 'complete'}');

        final shouldShowBottomSheet = data['matchState'] == 'complete' &&
            data['matchData'] != null &&
            (data['working'] == 'start' || data['working'] == 'end') &&
            data['pay_state'] != 'complete';

        print('최종 결과 - 바텀시트 표시 여부: $shouldShowBottomSheet');
        print('============================\n');

        if (shouldShowBottomSheet) {
          print('✅ 작업 진행 중 상태 감지! 바텀시트 표시 예약');
          print('working: ${data['working']}, pay_state: ${data['pay_state']}');

          // 페이지 로드 후 바텀시트 표시
          WidgetsBinding.instance.addPostFrameCallback((_) {
            print('PostFrameCallback 실행, mounted: $mounted');
            if (mounted) {
              print('바텀시트 표시 시작 - matchId: ${data['matchData']['matchId']}');
              showDailyWorkUserBottomSheet(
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
            // match_time 필드 사용 (null 체크 추가)
            if (data['match_time'] != null) {
              matchStartTime = DateTime.parse(data['match_time']);
            } else {
              matchStartTime = DateTime.now(); // 기본값으로 현재 시간 사용
            }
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
        Uri.parse('https://api.itlab.io.kr/daily_match/cancel'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userId': int.parse(currentUserId ?? '0'),
          'userType': 'user',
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

  /// 유저 정보 완성도 체크
  void _checkUserInfo() {
    hasUserInfo = userName.isNotEmpty &&
        age > 0 &&
        address.isNotEmpty &&
        profileImage.isNotEmpty;

    // 🔍 디버깅 로그
    debugPrint('========== 진입 조건 체크 ==========');
    debugPrint('userName.isNotEmpty: ${userName.isNotEmpty} (값: "$userName")');
    debugPrint('age > 0: ${age > 0} (값: $age)');
    debugPrint('address.isNotEmpty: ${address.isNotEmpty} (값: "$address")');
    debugPrint(
        'profileImage.isNotEmpty: ${profileImage.isNotEmpty} (값: "$profileImage")');
    debugPrint('hasUserInfo: $hasUserInfo');
    debugPrint('===================================');
  }

  /// 유저 기본 정보 및 경력 로드 (한 번의 API 호출로 통합)
  Future<void> _loadUserDataAndCareer() async {
    try {
      // InquireUser API 사용 (uploaded_images, career 모두 포함)
      final response = await http.get(
        Uri.parse('https://api.itlab.io.kr/InquireUser/$currentUserId'),
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(utf8.decode(response.bodyBytes));

        if (result['success'] == true && result['data'] != null) {
          final data = result['data'];
          final users = data['users'];
          final jobPrefs = data['job_preferences'];
          final keywords = data['user_keywords'];
          final userCareer = data['user_career'] as List<dynamic>? ?? [];

          if (mounted) {
            setState(() {
              // 기본 정보
              userName = users['name'] ?? '이름 없음';

              // gender는 int로 올 수 있음 (1=남자, 2=여자)
              final genderValue = users['gender'];
              if (genderValue is int) {
                gender = genderValue == 1 ? 'male' : 'female';
              } else if (genderValue is String) {
                gender = genderValue;
              } else {
                gender = '';
              }

              // InquireUser에서 user_image는 uploaded_images 테이블에서 가져온 값
              profileImage = users['user_image']?.toString() ?? '';
              selfIntro = keywords?['self_intro']?.toString() ?? '';

              // 나이 계산
              if (users['birthdate'] != null) {
                try {
                  final birthDate =
                      DateTime.parse(users['birthdate'].toString());
                  age = DateTime.now().year - birthDate.year;
                } catch (e) {
                  debugPrint('나이 계산 실패: $e');
                  age = 0;
                }
              }

              // job_preferences에서 주소
              address = jobPrefs?['locations']?.toString() ?? '';

              // 경력 리스트 (InquireUser에서는 task 필드 사용)
              careerList = userCareer.map((career) {
                return {
                  'job_title': career['task']?.toString() ?? '직무명 없음',
                  'company_name': career['company']?.toString() ?? '',
                  'duration': career['duration']?.toString() ?? '기간 정보 없음',
                };
              }).toList();
            });

            // 🔍 디버깅 로그
            debugPrint('========== User 정보 로드 (InquireUser) ==========');
            debugPrint('userName: "$userName"');
            debugPrint('age: $age');
            debugPrint('address: "$address"');
            debugPrint('profileImage: "$profileImage"');
            debugPrint('gender: "$gender"');
            debugPrint('selfIntro: "$selfIntro"');
            debugPrint('careerList: $careerList');
            debugPrint('================================================');
          }
        }
      }
    } catch (e) {
      debugPrint('유저 정보 로드 실패: $e');
    }
  }

  /// 경력 개월 수를 년/월로 포맷팅
  String _formatCareerMonths(int months) {
    if (months == 0) return '신입';
    final years = months ~/ 12;
    final remainingMonths = months % 12;

    if (years > 0 && remainingMonths > 0) {
      return '$years년 $remainingMonths개월';
    } else if (years > 0) {
      return '$years년';
    } else {
      return '$remainingMonths개월';
    }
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
    print('=== 매칭 시작 ===');

    if (!isConditionComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('매칭 조건을 먼저 선택해주세요.')),
      );
      return;
    }

    setState(() => isMatching = true);

    try {
      print('매칭 요청 중...');
      // 3초 대기 (로딩 애니메이션)
      await Future.delayed(const Duration(seconds: 3));

      final response = await http.post(
        Uri.parse('https://api.itlab.io.kr/daily_match/user'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({
          'userId': int.parse(currentUserId ?? '0'),
          'selectedJob':
              selectedJobCategory == '상관없어요' ? null : selectedJobCategory,
          'address': address,
          'career': careerMonths, // 경력 개월 수 추가
          'pay': hopePay == 'minimum' ? '10030' : hopePay, // 최저시급은 10030으로 변환
          'summary': matchSummary.isEmpty ? null : matchSummary,
        }),
      );

      print('매칭 응답 상태: ${response.statusCode}');
      print('매칭 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final matchData = jsonDecode(utf8.decode(response.bodyBytes));
        print('매칭 성공! matchData: $matchData');

        setState(() {
          isMatching = false;
        });

        print('팝업 표시 호출');
        // 매칭 성공 팝업 먼저 표시
        _showMatchSuccessPopup(matchData);

        // 약간의 딜레이 후 상태 업데이트 (팝업이 표시된 후)
        await Future.delayed(const Duration(milliseconds: 500));

        print('상태 업데이트 및 타이머 시작');
        setState(() {
          isMatchInProgress = true;
          matchStartTime = DateTime.now();
        });

        // 매칭 타이머 시작
        _startMatchTimer();
      } else if (response.statusCode == 409) {
        setState(() => isMatching = false);
        final errorData = jsonDecode(utf8.decode(response.bodyBytes));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  errorData['message'] ?? '현재 진행 중인 근무가 있어 매칭을 진행할 수 없습니다.')),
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
    print('=== 매칭 성공 팝업 표시 ===');
    print('matchData: $matchData');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => DailyMatchSuccessPopup(
        currentUserType: 'user',
        matchData: matchData,
        onAccept: (String matchState) {
          print('onAccept 콜백 호출됨 - matchState: $matchState');
          // 상태 갱신: 매칭 진행 상태 업데이트
          setState(() {
            isMatchInProgress = false;
          });

          // 매칭이 완료되었거나 테스트용으로 한쪽만 수락해도 바텀시트 표시
          if (matchState == 'complete' ||
              matchState == 'user_accept' ||
              matchState == 'corp_accept') {
            print('부모 컨텍스트에서 바텀시트 표시 예정');
            // 약간의 딜레이 후 부모 컨텍스트에서 바텀시트 표시
            Future.delayed(const Duration(milliseconds: 300), () {
              if (mounted) {
                print('부모 컨텍스트에서 바텀시트 표시 시작');
                showDailyWorkUserBottomSheet(
                    context, matchData['matchId'], matchData);
              } else {
                print('부모 컨텍스트가 unmounted 상태');
              }
            });
          }

          // 페이지 새로고침
          _checkMatchInProgress();
        },
        onReject: () {
          print('onReject 콜백 호출됨');
          // 상태 갱신: 매칭 진행 상태 취소
          setState(() {
            isMatchInProgress = false;
            matchStartTime = null;
          });
        },
      ),
    );
  }

  /// 신규 직무 선택 바텀시트
  void _showJobSelectionBottomSheet() {
    final commonJobs = [
      '서빙',
      '주방보조',
      '주방장',
      '홀매니저',
      '바리스타',
      '매장관리',
      '배달',
      '포장',
      '캐셔',
      '조리',
      '설거지'
    ];

    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: EdgeInsets.all(20.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '매칭할 직무 선택',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                ),
              ),
              SizedBox(height: 16.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: commonJobs.map((job) {
                  return ChoiceChip(
                    label: Text(job),
                    selected: selectedJobTitle == job,
                    onSelected: (selected) {
                      setState(() {
                        selectedJobTitle = selected ? job : null;
                        selectedCareerDuration = null;
                        _checkConditions();
                      });
                      Navigator.pop(context);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight = dynamicTopPadding +
        40.h +
        30.h; // dynamicTopPadding + title area + tab area

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '매칭',
        currentUserType: 'user',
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
                        Color(0xFFEAB349).withOpacity(0.15),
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
              currentUserType: 'user',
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
    if (!hasUserInfo) {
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
              builder: (context) => UserProfile(
                userId: currentUserId ?? '',
                currentUserType: 'user',
              ),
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
          padding: EdgeInsets.only(
              left: 20.r, right: 20.r, top: 20.r, bottom: 150.h),
          child: Column(
            children: [
              SizedBox(height: 20.h),

              // 프로필 사진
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
                    imageUrl: profileImage,
                    fit: BoxFit.cover,
                    placeholder: Shimmer.fromColors(
                      baseColor: Colors.grey[300]!,
                      highlightColor: Colors.grey[100]!,
                      child: Container(
                        width: 120.w,
                        height: 120.w,
                        color: Colors.white,
                      ),
                    ),
                    errorWidget: Icon(
                      Icons.person,
                      size: 60.sp,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ),

              SizedBox(height: 12.h),

              // 이름, 성별, 나이
              Text(
                '$userName (${gender == 'male' ? '남' : '여'}, ${age}세)',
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
                    Icon(Icons.location_on,
                        size: 24.sp, color: Colors.blue.shade700),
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

              // 자기소개
              _buildSummarySection(),

              SizedBox(height: 20.h),

              // 직무 카테고리 탭
              _buildJobCategoryTabs(),

              SizedBox(height: 20.h),

              // 경력 정보 (카테고리 선택 시에만 표시)
              if (selectedJobCategory != '상관없어요' && careerMonths > 0)
                _buildCareerInfo(),

              // 희망 급여
              _buildPaySection(),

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

  /// 매칭 중 화면 (로딩) - Toss 스타일
  Widget _buildMatchingScreen() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.white,
      child: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 20.h),
            child: Column(
              children: [
                // 프로필 사진
                Container(
                  width: 100.w,
                  height: 100.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: SafeNetworkImage(
                      imageUrl: profileImage,
                      fit: BoxFit.cover,
                      placeholder: Shimmer.fromColors(
                        baseColor: Colors.grey[300]!,
                        highlightColor: Colors.grey[100]!,
                        child: Container(
                          width: 100.w,
                          height: 100.w,
                          color: Colors.white,
                        ),
                      ),
                      errorWidget: Container(
                        color: Colors.grey[100],
                        child: Icon(
                          Icons.person,
                          size: 50.sp,
                          color: Colors.grey[400],
                        ),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 28.h),

                // 메인 텍스트
                Text(
                  '${userName}님의\n최적의 기업을 찾고 있어요',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24.sp,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'NotoSansKR',
                    color: Colors.black,
                    height: 1.4,
                    letterSpacing: -0.8,
                  ),
                ),

                SizedBox(height: 12.h),

                // 서브 텍스트
                Text(
                  '잠시만 기다려주세요',
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w400,
                    fontFamily: 'NotoSansKR',
                    color: Colors.grey[600],
                    letterSpacing: -0.3,
                  ),
                ),

                SizedBox(height: 30.h),

                // 매칭 진행 시간 표시
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(color: Colors.orange.shade300),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.access_time,
                          color: Colors.orange[700], size: 18.sp),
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

                SizedBox(height: 30.h),

                // Toss 스타일 로딩 인디케이터
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 40.w),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 로딩 바 컨테이너
                      Container(
                        height: 6.h,
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(3.h),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3.h),
                          child: LinearProgressIndicator(
                            backgroundColor: Colors.transparent,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Color(0xFF3182F6), // Toss 블루
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: 32.h),

                      // 매칭 프로세스 단계 표시
                      _buildMatchingStep('조건 분석 중', true),
                      SizedBox(height: 10.h),
                      _buildMatchingStep('기업 검색 중', true),
                      SizedBox(height: 10.h),
                      _buildMatchingStep('최적 매칭 선정 중', false),

                      SizedBox(height: 50.h),

                      // 안내 문구
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 20.w, vertical: 14.h),
                        decoration: BoxDecoration(
                          color: Color(0xFFF8F9FA),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 18.sp,
                              color: Color(0xFF6B7684),
                            ),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: Text(
                                'AI가 매칭 조건을 분석하여\n가장 적합한 기업을 찾고 있어요',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w400,
                                  fontFamily: 'NotoSansKR',
                                  color: Color(0xFF6B7684),
                                  height: 1.5,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 20.h),

                      // 매칭 취소 버튼
                      SizedBox(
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
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 매칭 단계 표시 위젯
  Widget _buildMatchingStep(String text, bool isActive) {
    return Row(
      children: [
        // 체크 아이콘 또는 로딩 아이콘
        Container(
          width: 20.w,
          height: 20.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive ? Color(0xFF3182F6) : Colors.grey[200],
          ),
          child: isActive
              ? Icon(
                  Icons.check,
                  size: 14.sp,
                  color: Colors.white,
                )
              : null,
        ),
        SizedBox(width: 12.w),
        Text(
          text,
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w500,
            fontFamily: 'NotoSansKR',
            color: isActive ? Colors.black87 : Colors.grey[400],
            letterSpacing: -0.3,
          ),
        ),
      ],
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
              '💼 직무 선택',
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
                _buildCategoryTab('상관없어요', 0),
                SizedBox(width: 8.w),
                // 경력 기반 카테고리들
                ...careerList.map((career) {
                  final months =
                      _parseCareerMonths(career['duration']?.toString() ?? '');
                  return Padding(
                    padding: EdgeInsets.only(right: 8.w),
                    child: _buildCategoryTab(
                      career['job_title'] ?? '',
                      months,
                    ),
                  );
                }).toList(),
              ],
            ),
          ),

          // 경력 기간 표시 (선택된 직무에 경력이 있는 경우)
          if (selectedJobCategory != '상관없어요' && careerMonths > 0) ...[
            Padding(
              padding: EdgeInsets.only(left: 16.w, right: 16.w, bottom: 12.h),
              child: Text(
                _getCareerRangeText(careerMonths),
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.grey.shade600,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
          ] else ...[
            SizedBox(height: 16.h),
          ],
        ],
      ),
    );
  }

  /// 카테고리 탭 버튼
  Widget _buildCategoryTab(String category, int months) {
    final isSelected = selectedJobCategory == category;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedJobCategory = category;

          // 경력 자동 계산
          if (category != '상관없어요') {
            careerMonths = months;
          } else {
            careerMonths = 0;
          }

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

  /// 경력 범위 텍스트 반환 (3개월 미만, 6개월 이상, 1년 이상)
  String _getCareerRangeText(int months) {
    if (months < 3) {
      return '3개월 미만';
    } else if (months < 12) {
      return '6개월 이상';
    } else {
      return '1년 이상';
    }
  }

  /// 경력 정보 표시
  Widget _buildCareerInfo() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      margin: EdgeInsets.only(bottom: 20.h),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.verified, size: 20.sp, color: Colors.green.shade700),
          SizedBox(width: 12.w),
          Text(
            '경력: ${_formatCareerMonths(careerMonths)}',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: Colors.green.shade900,
              fontFamily: 'NotoSansKR',
            ),
          ),
        ],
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
            '💰 희망 급여',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
            ),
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
                              colors: [
                                Colors.blue.shade400,
                                Colors.blue.shade600
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                      color:
                          isMinimumWageSelected ? null : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: isMinimumWageSelected
                            ? Colors.blue.shade700
                            : Colors.grey.shade300,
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
                        fontWeight: isMinimumWageSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: isMinimumWageSelected
                            ? Colors.white
                            : Colors.grey.shade700,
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
                  padding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: !isMinimumWageSelected &&
                              (_payFocusNode.hasFocus ||
                                  (hopePay.isNotEmpty && hopePay != 'minimum'))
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
                            String numbers =
                                value.replaceAll(RegExp(r'[^0-9]'), '');

                            if (numbers.isNotEmpty) {
                              // 천 단위 콤마 추가
                              final formatter =
                                  RegExp(r'(\d)(?=(\d{3})+(?!\d))');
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
                                selection:
                                    TextSelection.collapsed(offset: cursorPos),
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
                  Icon(Icons.info_outline,
                      size: 16.sp, color: Colors.blue.shade700),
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

  /// 자기소개 섹션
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
            '📄 자기소개 (선택)',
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
              hintText: '자신을 간단히 소개해주세요',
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
          // 매칭 시작 버튼
          ElevatedButton(
            onPressed: isConditionComplete ? _startMatching : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: isConditionComplete
                  ? Colors.blue.shade600
                  : Colors.grey.shade300,
              foregroundColor:
                  isConditionComplete ? Colors.white : Colors.grey.shade600,
              minimumSize: Size(double.infinity, 56.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
              elevation: isConditionComplete ? 3 : 0,
            ),
            child: Text(
              isConditionComplete ? '매칭 시작하기' : '매칭 조건을 설정해주세요!',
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

  /// duration 문자열에서 경력 개월 수 파싱
  int _parseCareerMonths(String duration) {
    try {
      int totalMonths = 0;

      // "2년 6개월" 형식 파싱
      final yearMatch = RegExp(r'(\d+)년').firstMatch(duration);
      final monthMatch = RegExp(r'(\d+)개월').firstMatch(duration);

      if (yearMatch != null) {
        totalMonths += int.parse(yearMatch.group(1)!) * 12;
      }
      if (monthMatch != null) {
        totalMonths += int.parse(monthMatch.group(1)!);
      }

      return totalMonths;
    } catch (e) {
      return 0;
    }
  }

  /// 위치 정보 확인 및 변경 팝업
  Future<void> _checkLocationMatch() async {
    try {
      // 위치 권한 확인
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return; // 권한 거부 시 위치 확인 생략
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return; // 영구 거부 시 위치 확인 생략
      }

      // 현재 위치 가져오기
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // DB에서 저장된 위치와 비교 (간단한 로직: 주소 문자열 비교 대신 좌표 기반)
      // 여기서는 백엔드 API를 통해 주소 변환 및 비교
      final response = await http.post(
        Uri.parse('https://api.itlab.io.kr/location/check'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({
          'userId': currentUserId,
          'latitude': position.latitude,
          'longitude': position.longitude,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));

        // 위치가 다른 경우 팝업 표시
        if (data['isDifferent'] == true) {
          final newAddress = data['newAddress'] ?? '';
          _showLocationChangeDialog(
              newAddress, position.latitude, position.longitude);
        }
      }
    } catch (e) {
      debugPrint('위치 확인 실패: $e');
      // 에러 발생 시 무시하고 계속 진행
    }
  }

  /// 위치 변경 확인 다이얼로그
  void _showLocationChangeDialog(
      String newAddress, double latitude, double longitude) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Row(
          children: [
            Icon(Icons.location_on, color: Colors.blue.shade600, size: 28.sp),
            SizedBox(width: 8.w),
            Text(
              '위치 정보 변경',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '현재 위치가 등록된 위치와 다릅니다.',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
              ),
            ),
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '기존 위치: ',
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                      Expanded(
                        child: Text(
                          address,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    children: [
                      Text(
                        '새 위치: ',
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue.shade700,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                      Expanded(
                        child: Text(
                          newAddress,
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: Colors.blue.shade700,
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              '위치 정보를 변경하시겠습니까?',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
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
              '아니오',
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.grey.shade600,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _updateUserLocation(newAddress, latitude, longitude);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade600,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            child: Text(
              '예',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 위치 정보 업데이트
  Future<void> _updateUserLocation(
      String newAddress, double latitude, double longitude) async {
    try {
      final response = await http.post(
        Uri.parse('https://api.itlab.io.kr/update_user'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({
          'id': currentUserId,
          'address': newAddress,
          'latitude': latitude,
          'longitude': longitude,
        }),
      );

      if (response.statusCode == 200) {
        setState(() {
          address = newAddress;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '위치 정보가 업데이트되었습니다.',
              style: TextStyle(fontFamily: 'NotoSansKR'),
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('위치 업데이트 실패: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '위치 업데이트에 실패했습니다.',
            style: TextStyle(fontFamily: 'NotoSansKR'),
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
