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
  String? selectedJobTitle;
  String? selectedCareerDuration;
  String matchSummary = ''; // summary 입력 필드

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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _initialize();
  }

  @override
  void dispose() {
    _tabController.dispose();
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
    setState(() => isLoading = false);
  }

  /// 매칭 진행 중인지 확인
  Future<void> _checkMatchInProgress() async {
    try {
      print('=== 매칭 상태 확인 시작 ===');
      print('userId: $currentUserId');

      final response = await http.get(
        Uri.parse('http://15.165.253.125:3000/daily_match/check_status?userId=$currentUserId&userType=user'),
      );

      print('check_status Response status: ${response.statusCode}');
      print('check_status Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));

        print('matchState: ${data['matchState']}');
        print('isInProgress: ${data['isInProgress']}');
        print('matchData: ${data['matchData']}');

        // match_state가 complete인 경우 작업 페이지 바텀시트 표시
        if (data['matchState'] == 'complete' && data['matchData'] != null) {
          print('✅ 작업 진행 중 상태 감지! 바텀시트 표시 예약');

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
            matchStartTime = DateTime.parse(data['startTime']);
            _startMatchTimer();
          });
        } else {
          print('매칭 없음');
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
    debugPrint('profileImage.isNotEmpty: ${profileImage.isNotEmpty} (값: "$profileImage")');
    debugPrint('hasUserInfo: $hasUserInfo');
    debugPrint('===================================');
  }

  /// 유저 기본 정보 및 경력 로드 (한 번의 API 호출로 통합)
  Future<void> _loadUserDataAndCareer() async {
    try {
      // InquireUser API 사용 (uploaded_images, career 모두 포함)
      final response = await http.get(
        Uri.parse('http://15.165.253.125:3000/InquireUser/$currentUserId'),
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
                  final birthDate = DateTime.parse(users['birthdate'].toString());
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

  /// 경력 기간 계산 (예: "2년 6개월")
  String _calculateDuration(String? startDate, String? endDate) {
    if (startDate == null) return '기간 정보 없음';

    try {
      final start = DateTime.parse(startDate);
      final end =
          endDate != null ? DateTime.parse(endDate) : DateTime.now();

      final diff = end.difference(start);
      final years = (diff.inDays / 365).floor();
      final months = ((diff.inDays % 365) / 30).floor();

      if (years > 0 && months > 0) {
        return '$years년 $months개월';
      } else if (years > 0) {
        return '$years년';
      } else if (months > 0) {
        return '$months개월';
      } else {
        return '1개월 미만';
      }
    } catch (e) {
      return '기간 정보 없음';
    }
  }

  /// 조건 완성도 확인
  void _checkConditions() {
    setState(() {
      isConditionComplete = selectedJobTitle != null &&
          address.isNotEmpty;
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
        Uri.parse('http://15.165.253.125:3000/daily_match/user'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({
          'userId': int.parse(currentUserId ?? '0'),
          'selectedJob': selectedJobTitle,
          'address': address,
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
          SnackBar(content: Text(errorData['message'] ?? '현재 진행 중인 근무가 있어 매칭을 진행할 수 없습니다.')),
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
      builder: (context) => DailyMatchSuccessPopup(
        currentUserType: 'user',
        matchData: matchData,
        onAccept: () {
          print('onAccept 콜백 호출됨');
          // 상태 갱신: 매칭 진행 상태 업데이트
          setState(() {
            isMatchInProgress = false;
          });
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
      '서빙', '주방보조', '주방장', '홀매니저', '바리스타',
      '매장관리', '배달', '포장', '캐셔', '조리', '설거지'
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
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '매칭',
        currentUserType: 'user',
      ),
      body: Column(
        children: [
          TopNavigationBarNomalFormMain(
            title: '매칭',
            currentUserType: 'user',
            tabs: const [
              Tab(text: '매칭'),
              Tab(text: '히스토리'),
            ],
            tabController: _tabController,
            isScrolled: false,
          ),
          Expanded(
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
    return SingleChildScrollView(
      padding: EdgeInsets.all(20.r),
      child: Column(
        children: [
          SizedBox(height: 20.h),

          // 프로필 사진
          Container(
            width: 150.w,
            height: 150.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipOval(
              child: profileImage.isNotEmpty
                  ? Image.network(
                      profileImage,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.person,
                        size: 80.sp,
                        color: Colors.grey,
                      ),
                    )
                  : Icon(
                      Icons.person,
                      size: 80.sp,
                      color: Colors.grey,
                    ),
            ),
          ),

          SizedBox(height: 16.h),

          // 이름, 성별, 나이
          Text(
            '$userName (${gender == 'male' ? '남' : '여'}, ${age}세)',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
            ),
          ),

          SizedBox(height: 8.h),

          // 주소
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.location_on, size: 18.sp, color: Colors.grey),
              SizedBox(width: 4.w),
              Text(
                address.isNotEmpty ? address : '주소 정보 없음',
                style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.grey[700],
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ],
          ),

          SizedBox(height: 32.h),

          // 매칭할 직무 선택
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '💼 매칭할 직무 선택',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),

          SizedBox(height: 12.h),

          // 경력 드롭다운
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                hint: const Text(
                  '직무를 선택하세요',
                  style: TextStyle(fontFamily: 'NotoSansKR'),
                ),
                value: selectedJobTitle,
                items: [
                  ...careerList.map((career) => DropdownMenuItem(
                        value: career['job_title'],
                        child: Text(
                          '${career['job_title']} (${career['duration']})',
                          style: const TextStyle(fontFamily: 'NotoSansKR'),
                        ),
                      )),
                  const DropdownMenuItem(
                    value: 'new',
                    child: Row(
                      children: [
                        Icon(Icons.add_circle_outline, size: 20),
                        SizedBox(width: 8),
                        Text(
                          '신규 직무 선택...',
                          style: TextStyle(fontFamily: 'NotoSansKR'),
                        ),
                      ],
                    ),
                  ),
                ],
                onChanged: (value) {
                  if (value == 'new') {
                    _showJobSelectionBottomSheet();
                  } else {
                    setState(() {
                      selectedJobTitle = value;
                      // 선택된 경력의 기간 가져오기
                      try {
                        final career = careerList.firstWhere(
                          (c) => c['job_title'] == value,
                        );
                        selectedCareerDuration = career['duration']?.toString() ?? '';
                      } catch (e) {
                        // 경력 리스트에서 찾지 못한 경우
                        selectedCareerDuration = null;
                      }
                      _checkConditions();
                    });
                  }
                },
              ),
            ),
          ),

          SizedBox(height: 24.h),

          // Summary 입력 필드
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '📄 소개 (선택사항)',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),

          SizedBox(height: 12.h),

          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: TextField(
              maxLines: 3,
              maxLength: 200,
              onChanged: (value) {
                setState(() {
                  matchSummary = value;
                });
              },
              decoration: InputDecoration(
                hintText: '자신을 간단히 소개해주세요 (선택사항)',
                hintStyle: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.grey,
                  fontFamily: 'NotoSansKR',
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                counterText: '',
                isDense: true,
              ),
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),

          SizedBox(height: 24.h),

          // 선택된 매칭 조건
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '📝 선택된 매칭 조건',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),

          SizedBox(height: 12.h),

          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildConditionItem(
                  '직무',
                  selectedJobTitle ?? '미선택',
                  selectedJobTitle != null,
                ),
                SizedBox(height: 8.h),
                _buildConditionItem(
                  '지역',
                  address.isNotEmpty ? address : '미입력',
                  address.isNotEmpty,
                ),
                if (selectedCareerDuration != null &&
                    selectedCareerDuration!.isNotEmpty) ...[
                  SizedBox(height: 8.h),
                  _buildConditionItem(
                    '경력',
                    selectedCareerDuration!,
                    true,
                  ),
                ],
              ],
            ),
          ),

          SizedBox(height: 24.h),

          // 조건 미입력 경고
          if (!isConditionComplete)
            Container(
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber, color: Colors.orange, size: 24.sp),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      '매칭 조건을 먼저 설정해주세요',
                      style: TextStyle(
                        color: Colors.orange[900],
                        fontSize: 14.sp,
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                  ),
                ],
              ),
            ),

          SizedBox(height: 32.h),

          // 매칭 진행 중 표시
          if (isMatchInProgress) ...[
            Container(
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: Colors.orange.shade300),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.access_time, color: Colors.orange[700], size: 20.sp),
                      SizedBox(width: 8.w),
                      Text(
                        '매칭 진행 중: ${_getMatchElapsedTime()} / 05:00',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange[900],
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _cancelMatch,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                      ),
                      child: Text(
                        '매칭 취소',
                        style: TextStyle(
                          fontSize: 14.sp,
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
            SizedBox(height: 16.h),
          ],

          // 매칭 시작 버튼
          if (!isMatchInProgress)
            SizedBox(
              width: double.infinity,
              height: 56.h,
              child: ElevatedButton(
                onPressed: isConditionComplete ? _startMatching : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  disabledBackgroundColor: Colors.grey[300],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: Text(
                  '매칭 시작하기',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
              ),
            ),
        ],
      ),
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
                  child: profileImage.isNotEmpty
                      ? Image.network(
                          profileImage,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: Colors.grey[100],
                            child: Icon(
                              Icons.person,
                              size: 50.sp,
                              color: Colors.grey[400],
                            ),
                          ),
                        )
                      : Container(
                          color: Colors.grey[100],
                          child: Icon(
                            Icons.person,
                            size: 50.sp,
                            color: Colors.grey[400],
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
                      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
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
}
