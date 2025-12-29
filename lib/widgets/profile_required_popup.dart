import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../input_data/user/0_upload_shape.dart';
import '../input_data/corp/0_upload_shape.dart';
import 'package:trustjob/config/app_config.dart';

/// 프로필 등록 필요 팝업 위젯
class ProfileRequiredPopup {
  /// 프로필 등록 팝업 표시
  /// [context] - BuildContext
  /// [userType] - 'user' 또는 'corp'
  /// [userId] - 유저 ID (userType이 'user'인 경우)
  /// [corpId] - 기업 ID (userType이 'corp'인 경우)
  static Future<void> show({
    required BuildContext context,
    required String userType,
    String? userId,
    String? corpId,
  }) async {
    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => _ProfileRequiredPopupContent(
        userType: userType,
        userId: userId,
        corpId: corpId,
      ),
    );
  }
}

/// 팝업 내용 위젯 (StatefulWidget)
class _ProfileRequiredPopupContent extends StatefulWidget {
  final String userType;
  final String? userId;
  final String? corpId;

  const _ProfileRequiredPopupContent({
    required this.userType,
    this.userId,
    this.corpId,
  });

  @override
  State<_ProfileRequiredPopupContent> createState() => _ProfileRequiredPopupContentState();
}

class _ProfileRequiredPopupContentState extends State<_ProfileRequiredPopupContent> {
  // 유저용 필드 상태
  bool _hasJob = false;      // 희망 직종
  bool _hasLocation = false; // 희망 지역
  bool _hasCareer = false;   // 경력
  bool _hasMbti = false;     // MBTI
  bool _hasAppeal = false;   // 어필 (성격)

