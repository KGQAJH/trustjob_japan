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
  String? selectedJob;
  String matchSummary = ''; // summary 입력 필드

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
      final response = await http.get(
        Uri.parse('http://15.165.253.125:3000/daily_match/check_status?corpId=$currentCorpId&userType=corp'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data['isInProgress'] == true) {
          setState(() {
            isMatchInProgress = true;
            matchStartTime = DateTime.parse(data['startTime']);
            _startMatchTimer();
          });
        }
      }
    } catch (e) {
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
      isConditionComplete = selectedJob != null && selectedJob!.isNotEmpty;
    });
  }

  /// 매칭 시작
  Future<void> _startMatching() async {
    if (!isConditionComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('구하는 직무를 먼저 선택해주세요.')),
      );
      return;
    }

    setState(() => isMatching = true);

    try {
      // 3초 대기 (로딩 애니메이션)
      await Future.delayed(const Duration(seconds: 3));

      final response = await http.post(
        Uri.parse('http://15.165.253.125:3000/daily_match/corp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'corpId': currentCorpId,
          'selectedJob': selectedJob,
          'locations': existingLocations,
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
      builder: (context) => DailyMatchSuccessPopup(
        currentUserType: 'corp',
        matchData: matchData,
        onAccept: () {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('매칭을 수락했습니다!')),
          );
        },
        onReject: () {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('매칭을 거절했습니다.')),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '매칭',
        currentUserType: 'corp',
      ),
      body: Column(
        children: [
          TopNavigationBarNomalFormMain(
            title: '매칭',
            currentUserType: 'corp',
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
    return SingleChildScrollView(
      padding: EdgeInsets.all(20.r),
      child: Column(
        children: [
          SizedBox(height: 20.h),

          // 기업 로고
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
              child: corpImage.isNotEmpty
                  ? Image.network(
                      corpImage,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.business,
                        size: 80.sp,
                        color: Colors.grey,
                      ),
                    )
                  : Icon(
                      Icons.business,
                      size: 80.sp,
                      color: Colors.grey,
                    ),
            ),
          ),

          SizedBox(height: 16.h),

          // 기업명
          Text(
            corpName,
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
              Flexible(
                child: Text(
                  address.isNotEmpty ? address : '주소 정보 없음',
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: Colors.grey[700],
                    fontFamily: 'NotoSansKR',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),

          SizedBox(height: 32.h),

          // 구하는 직무 선택
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '🔍 구하는 직무 선택',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),

          SizedBox(height: 12.h),

          // 직무 선택 드롭다운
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
                value: selectedJob,
                items: existingJobs.map((job) {
                  return DropdownMenuItem(
                    value: job,
                    child: Text(
                      job,
                      style: const TextStyle(fontFamily: 'NotoSansKR'),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedJob = value;
                    _checkConditions();
                  });
                },
              ),
            ),
          ),

          SizedBox(height: 24.h),

          // Summary 입력 필드
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '📄 기업 소개 (선택사항)',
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
                hintText: '기업을 간단히 소개해주세요 (선택사항)',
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

          // 현재 매칭 조건
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '📝 현재 매칭 조건',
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
                  '구하는 직무',
                  selectedJob ?? '미선택',
                  selectedJob != null,
                ),
                SizedBox(height: 8.h),
                _buildConditionItem(
                  '근무 지역',
                  existingLocations.isNotEmpty
                      ? existingLocations.join(', ')
                      : '미입력',
                  existingLocations.isNotEmpty,
                ),
                if (existingPay.isNotEmpty) ...[
                  SizedBox(height: 8.h),
                  _buildConditionItem('급여', existingPay, true),
                ],
                if (existingWorkType.isNotEmpty) ...[
                  SizedBox(height: 8.h),
                  _buildConditionItem('근무 형태', existingWorkType, true),
                ],
              ],
            ),
          ),

          SizedBox(height: 24.h),

          // 안내 메시지
          if (isConditionComplete)
            Container(
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 24.sp),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      '💡 기존 매칭 데이터가 있어 즉시 매칭 시작 가능합니다',
                      style: TextStyle(
                        color: Colors.green[900],
                        fontSize: 14.sp,
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                  ),
                ],
              ),
            )
          // 조건 미입력 경고
          else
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
                      '구하는 직무를 선택해주세요',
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
                  '인재 찾기 시작',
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
                child: corpImage.isNotEmpty
                    ? Image.network(
                        corpImage,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.business,
                          size: 100.sp,
                          color: Colors.grey,
                        ),
                      )
                    : Icon(
                        Icons.business,
                        size: 100.sp,
                        color: Colors.grey,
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
