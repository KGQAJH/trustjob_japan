import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../maching_card/corp/match_card_all_list_corp.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class corpCareerbasicState extends StatefulWidget {
  final bool isEditMode; // 수정 모드 여부
  final Map<String, dynamic>? existingData; // 기존 데이터

  const corpCareerbasicState({
    Key? key,
    this.isEditMode = false,
    this.existingData,
  }) : super(key: key);

  @override
  corpCareerInputbasicState createState() => corpCareerInputbasicState();
}

class corpCareerInputbasicState extends State<corpCareerbasicState> with TickerProviderStateMixin {
  // 스텝 관리 (0-2, 총 3개 스텝)
  int stepIndex = 0;
  
  // 각 섹션별 선택 상태
  List<String> selectedSmoke = []; // 흡연 여부 (단일 선택)
  List<String> selectedDrunk = []; // 음주 여부 (단일 선택)
  List<String> selectedReligion = []; // 종교 여부 (단일 선택)

  bool _isSaving = false;

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;
  
  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};
  
  // 흡연 여부 옵션
  final List<String> _smokeOptions = [
    "비흡연", "금연중", "전자담배", "흡연중",
  ];
  
  // 음주 여부 옵션
  final List<String> _drunkOptions = [
    '안 마셔요', '가끔 마셔요', '즐기는 편',
  ];
  
  // 종교 여부 옵션
  final List<String> _religionOptions = [
    "무교", "기독교", "천주교", "불교", "원불교", "기타", "선택안함",
  ];
  
  // 스텝별 제목
  final List<String> _stepTitles = [
    '지원자의 흡연 여부를 선택해주세요!',
    '지원자의 음주 여부를 선택해주세요!',
    '지원자의 종교 여부를 선택해주세요!',
  ];

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      selectedSmoke = _parseList(keywordData['smoke']);
      selectedDrunk = _parseList(keywordData['drunk']);
      selectedReligion = _parseList(keywordData['religion']);
    });
  }

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    
    // 수정 모드면 기존 데이터 로드, 아니면 DB에서 불러오기
    if (widget.isEditMode && widget.existingData != null) {
      setData(widget.existingData!);
    } else {
      _loadDataFromDB();
    }
    
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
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
    for (var controller in _checkAnimationControllers.values) {
      controller.dispose();
    }
    _checkAnimationControllers.clear();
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

  /// DB에서 데이터 불러오기
  Future<void> _loadDataFromDB() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null || corpId.isEmpty) return;

    try {
      debugPrint('📡 DB에서 추가 정보 불러오기 시작: corpId=$corpId');

      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/corp-data/all?corpId=$corpId'),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['ok'] == true && responseData['data'] != null) {
          final data = responseData['data'];
          final userKeywords = data['user_keywords'] as Map<String, dynamic>? ?? {};

          setState(() {
            selectedSmoke = _parseList(userKeywords['smoke']);
            selectedDrunk = _parseList(userKeywords['drunk']);
            selectedReligion = _parseList(userKeywords['religion']);
          });

          debugPrint('✅ DB 데이터 로드 완료: smoke=$selectedSmoke, drunk=$selectedDrunk, religion=$selectedReligion');
        }
      } else {
        debugPrint('⚠️ DB 조회 실패: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ DB 데이터 로드 오류: $e');
    }
  }

  /// 다양한 형식의 데이터를 List<String>으로 변환
  List<String> _parseList(dynamic value) {
    if (value == null) return [];

    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }

    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return [];

      // JSON 배열 형식인지 확인
      if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
        try {
          final decoded = jsonDecode(trimmed);
          if (decoded is List) {
            return decoded.map((e) => e.toString()).toList();
          }
        } catch (e) {
          debugPrint('⚠️ JSON 파싱 실패: $e');
        }
      }

      // 쉼표로 구분된 문자열
      return trimmed.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }

    return [value.toString()];
  }

  /// 캐시에 데이터 저장
  Future<void> _saveCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null || corpId.isEmpty) return;

    final cacheKey = 'corp_career_input_cache_${corpId}_page6';
    final data = {
      'selectedSmoke': selectedSmoke,
      'selectedDrunk': selectedDrunk,
      'selectedReligion': selectedReligion,
      'stepIndex': stepIndex,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (corp_page6): $cacheKey');
  }

  /// 서버로 데이터 전송
  Future<void> _saveKeywordData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    final Map<String, dynamic> payload = {'corpId': corpId};

    if (selectedSmoke.isNotEmpty) payload['smoke'] = selectedSmoke;
    if (selectedDrunk.isNotEmpty) payload['drunk'] = selectedDrunk;
    if (selectedReligion.isNotEmpty) payload['religion'] = selectedReligion;

    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/corp_career_input4/saveCorpKeywordData'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (res.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );
      } else {
        debugPrint('❌ 저장 실패: ${res.body}');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("저장에 실패했습니다.")),
        );
      }
    } catch (e) {
      debugPrint('❌ 서버 오류: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  Map<String, dynamic> getKeywordData() {
    return {
      "smoke": selectedSmoke,
      "drunk": selectedDrunk,
      "religion": selectedReligion,
    };
  }

  Future<void> saveKeywordData() async {
    await _saveKeywordData();
  }

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildSmokeStep();
      case 1:
        return _buildDrunkStep();
      case 2:
        return _buildReligionStep();
      default:
        return const SizedBox.shrink();
    }
  }
  
  // 체크박스 위젯 (애니메이션 포함)
  Widget _buildCheckboxItem({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    if (!_checkAnimationControllers.containsKey(label)) {
      _checkAnimationControllers[label] = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 400),
      );
    }
    final controller = _checkAnimationControllers[label]!;

    if (isSelected && controller.status != AnimationStatus.completed) {
      controller.forward();
    } else if (!isSelected && controller.status != AnimationStatus.dismissed) {
      controller.reverse();
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: isSelected ? Colors.grey.shade200 : Colors.white,
          border: isSelected ? Border.all(
            color: Colors.grey.shade300,
            width: 1,
          ) : null,
          borderRadius: BorderRadius.circular(0.r),
        ),
        child: Row(
            children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black,
                ),
              ),
            ),
            SizedBox(width: 12.w),
            AnimatedBuilder(
              animation: controller,
              builder: (context, child) {
                return CustomPaint(
                  size: Size(24.w, 24.w),
                  painter: CheckmarkPainter(
                    progress: controller.value,
                    color: const Color(0xFFEAB349),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
  
  // 스텝 0: 흡연 여부
  Widget _buildSmokeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _stepTitles[0],
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._smokeOptions.map((option) {
          final isSelected = selectedSmoke.contains(option);
          return _buildCheckboxItem(
            label: option,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  selectedSmoke.clear();
                } else {
                  selectedSmoke = [option]; // 단일 선택
                }
              });
              _saveCachedData();
            },
          );
        }),
      ],
    );
  }
  
  // 스텝 1: 음주 여부
  Widget _buildDrunkStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _stepTitles[1],
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._drunkOptions.map((option) {
          final isSelected = selectedDrunk.contains(option);
          return _buildCheckboxItem(
            label: option,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  selectedDrunk.clear();
                } else {
                  selectedDrunk = [option]; // 단일 선택
                }
              });
              _saveCachedData();
            },
          );
        }),
      ],
    );
  }
  
  // 스텝 2: 종교 여부
  Widget _buildReligionStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _stepTitles[2],
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._religionOptions.map((option) {
          final isSelected = selectedReligion.contains(option);
          return _buildCheckboxItem(
            label: option,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  selectedReligion.clear();
                } else {
                  selectedReligion = [option]; // 단일 선택
                }
              });
              _saveCachedData();
            },
          );
        }),
      ],
    );
  }
  
  // 스텝 3: 희망하는 지원자의 장점
  
  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        return selectedSmoke.isNotEmpty;
      case 1:
        return selectedDrunk.isNotEmpty;
      case 2:
        return selectedReligion.isNotEmpty;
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
  
  // 이전 스텝으로 이동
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
      _saveCachedData();
    } else {
      if (widget.isEditMode) {
        // 수정 모드면 프로필로 이동
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      } else {
        await _saveCachedData();
        if (mounted) {
          Navigator.pop(context); // 뒤로가기
        }
      }
    }
  }
  
  // 하단 버튼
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
                    stepIndex > 0 ? "이전" : "뒤로",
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
                              if (_isSaving) return;
                              setState(() {
                                _isSaving = true;
                              });

                              await _saveKeywordData();

                              setState(() {
                                _isSaving = false;
                              });

                              if (mounted) {
                                if (widget.isEditMode) {
                                  // 수정 모드면 프로필로 이동
                                  Navigator.of(context).pop(true);
                                } else {
                                  // 추가 정보 입력 완료 - 진행 상태 삭제 후 기업 데일리 페이지로 이동
                                  final prefs = await SharedPreferences.getInstance();
                                  final corpId = prefs.getString('corpId');

                                  if (corpId != null && corpId.isNotEmpty) {
                                    await prefs.remove('corp_career_input_progress_$corpId');
                                    debugPrint('🗑️ [완료] 기업 경력 입력 진행 상태 삭제');
                                  }

                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (_) => MatchCardAllListCorp(
                                        title: "데일리",
                                        corpId: corpId ?? '',
                                      ),
                                    ),
                                  );
                                }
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
                          child: Lottie.asset(
                            'assets/lottie/loading_ui.json',
                            fit: BoxFit.contain,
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

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight = dynamicTopPadding + 50.h; // dynamicTopPadding + title area
    
    // 하단 버튼 높이 계산 (SafeArea 포함)
    final double bottomButtonHeight = 52.h + 32.r + media.viewPadding.bottom; // 버튼 높이 + padding + SafeArea

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 상단 콘텐츠 영역 (하단 버튼 높이만큼 bottom padding 추가)
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomButtonHeight),
              child: Column(
                children: [
                  SizedBox(height: navHeight),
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
                            "지원자 흡연·음주·종교·특기 정보",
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
                ],
              ),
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
            child: TopNavigationBarNomalForm(
              title: '기업 정보 등록',
              isScrolled: false, // 내부 그라데이션 비활성화 (별도 그라데이션 오버레이 사용)
              onBack: null, // 헤더의 뒤로 버튼 제거
              currentStep: 9,
              totalSteps: 9,
            ),
          ),

          // 하단 버튼 (고정)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomButton(),
          ),
        ],
      ),
    );
  }
}

// 체크마크 그리기 Painter
class CheckmarkPainter extends CustomPainter {
  final double progress;
  final Color color;

  CheckmarkPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final width = size.width;
    final height = size.height;

    final checkPath = Path();
    checkPath.moveTo(width * 0.2, height * 0.5);
    checkPath.lineTo(width * 0.45, height * 0.75);
    checkPath.lineTo(width * 0.8, height * 0.25);

    final metrics = checkPath.computeMetrics().first;
    final totalLength = metrics.length;
    final animatedLength = totalLength * progress;

    final animatedPath = Path();
    final extractPath = metrics.extractPath(0, animatedLength);
    animatedPath.addPath(extractPath, Offset.zero);

    canvas.drawPath(animatedPath, paint);
  }

  @override
  bool shouldRepaint(CheckmarkPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