  // 기업용 필드 상태
  bool _hasCorpJob = false;       // 모집 직종
  bool _hasCorpLocation = false;  // 근무 지역
  bool _hasCorpCareer = false;    // 희망 경력
  bool _hasCorpMbti = false;      // 희망 MBTI
  bool _hasCorpAppeal = false;    // 희망 어필

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfileStatus();
  }

  Future<void> _loadProfileStatus() async {
    if (widget.userType == 'user' && widget.userId != null) {
      await _loadUserProfileStatus();
    } else if (widget.userType == 'corp' && widget.corpId != null) {
      await _loadCorpProfileStatus();
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// 유저 프로필 상태 로드
  Future<void> _loadUserProfileStatus() async {
    try {
      // 1. job-preferences API 호출 (희망 직종, 희망 지역)
      final jobPrefResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/job-preferences?userId=${widget.userId}'),
      ).timeout(const Duration(seconds: 5));

      if (!mounted) return;

      if (jobPrefResponse.statusCode == 200) {
        final data = jsonDecode(jobPrefResponse.body);

        // 희망 직종 체크
        final selectedJobs = data['selected_jobs'];
        _hasJob = selectedJobs != null &&
            ((selectedJobs is List && selectedJobs.isNotEmpty) ||
             (selectedJobs is String && selectedJobs.isNotEmpty));

        // 희망 지역 체크
        final selectedLocations = data['selected_locations'];
        _hasLocation = selectedLocations != null &&
            ((selectedLocations is List && selectedLocations.isNotEmpty) ||
             (selectedLocations is String && selectedLocations.isNotEmpty));
      }

      if (!mounted) return;

      // 2. user-keywords API 호출 (MBTI, 성격/어필)
      final keywordsResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/user-keywords?userId=${widget.userId}'),
      ).timeout(const Duration(seconds: 5));

      if (!mounted) return;

      if (keywordsResponse.statusCode == 200) {
        final data = jsonDecode(keywordsResponse.body);

        // MBTI 체크
        final mbti = data['mbti'];
        _hasMbti = mbti != null && mbti.toString().trim().isNotEmpty;

        // 성격/어필 체크
        final personality = data['personality'];
        _hasAppeal = personality != null &&
            ((personality is List && personality.isNotEmpty) ||
             (personality is String && personality.isNotEmpty));
      }

      if (!mounted) return;

      // 3. user-data API 호출 (경력)
      final userDataResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/user-data?userId=${widget.userId}'),
      ).timeout(const Duration(seconds: 5));

      if (!mounted) return;

      if (userDataResponse.statusCode == 200) {
        final data = jsonDecode(userDataResponse.body);
        _hasCareer = data['hasCareer'] == true || data['hasEducation'] == true;
      }
    } catch (e) {
      // 오류 발생 시 모두 미입력 상태로 유지
    }
  }

  /// 기업 프로필 상태 로드
  Future<void> _loadCorpProfileStatus() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/corp-data/all?corpId=${widget.corpId}'),
      ).timeout(const Duration(seconds: 5));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['ok'] == true && result['data'] != null) {
          final data = result['data'];

          // 모집 직종 체크
          final corpJobs = data['corp_jobs'];
          _hasCorpJob = corpJobs != null &&
              ((corpJobs is List && corpJobs.isNotEmpty) ||
               (corpJobs is String && corpJobs.isNotEmpty && corpJobs != '[]'));

          // 근무 지역 체크
          final corpLocations = data['corp_locations'];
          _hasCorpLocation = corpLocations != null &&
              ((corpLocations is List && corpLocations.isNotEmpty) ||
               (corpLocations is String && corpLocations.isNotEmpty && corpLocations != '[]'));

          // 희망 경력 체크
          final careerNoPref = data['career_no_pref'];
          final workerCareer = data['worker_career'];
          _hasCorpCareer = (careerNoPref != null && careerNoPref.toString().isNotEmpty) ||
              (workerCareer != null && workerCareer.toString().isNotEmpty);

          // 희망 MBTI 체크
          final workerMbti = data['worker_mbti'];
          _hasCorpMbti = workerMbti != null &&
              ((workerMbti is List && workerMbti.isNotEmpty) ||
               (workerMbti is String && workerMbti.isNotEmpty && workerMbti != '[]'));

          // 희망 어필 체크
          final workerAppeal = data['worker_appeal'];
          _hasCorpAppeal = workerAppeal != null &&
              ((workerAppeal is List && workerAppeal.isNotEmpty) ||
               (workerAppeal is String && workerAppeal.isNotEmpty && workerAppeal != '[]'));
        }
      }
    } catch (e) {
      // 오류 발생 시 모두 미입력 상태로 유지
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      contentPadding: EdgeInsets.all(24.w),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 자물쇠 아이콘
          Container(
            width: 60.w,
            height: 60.w,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lock_outline,
              size: 32.sp,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 20.h),
          Text(
            '프로필을 등록해야지\n상세정보를 확인 할 수 있어요!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'NotoSansKR',
              fontSize: 16.sp,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
              height: 1.4,
            ),
          ),
          SizedBox(height: 16.h),
          // 필수 입력 항목 리스트
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: _isLoading
                ? Center(
                    child: SizedBox(
                      width: 24.w,
                      height: 24.w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFEAB349)),
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: widget.userType == 'corp'
                        ? [
                            // 기업용 필수 항목
                            _buildRequiredItem('모집 직종', _hasCorpJob),
                            SizedBox(height: 6.h),
                            _buildRequiredItem('근무 지역', _hasCorpLocation),
                            SizedBox(height: 6.h),
                            _buildRequiredItem('희망 경력', _hasCorpCareer),
                            SizedBox(height: 6.h),
                            _buildRequiredItem('희망 MBTI', _hasCorpMbti),
                            SizedBox(height: 6.h),
                            _buildRequiredItem('희망 어필', _hasCorpAppeal),
                          ]
                        : [
                            // 유저용 필수 항목
                            _buildRequiredItem('희망 직종', _hasJob),
                            SizedBox(height: 6.h),
                            _buildRequiredItem('희망 지역', _hasLocation),
                            SizedBox(height: 6.h),
                            _buildRequiredItem('경력', _hasCareer),
                            SizedBox(height: 6.h),
                            _buildRequiredItem('MBTI', _hasMbti),
                            SizedBox(height: 6.h),
                            _buildRequiredItem('어필', _hasAppeal),
                          ],
                  ),
          ),
          SizedBox(height: 20.h),
          // 프로필 등록 버튼
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _navigateToProfileInput(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEAB349),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 14.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
                elevation: 0,
              ),
              child: Text(
                '프로필 등록',
                style: TextStyle(
                  fontFamily: 'NotoSansKR',
                  fontWeight: FontWeight.bold,
                  fontSize: 16.sp,
                ),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          // 닫기 버튼
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              '닫기',
              style: TextStyle(
                fontFamily: 'NotoSansKR',
                fontSize: 14.sp,
                color: Colors.grey[600],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 필수 입력 항목 아이템 위젯
  Widget _buildRequiredItem(String text, bool isFilled) {
    return Row(
      children: [
        Icon(
          isFilled ? Icons.check_circle : Icons.check_circle_outline,
          size: 16.sp,
          color: isFilled ? const Color(0xFFEAB349) : Colors.grey[400],
        ),
        SizedBox(width: 8.w),
        Text(
          text,
          style: TextStyle(
            fontFamily: 'NotoSansKR',
            fontSize: 14.sp,
            color: isFilled ? Colors.black87 : Colors.grey[500],
          ),
        ),
      ],
    );
  }

  /// 프로필 입력 페이지로 이동
  void _navigateToProfileInput(BuildContext context) {
    if (widget.userType == 'user' && widget.userId != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => UserCareerImage(userId: widget.userId!),
        ),
      );
    } else if (widget.userType == 'corp' && widget.corpId != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CorpCareerImage(corpId: widget.corpId!),
        ),
      );
    }
  }
}

/// 자물쇠 오버레이 위젯 (카드에 표시)
class ProfileLockOverlay extends StatelessWidget {
  final VoidCallback onTap;
  final double? width;
  final double? height;

  const ProfileLockOverlay({
    Key? key,
    required this.onTap,
    this.width,
    this.height,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.grey[800]!.withOpacity(0.85),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Center(
          child: Container(
            width: 80.w,
            height: 80.w,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lock_outline,
              size: 40.sp,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
