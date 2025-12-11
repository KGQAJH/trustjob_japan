import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../maching_card/user/match_card_all_list.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class UserCareerbasicState extends StatefulWidget {
  final bool isEditMode;
  final Map<String, dynamic>? existingData;

  const UserCareerbasicState({
    Key? key,
    this.isEditMode = false,
    this.existingData,
  }) : super(key: key);

  @override
  UserCareerInputbasicState createState() => UserCareerInputbasicState();
}

class UserCareerInputbasicState extends State<UserCareerbasicState> with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex = 0; // 0: 흡연, 1: 음주, 2: 종교, 3: 특기
  
  bool _isSaving = false;

  List<String> selectedSmoke = [];
  List<String> selectedDrunk = [];
  List<String> selectedReligion = [];
  List<String> selectedSpecialty = [];
  
  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;
  
  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};

  // 옵션 리스트
  static final List<String> smokeOptions = [
    "비흡연", "금연중", "전자담배", "흡연중",
  ];
  
  static final List<String> drunkOptions = [
    '안 마셔요', '가끔 마셔요', '즐기는 편',
  ];
  
  static final List<String> religionOptions = [
    "무교", "기독교", "천주교", "불교", "원불교", "기타", "선택안함",
  ];
  
  static final List<String> specialtyOptions = [
    "커뮤니케이션", "문제 해결 능력", "팀워크/협업", "빠른 학습 능력",
    "리더십", "시간 관리", "멀티태스킹", "문서 작성",
    "프레젠테이션/발표", "서비스 마인드", "외국어 능력", "데이터 분석",
    "디자인 툴 활용", "SNS·콘텐츠 제작", "마케팅 감각", "협상·세일즈 스킬",
    "창의적인 아이디어", "분석적 사고", "통계 해석", "스트레스 관리",
    "긍정 마인드", "글로벌 이해",
  ];

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      selectedSmoke = List<String>.from(keywordData['smoke'] ?? []);
      selectedDrunk = List<String>.from(keywordData['drunk'] ?? []);
      selectedReligion = List<String>.from(keywordData['religion'] ?? []);
      selectedSpecialty = List<String>.from(keywordData['specialty'] ?? []);
    });
  }

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    _loadDataFromDB();
    _saveProgressState(); // 진행 상태 저장
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
  }

  /// 진행 상태 저장 (리로드 시 복원을 위해)
  Future<void> _saveProgressState() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null || userId.isEmpty) return;

    if (widget.isEditMode) {
      // 수정 모드에서는 진행 상태를 삭제 (이미 저장된 상태가 있을 수 있음)
      await prefs.remove('selfintro_input_progress_$userId');
      await prefs.remove('additional_input_progress_$userId');
      debugPrint('🗑️ [수정 모드 진입] 자기소개/추가정보 진행 상태 삭제');
      return;
    }

    await prefs.setString('additional_input_progress_$userId', 'additional');
    debugPrint('📍 추가정보 페이지 진행 상태 저장: additional');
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

  /// DB에서 데이터 로드
  Future<void> _loadDataFromDB() async {
    // 수정 모드이고 existingData가 있으면 우선 사용
    if (widget.isEditMode && widget.existingData != null) {
      try {
        final data = widget.existingData!;
        setState(() {
          // 서버에서 받은 데이터 형식에 맞게 파싱
          if (data['smoke'] != null) {
            if (data['smoke'] is List) {
              selectedSmoke = List<String>.from(data['smoke']);
            } else if (data['smoke'] is String) {
              selectedSmoke = data['smoke'].split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
            }
          }
          if (data['drunk'] != null) {
            if (data['drunk'] is List) {
              selectedDrunk = List<String>.from(data['drunk']);
            } else if (data['drunk'] is String) {
              selectedDrunk = data['drunk'].split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
            }
          }
          if (data['religion'] != null) {
            if (data['religion'] is List) {
              selectedReligion = List<String>.from(data['religion']);
            } else if (data['religion'] is String) {
              selectedReligion = data['religion'].split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
            }
          }
          if (data['specialty'] != null) {
            if (data['specialty'] is List) {
              selectedSpecialty = List<String>.from(data['specialty']);
            } else if (data['specialty'] is String) {
              selectedSpecialty = data['specialty'].split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
            }
          }
          stepIndex = 0; // 첫 번째 스텝으로
        });
        debugPrint('📥 수정 모드 데이터 로드 완료');
        return;
      } catch (e) {
        debugPrint('⚠️ 수정 모드 데이터 로드 실패: $e');
      }
    }

    // DB에서 데이터 로드
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null || userId.isEmpty) return;

    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/user_career_input3/getKeywordData/$userId'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['ok'] == true && json['data'] != null) {
          final data = json['data'];
          if (mounted) {
            setState(() {
              // Parse arrays from API
              if (data['smoke'] != null) {
                if (data['smoke'] is List) {
                  selectedSmoke = List<String>.from(data['smoke']);
                } else if (data['smoke'] is String) {
                  selectedSmoke = data['smoke'].split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                }
              }
              if (data['drunk'] != null) {
                if (data['drunk'] is List) {
                  selectedDrunk = List<String>.from(data['drunk']);
                } else if (data['drunk'] is String) {
                  selectedDrunk = data['drunk'].split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                }
              }
              if (data['religion'] != null) {
                if (data['religion'] is List) {
                  selectedReligion = List<String>.from(data['religion']);
                } else if (data['religion'] is String) {
                  selectedReligion = data['religion'].split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                }
              }
              if (data['specialty'] != null) {
                if (data['specialty'] is List) {
                  selectedSpecialty = List<String>.from(data['specialty']);
                } else if (data['specialty'] is String) {
                  selectedSpecialty = data['specialty'].split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                }
              }
              stepIndex = 0;
            });
            debugPrint('📥 DB에서 추가정보 데이터 로드 완료');
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ DB 데이터 로드 실패: $e');
    }
  }


  /// 서버로 데이터 전송
  Future<void> _saveKeywordData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    final Map<String, dynamic> payload = {'userId': userId};

    if (selectedSmoke.isNotEmpty) payload['smoke'] = selectedSmoke;
    if (selectedDrunk.isNotEmpty) payload['drunk'] = selectedDrunk;
    if (selectedReligion.isNotEmpty) payload['religion'] = selectedReligion;
    if (selectedSpecialty.isNotEmpty) payload['specialty'] = selectedSpecialty;

    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/user_career_input3/saveKeywordData'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      debugPrint('📥 추가 정보 저장 응답: ${res.statusCode} - ${res.body}');
      
      if (res.statusCode == 200) {
        debugPrint("✅ 추가 정보 저장 성공");
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );
      } else {
        debugPrint('❌ 저장 실패: ${res.statusCode} - ${res.body}');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("저장에 실패했습니다: ${res.statusCode}")),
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
      "specialty": selectedSpecialty,
    };
  }

  Future<void> saveKeywordData() async {
    await _saveKeywordData();
  }

  // 체크박스 위젯 (애니메이션 포함)
  Widget _buildCheckboxItem({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    // 애니메이션 컨트롤러 가져오기 또는 생성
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

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildSmokeStep();
      case 1:
        return _buildDrunkStep();
      case 2:
        return _buildReligionStep();
      case 3:
        return _buildSpecialtyStep();
      default:
        return const SizedBox.shrink();
    }
  }
  
  // 스텝 0: 흡연 선택
  Widget _buildSmokeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '흡연 여부를 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ...smokeOptions.map((smoke) {
          final isSelected = selectedSmoke.contains(smoke);
          return _buildCheckboxItem(
            label: smoke,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  selectedSmoke.remove(smoke);
                } else {
                  selectedSmoke = [smoke]; // 단일 선택
                }
              });
            },
          );
        }),
      ],
    );
  }
  
  // 스텝 1: 음주 선택
  Widget _buildDrunkStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '음주 여부를 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ...drunkOptions.map((drunk) {
          final isSelected = selectedDrunk.contains(drunk);
          return _buildCheckboxItem(
            label: drunk,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  selectedDrunk.remove(drunk);
                } else {
                  selectedDrunk = [drunk]; // 단일 선택
                }
              });
            },
          );
        }),
      ],
    );
  }
  
  // 스텝 2: 종교 선택
  Widget _buildReligionStep() {
    return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
        Text(
          '종교를 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ...religionOptions.map((religion) {
          final isSelected = selectedReligion.contains(religion);
          return _buildCheckboxItem(
            label: religion,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  selectedReligion.remove(religion);
                } else {
                  selectedReligion = [religion]; // 단일 선택
                }
              });
            },
          );
        }),
      ],
    );
  }
  
  // 스텝 3: 특기 선택
  Widget _buildSpecialtyStep() {
    return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
        Text(
          '특기를 선택해주세요! (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ...specialtyOptions.map((specialty) {
          final isSelected = selectedSpecialty.contains(specialty);
          return _buildCheckboxItem(
            label: specialty,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  selectedSpecialty.remove(specialty);
                } else {
                  if (selectedSpecialty.length < 3) {
                    selectedSpecialty.add(specialty);
                  }
                }
              });
            },
          );
        }),
      ],
    );
  }
  
  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        return selectedSmoke.isNotEmpty;
      case 1:
        return selectedDrunk.isNotEmpty;
      case 2:
        return selectedReligion.isNotEmpty;
      case 3:
        return selectedSpecialty.isNotEmpty;
      default:
        return false;
    }
  }
  
  // 다음 스텝으로 이동
  void _nextStep() {
    if (!_isNextButtonEnabled) return;
    
    
    if (stepIndex < 3) {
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
    } else {
      // 수정 모드이고 첫 번째 스텝이면 profile_user.dart로 이동
      if (widget.isEditMode) {
        if (mounted) {
          Navigator.pop(context, true);
        }
        return;
      }

      if (mounted) {
        Navigator.pop(context);
      }
    }
  }
  
  // 하단 버튼
  Widget _buildBottomButton() {
    final isLastStep = stepIndex == 3;
    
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
                              if (_isSaving) return;
                              setState(() {
                                _isSaving = true;
                              });
                              
                              await _saveKeywordData();

                              // 수정 모드이면 profile_user.dart로 이동
                              if (widget.isEditMode) {
                                // 수정 모드에서도 진행 상태 삭제
                                final prefs = await SharedPreferences.getInstance();
                                final userId = prefs.getString('userId') ?? '';
                                await prefs.remove('selfintro_input_progress_$userId');
                                await prefs.remove('additional_input_progress_$userId');
                                debugPrint('🗑️ [수정 모드] 자기소개/추가정보 진행 상태 삭제');

                                setState(() {
                                  _isSaving = false;
                                });
                                if (mounted) {
                                  Navigator.pop(context, true);
                                }
                                return;
                              }

                              setState(() {
                                _isSaving = false;
                              });

                                if (mounted) {
                                final prefs = await SharedPreferences.getInstance();
                                  final userId = prefs.getString('userId');

                                  // 진행 상태 삭제 (모든 입력 완료)
                                  await prefs.remove('career_input_progress_$userId');
                                  await prefs.remove('school_input_progress_$userId');
                                  await prefs.remove('selfintro_input_progress_$userId');
                                  await prefs.remove('additional_input_progress_$userId');
                                  await prefs.remove('shape_input_progress_$userId');
                                  debugPrint('🗑️ 모든 프로필 입력 진행 상태 삭제 (완료)');

                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (_) => MatchCardAllList(
                                        title: "데일리",
                                        userId: userId ?? '',
                                        currentUserType: 'user',
                                      ),
                                    ),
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
    final double navHeight = dynamicTopPadding + 50.h;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 스크롤 컨텐츠 (네비게이션 높이만큼 padding 추가)
          Positioned.fill(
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
                          "추가 정보를 입력해주세요!",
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
              title: '프로필 정보',
              isScrolled: false,
              currentStep: 8,
              totalSteps: 8,
            ),
          ),
        ],
      ),
    );
  }
}

// 체크마크 그리기 Painter (볼펜으로 그리는 듯한 애니메이션)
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

    // 체크마크 경로
    final checkPath = Path();
    checkPath.moveTo(width * 0.2, height * 0.5);
    checkPath.lineTo(width * 0.45, height * 0.75);
    checkPath.lineTo(width * 0.8, height * 0.25);

    // 경로를 따라 애니메이션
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
