import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../components/add_frame.dart';
import '../../components/popup/popup_add_career.dart';
import '3_select_job_category.dart';
import '1_input_school.dart';
import 'check_point.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:file_picker/file_picker.dart';

class UserCareerInput extends StatefulWidget {
  final String userId;
  final int? initialStep; // 초기 스텝 설정

  const UserCareerInput({
    Key? key,
    required this.userId,
    this.initialStep,
  }) : super(key: key);

  @override
  UserCareerInputState createState() => UserCareerInputState();
}

class UserCareerInputState extends State<UserCareerInput> with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex = 0; // 0: 경력 추가하기, 1: 자격증 업로드, 2: 포트폴리오 업로드
  
  // 외부에서 스텝 인덱스 설정 가능하도록
  void setStepIndex(int index) {
    if (mounted) {
      setState(() {
        stepIndex = index;
      });
      if (_verticalScrollController.hasClients) {
        _verticalScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }
  }

  int careerCount = 0;
  final int careerLimit = 3;
  List<Map<String, String>> careers = [];
  bool _isDialogOpen = false;
  List<Map<String, dynamic>> uploadedFiles = [];

  // 자격증 파일
  List<File> _certificateFiles = [];
  List<String> _certificateFileNames = [];
  
  // 포트폴리오 파일
  List<File> _portfolioFiles = [];
  List<String> _portfolioFileNames = [];

  // 서버 URL
  final String serverUrl = "https://api.itlab.io.kr/user_career_input1";

  bool _isSaving = false;

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;
  

  // 자격증 이미지 애니메이션
  AnimationController? _certificateImageAnimationController;
  Animation<double>? _certificateScaleAnimation;
  Animation<double>? _certificateRotationAnimation;
  bool _hasCertificateAnimated = false;

  // 포트폴리오 이미지 애니메이션
  AnimationController? _portfolioImageAnimationController;
  Animation<double>? _portfolioScaleAnimation;
  Animation<double>? _portfolioRotationAnimation;
  bool _hasPortfolioAnimated = false;

  @override
  void initState() {
    super.initState();
    // 초기 스텝 설정
    if (widget.initialStep != null) {
      stepIndex = widget.initialStep!;
    }
    
    _verticalScrollController.addListener(_handleScrollChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
    
    // 자격증 이미지 애니메이션 컨트롤러 초기화
    final certificateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _certificateImageAnimationController = certificateController;
    
    _certificateScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 2.0).chain(
        CurveTween(curve: Curves.easeOut),
      ), weight: 0.3),
      TweenSequenceItem(tween: Tween(begin: 2.0, end: 1.0).chain(
        CurveTween(curve: Curves.easeIn),
      ), weight: 0.3),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 0.4),
    ]).animate(certificateController);
    
    _certificateRotationAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.0), weight: 0.4),
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.26).chain(
        CurveTween(curve: Curves.easeInOut),
      ), weight: 0.15),
      TweenSequenceItem(tween: Tween(begin: -0.26, end: 0.26).chain(
        CurveTween(curve: Curves.easeInOut),
      ), weight: 0.15),
      TweenSequenceItem(tween: Tween(begin: 0.26, end: 0.0).chain(
        CurveTween(curve: Curves.easeInOut),
      ), weight: 0.3),
    ]).animate(certificateController);

    // 포트폴리오 이미지 애니메이션 컨트롤러 초기화
    final portfolioController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _portfolioImageAnimationController = portfolioController;
    
    _portfolioScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 2.0).chain(
        CurveTween(curve: Curves.easeOut),
      ), weight: 0.3),
      TweenSequenceItem(tween: Tween(begin: 2.0, end: 1.0).chain(
        CurveTween(curve: Curves.easeIn),
      ), weight: 0.3),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 0.4),
    ]).animate(portfolioController);
    
    _portfolioRotationAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.0), weight: 0.4),
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.26).chain(
        CurveTween(curve: Curves.easeInOut),
      ), weight: 0.15),
      TweenSequenceItem(tween: Tween(begin: -0.26, end: 0.26).chain(
        CurveTween(curve: Curves.easeInOut),
      ), weight: 0.15),
      TweenSequenceItem(tween: Tween(begin: 0.26, end: 0.0).chain(
        CurveTween(curve: Curves.easeInOut),
      ), weight: 0.3),
    ]).animate(portfolioController);

    _loadCachedData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
  }

  @override
  void dispose() {
    _verticalScrollController.removeListener(_handleScrollChange);
    _verticalScrollController.dispose();
    _certificateImageAnimationController?.dispose();
    _portfolioImageAnimationController?.dispose();
    super.dispose();
  }

  void _handleScrollChange() {
    final bool scrolled =
        _verticalScrollController.hasClients &&
            _verticalScrollController.offset > 10;
    if (scrolled != _isScrolled) {
      if (!mounted) return;
      setState(() {
        _isScrolled = scrolled;
      });
    }
  }

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page1_2';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          careers.clear();
          List<dynamic> careerList = data['careers'] ?? [];
          for (var career in careerList) {
            careers.add({
              'company': career['company'] ?? "",
              'task': career['task'] ?? "",
              'duration': career['duration'] ?? "",
            });
          }
          careerCount = careers.length;
          uploadedFiles = List<Map<String, dynamic>>.from(data['uploadedFiles'] ?? []);
        });
        debugPrint('📥 캐시 복원 완료 (page1_2): $cacheKey');
    } catch (e) {
        debugPrint('⚠️ 캐시 복원 실패: $e');
      }
    }
  }

  /// 캐시에 데이터 저장
  Future<void> _saveCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page1_2';
    final data = {
      'careers': careers,
      'uploadedFiles': uploadedFiles,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (page1_2): $cacheKey');
  }

  Future<void> _saveData() async {
    String userId = widget.userId.trim();
    if (userId.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      userId = prefs.getString('userId') ?? '';
    }
    if (userId.isEmpty) {
      throw Exception("로그인 정보가 없습니다.");
    }
    final careerList = careers
        .where((c) =>
            c['company']?.toString().isNotEmpty == true &&
            c['task']?.toString().isNotEmpty == true &&
            c['duration']?.toString().isNotEmpty == true)
        .map((c) => {
              'company': c['company'],
              'task': c['task'],
              'duration': c['duration'],
            })
        .toList();

    try {
      if (careers.isNotEmpty) {
        final careerResponse = await http.post(
          Uri.parse('$serverUrl/career'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'userId': userId,
            'careerList': careerList,
          }),
        );

        if (careerResponse.statusCode != 200) {
          throw Exception('경력 저장 실패');
        }
      }
    } catch (e) {
      debugPrint('저장 실패: $e');
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("저장 오류"),
          content: Text("데이터 저장 중 오류가 발생했습니다.\n${e.toString()}"),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("확인")),
          ],
        ),
      );
    }
  }

  Future<void> saveDataToServer() async {
    setState(() {
      _isSaving = true;
    });
    try {
      await _saveData();
      // 자격증 및 포트폴리오 파일 업로드
      await _uploadCertificateFiles();
      await _uploadPortfolioFiles();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("데이터 저장 중 오류가 발생했습니다. 다시 시도해주세요.")),
      );
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  void _showPopupAddCareer({Map<String, String>? existingCareer, int? index}) async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => PopupAddCareer(
        existingCareer: existingCareer,
      ),
    );
    _isDialogOpen = false;
    if (result != null && mounted) {
      setState(() {
        if (index != null) {
          careers[index] = result;
        } else {
          careers.add(result);
          careerCount++;
        }
      });
      _saveCachedData();
    }
  }

  Widget _buildCareerItem(Map<String, String> career, int index) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 5.h),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFC2C2C2), width: 0.5),
          color: Colors.white,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        "회사명",
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                      SizedBox(width: 70.w),
                      Expanded(
                        child: Text(
                          career['company']!,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.normal,
                            color: Colors.black,
                            fontFamily: 'NotoSansKR',
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () {
                        _showPopupAddCareer(existingCareer: career, index: index);
                      },
                      child: Icon(
                        Icons.edit,
                        color: Colors.grey,
                        size: 20.sp,
                      ),
                    ),
                    SizedBox(width: 10.w),
                  ],
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Row(
              children: [
                Text(
                  "근무 기간",
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
                SizedBox(width: 52.w),
                Row(
                  children: [
                    Text(
                      career['duration']!.split('~')[0].trim(),
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.normal,
                        color: Colors.black,
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                    Text(" ~ ",
                        style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                            fontFamily: 'NotoSansKR')),
                    career['duration']!.contains("재직 중")
                        ? Container(
                            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                            decoration: BoxDecoration(
                              color: Colors.black,
                              border: Border.all(
                                  color: const Color.fromARGB(255, 82, 17, 162),
                                  width: 0.3),
                              borderRadius: BorderRadius.circular(3.r),
                            ),
                            child: Text(
                              '재직 중',
                              style: TextStyle(
                                fontSize: 13.sp,
                                color: Colors.white,
                                fontWeight: FontWeight.normal,
                                fontFamily: 'NotoSansKR',
                              ),
                            ),
                          )
                        : Text(
                            career['duration']!.split('~')[1].trim(),
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.normal,
                              color: Colors.black,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Row(
              children: [
                Text(
                  "담당 업무",
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
                SizedBox(width: 50.w),
                Expanded(
                  child: Text(
                  career['task']!,
                    style: TextStyle(
                      fontSize: 14.sp,
                    fontWeight: FontWeight.normal,
                    color: Colors.black,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildCareerStep();
      case 1:
        return _buildCertificateStep();
      case 2:
        return _buildPortfolioStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // 스텝 0: 경력 추가하기
  Widget _buildCareerStep() {
    return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
        Text(
          '경력을 추가해주세요!',
                          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 100.h),
                      ...careers
                          .asMap()
                          .entries
            .map((entry) => _buildCareerItem(entry.value, entry.key))
                          .toList(),
        SizedBox(height: 20.h),
                      Padding(
          padding: EdgeInsets.symmetric(horizontal: 25.w),
                        child: AddFrame(
                          text: "+ 경력 추가하기",
                          limit: careerLimit,
                          currentCount: careers.length,
                          onAddFrame: () {
                            if (careers.length < careerLimit) {
                              _showPopupAddCareer();
                            }
                          },
                        ),
                      ),
      ],
    );
  }

  // 스텝 1: 자격증 업로드
  Widget _buildCertificateStep() {
    // 스텝 진입 시 애니메이션 실행 (1회만)
    if (!_hasCertificateAnimated && _certificateFiles.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_hasCertificateAnimated && _certificateFiles.isEmpty && _certificateImageAnimationController != null) {
          _hasCertificateAnimated = true;
          _certificateImageAnimationController!.forward();
        }
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '자격증을 인증하고 뱃지를 얻어봐요!\n자격증이 없어도 다음 단계로 진행할 수 있습니다.',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 100.h),
        _buildCertificateUploadFrame(),
        SizedBox(height: 24.h),
      ],
    );
  }

  // 스텝 2: 포트폴리오 업로드
  Widget _buildPortfolioStep() {
    // 스텝 진입 시 애니메이션 실행 (1회만)
    if (!_hasPortfolioAnimated && _portfolioFiles.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_hasPortfolioAnimated && _portfolioFiles.isEmpty && _portfolioImageAnimationController != null) {
          _hasPortfolioAnimated = true;
          _portfolioImageAnimationController!.forward();
        }
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '포트폴리오를 업로드해봐요!\n포트폴리오가 없어도 다음 단계로 진행할 수 있습니다.',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 100.h),
        _buildPortfolioUploadFrame(),
        SizedBox(height: 24.h),
      ],
    );
  }

  // 자격증 업로드 프레임
  Widget _buildCertificateUploadFrame() {
    return Center(
      child: Stack(
        children: [
          GestureDetector(
            onTap: _pickCertificateFile,
            child: Container(
              width: (MediaQuery.of(context).size.width * 0.85).clamp(300.0, 480.0),
              height: (MediaQuery.of(context).size.width * 0.85).clamp(300.0, 480.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24.r),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEAB349).withOpacity(0.35),
                    blurRadius: 32,
                    spreadRadius: 0,
                    offset: Offset.zero,
                  ),
                ],
              ),
              child: _certificateFiles.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(24.r),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.description,
                              size: 80.sp,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: 8.h),
                Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: Text(
                                _certificateFileNames.isNotEmpty ? _certificateFileNames.first : '파일',
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontFamily: 'NotoSansKR',
                                  color: Colors.grey[600],
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                        _certificateImageAnimationController != null && _certificateScaleAnimation != null && _certificateRotationAnimation != null
                            ? AnimatedBuilder(
                                animation: _certificateImageAnimationController!,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: _certificateScaleAnimation!.value,
                                    child: Transform.rotate(
                                      angle: _certificateRotationAnimation!.value,
                                      child: Image.asset(
                                        'assets/icon_img/input/license.png',
                                        width: (MediaQuery.of(context).size.width * 0.85 * 0.4).clamp(120.0, 192.0),
                                        height: (MediaQuery.of(context).size.width * 0.85 * 0.4).clamp(120.0, 192.0),
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  );
                                },
                              )
                            : Image.asset(
                                'assets/icon_img/input/license.png',
                                width: (MediaQuery.of(context).size.width * 0.85 * 0.4).clamp(120.0, 192.0),
                                height: (MediaQuery.of(context).size.width * 0.85 * 0.4).clamp(120.0, 192.0),
                                fit: BoxFit.contain,
                              ),
                        SizedBox(height: 16.h),
                        Text(
                          "자격증 업로드하기",
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'NotoSansKR',
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          "pdf, jpg, jpeg, png 파일만 업로드 가능",
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontFamily: 'NotoSansKR',
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          if (_certificateFiles.isNotEmpty)
            Positioned(
              top: 12.h,
              right: 12.w,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _certificateFiles.clear();
                    _certificateFileNames.clear();
                  });
                  _saveCachedData();
                },
                child: Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 20.sp,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 포트폴리오 업로드 프레임
  Widget _buildPortfolioUploadFrame() {
    return Center(
      child: Stack(
        children: [
          GestureDetector(
            onTap: _pickPortfolioFile,
            child: Container(
              width: (MediaQuery.of(context).size.width * 0.85).clamp(300.0, 480.0),
              height: (MediaQuery.of(context).size.width * 0.85).clamp(300.0, 480.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24.r),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEAB349).withOpacity(0.35),
                    blurRadius: 32,
                    spreadRadius: 0,
                    offset: Offset.zero,
                  ),
                ],
              ),
              child: _portfolioFiles.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(24.r),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.description,
                              size: 80.sp,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: 8.h),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: Text(
                                _portfolioFileNames.isNotEmpty ? _portfolioFileNames.first : '파일',
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontFamily: 'NotoSansKR',
                                  color: Colors.grey[600],
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _portfolioImageAnimationController != null && _portfolioScaleAnimation != null && _portfolioRotationAnimation != null
                            ? AnimatedBuilder(
                                animation: _portfolioImageAnimationController!,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: _portfolioScaleAnimation!.value,
                                    child: Transform.rotate(
                                      angle: _portfolioRotationAnimation!.value,
                                      child: Image.asset(
                                        'assets/icon_img/input/portfolio.png',
                                        width: (MediaQuery.of(context).size.width * 0.85 * 0.4).clamp(120.0, 192.0),
                                        height: (MediaQuery.of(context).size.width * 0.85 * 0.4).clamp(120.0, 192.0),
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  );
                                },
                              )
                            : Image.asset(
                                'assets/icon_img/input/portfolio.png',
                                width: (MediaQuery.of(context).size.width * 0.85 * 0.4).clamp(120.0, 192.0),
                                height: (MediaQuery.of(context).size.width * 0.85 * 0.4).clamp(120.0, 192.0),
                                fit: BoxFit.contain,
                              ),
                        SizedBox(height: 16.h),
                        Text(
                          "포트폴리오 업로드하기",
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'NotoSansKR',
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          "pdf, jpg, jpeg, png 파일만 업로드 가능",
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontFamily: 'NotoSansKR',
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          if (_portfolioFiles.isNotEmpty)
            Positioned(
              top: 12.h,
              right: 12.w,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _portfolioFiles.clear();
                    _portfolioFileNames.clear();
                  });
                  _saveCachedData();
                },
                child: Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 20.sp,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 자격증 파일 선택
  Future<void> _pickCertificateFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final fileSize = await file.length();

        if (fileSize > 200 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('파일 크기는 200MB 이하여야 합니다.')),
            );
          }
          return;
        }

        setState(() {
          _certificateFiles.clear();
          _certificateFileNames.clear();
          _certificateFiles.add(file);
          _certificateFileNames.add(result.files.single.name);
        });

        await _uploadCertificateFile(file);
      }
    } catch (e) {
      debugPrint('파일 선택 오류: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('파일 선택 중 오류가 발생했습니다.')),
        );
      }
    }
  }

  // 포트폴리오 파일 선택
  Future<void> _pickPortfolioFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final fileSize = await file.length();

        if (fileSize > 200 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('파일 크기는 200MB 이하여야 합니다.')),
            );
          }
          return;
        }

        setState(() {
          _portfolioFiles.clear();
          _portfolioFileNames.clear();
          _portfolioFiles.add(file);
          _portfolioFileNames.add(result.files.single.name);
        });

        await _uploadPortfolioFile(file);
      }
    } catch (e) {
      debugPrint('파일 선택 오류: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('파일 선택 중 오류가 발생했습니다.')),
        );
      }
    }
  }

  // 자격증 파일 업로드
  Future<void> _uploadCertificateFile(File file) async {
    try {
                            final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;

      if (userId.isEmpty) {
        throw Exception('사용자 정보를 찾을 수 없습니다');
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.itlab.io.kr/user_career_input4/uploadFiles'),
      );

      request.fields['userId'] = userId;
      request.fields['fileType'] = 'certificate';

      final filename = file.path.split('/').last;
      final ext = filename.toLowerCase();

      String contentType;
      if (ext.endsWith('.pdf')) {
        contentType = 'application/pdf';
      } else if (ext.endsWith('.png')) {
        contentType = 'image/png';
      } else {
        contentType = 'image/jpeg';
      }

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
          filename: filename,
          contentType: MediaType.parse(contentType),
        ),
      );

      final response = await request.send();

      if (response.statusCode == 200) {
        final resp = await http.Response.fromStream(response);
        final json = jsonDecode(resp.body);
        
        if (mounted) {
          setState(() {
            uploadedFiles.removeWhere((f) => f['fileType'] == 'certificate');
            uploadedFiles.add({
              'fileType': 'certificate',
              's3Url': json['s3Url'] ?? '',
              'fileId': json['fileId'] ?? '',
            });
          });
          _saveCachedData();
        }
      } else {
        throw Exception('파일 업로드 실패: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('파일 업로드 오류: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('파일 업로드 실패: $e')),
        );
      }
    }
  }

  // 포트폴리오 파일 업로드
  Future<void> _uploadPortfolioFile(File file) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;

      if (userId.isEmpty) {
        throw Exception('사용자 정보를 찾을 수 없습니다');
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.itlab.io.kr/user_career_input4/uploadFiles'),
      );

      request.fields['userId'] = userId;
      request.fields['fileType'] = 'portfolio';

      final filename = file.path.split('/').last;
      final ext = filename.toLowerCase();

      String contentType;
      if (ext.endsWith('.pdf')) {
        contentType = 'application/pdf';
      } else if (ext.endsWith('.png')) {
        contentType = 'image/png';
      } else {
        contentType = 'image/jpeg';
      }

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
          filename: filename,
          contentType: MediaType.parse(contentType),
        ),
      );

      final response = await request.send();

      if (response.statusCode == 200) {
        final resp = await http.Response.fromStream(response);
        final json = jsonDecode(resp.body);
        
        if (mounted) {
          setState(() {
            uploadedFiles.removeWhere((f) => f['fileType'] == 'portfolio');
            uploadedFiles.add({
              'fileType': 'portfolio',
              's3Url': json['s3Url'] ?? '',
              'fileId': json['fileId'] ?? '',
            });
          });
          _saveCachedData();
        }
      } else {
        throw Exception('파일 업로드 실패: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('파일 업로드 오류: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('파일 업로드 실패: $e')),
        );
      }
    }
  }

  // 자격증 파일들 일괄 업로드
  Future<void> _uploadCertificateFiles() async {
    for (var file in _certificateFiles) {
      await _uploadCertificateFile(file);
    }
  }

  // 포트폴리오 파일들 일괄 업로드
  Future<void> _uploadPortfolioFiles() async {
    for (var file in _portfolioFiles) {
      await _uploadPortfolioFile(file);
    }
  }

  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        return true; // 경력은 선택사항
      case 1:
        return true; // 자격증은 선택사항
      case 2:
        return true; // 포트폴리오는 선택사항
      default:
        return false;
    }
  }

  // 다음 스텝으로 이동
  void _nextStep() {
    if (!_isNextButtonEnabled) return;

    _saveCachedData();

    if (stepIndex < 2) {
      setState(() {
        stepIndex++;
      });
      
      if (_verticalScrollController.hasClients) {
        _verticalScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }
  }

  // 이전 스텝으로 이동 또는 이전 페이지로 이동
  void _previousStep() async {
    if (stepIndex > 0) {
      setState(() {
        stepIndex--;
      });
      
      if (_verticalScrollController.hasClients) {
        _verticalScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } else {
      await _saveCachedData();
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;
                            if (userId.isNotEmpty) {
        await prefs.setString('career_input_progress_$userId', 'career_1');
                              debugPrint('📍 진행 상태 되돌림: career_1 (학력 입력)');
                            }

                            if (mounted) {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
            builder: (_) => UserEducationInput(userId: userId),
                                ),
                              );
                            }
    }
  }

  Widget _buildBottomButton() {
    final isLastStep = stepIndex == 2;

    return Container(
      padding: EdgeInsets.all(16.r),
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
            Expanded(
              child: SizedBox(
                height: 52.h,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _previousStep,
                          style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade100,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    "뒤로",
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 12.w),
                      Expanded(
              child: SizedBox(
                height: 52.h,
                        child: ElevatedButton(
                  onPressed: _isSaving || !_isNextButtonEnabled
                      ? null
                      : (isLastStep
                          ? () async {
                              await saveDataToServer();

                            final prefs = await SharedPreferences.getInstance();
                              final userId = prefs.getString('userId') ?? widget.userId;
                            if (userId.isNotEmpty) {
                              await prefs.setString(
                                    'career_input_progress_$userId', 'career_2_2');
                              debugPrint('📍 진행 상태 저장: career_2_2');
                            }

                              if (mounted) {
                                // 체크포인트 팝업 표시 (하단 버튼 포함)
                                showCheckPointPopupWithButtons(
                                  context,
                                  userId: userId,
                                  onNoTap: _handleCheckPointNo,
                                  onYesTap: _handleCheckPointYes,
                                  yesButtonText: "네! 포트폴리오가 있어요!",
                                  title: '준비된 포트폴리오 자료가 있나요?',
                                );
                              }
                            }
                          : _nextStep),
                  style: ButtonStyle(
                    elevation: MaterialStateProperty.all(0),
                    shape: MaterialStateProperty.all(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    backgroundColor: MaterialStateProperty.resolveWith((states) {
                      if (states.contains(MaterialState.disabled)) {
                        return Colors.grey.shade700;
                      }
                      return const Color(0xFFEAB349);
                    }),
                  ),
                          child: _isSaving
                      ? SizedBox(
                          width: 24.w,
                          height: 24.h,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isLastStep ? "저장" : "다음",
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'NotoSansKR',
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
                ),
              ],
            ),
          ),
    );
  }

  // 체크포인트 "아니요!" 버튼 핸들러
  void _handleCheckPointNo() {
    // 3_select_job_category.dart로 이동
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const UserCareerInputJob(),
      ),
    );
  }

  // 체크포인트 "네! 포트폴리오가 있어요!" 버튼 핸들러
  void _handleCheckPointYes() {
    // 포트폴리오 업로드 스텝은 이미 현재 스텝이므로 그대로 유지
    // 추가 동작이 필요하면 여기에 구현
  }

  @override
  Widget build(BuildContext context) {
    final double navBottomPadding = 16.h;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60.0 + navBottomPadding),
        child: TopNavigationBarNomalForm(
          title: '프로필 정보',
          isScrolled: _isScrolled,
          bottomPadding: navBottomPadding,
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  controller: _verticalScrollController,
                  padding: EdgeInsets.only(
                    left: 16.w,
                    right: 16.w,
                    top: 16.h,
                    bottom: 20.h,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "채용에 도움이 되는 정보를 입력해주세요!",
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                      SizedBox(height: 12.h),
                      _buildStepContent(),
                    ],
                  ),
                ),
              ),
              _buildBottomButton(),
            ],
          ),
        ],
      ),
    );
  }
}
