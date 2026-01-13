import 'package:flutter/material.dart';
import '3_select_job_category.dart';
import '5_select_personality.dart';
import '99_check_point.dart'; // showMatchingScoreWarningPopup
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../components/top_navigation_bar_nomal_form.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class UserCareerInputJobType extends StatefulWidget {
  final bool isEditMode;
  final Map<String, dynamic>? existingData;
  final int? popupType; // ✅ 팝업 타입 (1: 이미지, 2: 소개, 3: 필수)

  const UserCareerInputJobType({
    Key? key,
    this.isEditMode = false,
    this.existingData,
    this.popupType, // ✅ 팝업 타입 추가
  }) : super(key: key);

  @override
  UserCareerInputJobTypeState createState() => UserCareerInputJobTypeState();
}

class UserCareerInputJobTypeState extends State<UserCareerInputJobType>
    with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex = 0; // 0: 근무 형태, 1: 재직기간, 2: 출근 가능 날짜, 3: 급여

  List<String> _selectedWorkTypes = []; // 선택된 근무 형태 목록
  String _selectedWorkPeriod = "";
  String _selectedWorkDate = "";
  String _selectedWorkPay = "";
  bool _isSaving = false;

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;

  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};

  // 근무 형태 옵션
  static final List<String> workTypeOptions = [
    '정규직',
    '계약직',
    '아르바이트',
    '프리랜서',
    '인턴',
  ];

  // 재직기간 옵션 (Corp와 통일)
  final List<String> _workPeriodOptions = [
    '1개월',
    '3개월',
    '6개월',
    '1년 이상',
    '상관없음',
  ];

  // 출근 가능 날짜 옵션
  final List<String> _workDateOptions = [
    '즉시 가능',
    '일주일 내 가능',
    '한달 내 가능',
    '상관없음',
  ];

  // 급여 옵션
  final List<String> _workPayOptions = [
    '협의',
    '최저 시급 이상',
    '상관 없음',
  ];

  void setData(Map<String, dynamic> jobPref) {
    setState(() {
      _selectedWorkTypes = parseList(jobPref['work_types'] ?? []);
      _selectedWorkPeriod = jobPref['period'] ?? "";
      String rawDate = jobPref['date']?.toString() ?? "";
      _selectedWorkDate =
          rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
      _selectedWorkPay = jobPref['pay']?.toString() ?? "";
    });
  }

  List<String> parseList(dynamic raw) {
    try {
      if (raw is String) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e.toString().trim()).toList();
          }
        } catch (_) {
          return raw.split(',').map((e) => e.trim()).toList();
        }
      }

      if (raw is List) {
        return raw
            .expand((item) {
              try {
                final decoded = jsonDecode(item);
                if (decoded is List) {
                  return decoded;
                } else {
                  return [decoded.toString()];
                }
              } catch (_) {
                return [item.toString()];
              }
            })
            .map((e) => e.toString().trim())
            .toList();
      }
    } catch (e) {
      // parseList 오류 처리
    }

    return [];
  }

  Future<void> _saveJobData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    final Map<String, dynamic> jobData = {
      'userId': userId,
    };

    // 근무 형태 추가 (백엔드 필드명: workTypes)
    if (_selectedWorkTypes.isNotEmpty) {
      jobData['workTypes'] = _selectedWorkTypes;
    }

    final wc = <String, dynamic>{};
    if (_selectedWorkPeriod.isNotEmpty) wc['period'] = _selectedWorkPeriod;
    if (_selectedWorkDate.isNotEmpty) wc['date'] = _selectedWorkDate;
    if (_selectedWorkPay.isNotEmpty) wc['pay'] = _selectedWorkPay;
    if (wc.isNotEmpty) jobData['workingConditions'] = wc;

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/user_career_input2/saveJobData'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(jobData),
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("근무 정보가 저장되었습니다.")),
        );

        // 수정 모드가 아닐 때만 진행 상태 저장
        if (!widget.isEditMode && userId.isNotEmpty) {
          await prefs.setString('career_input_progress_$userId', 'career_3');
        }

        // 수정 모드면 Navigator 이동 생략 (호출부에서 처리)
        if (widget.isEditMode) return;

        // ✅ 팝업 모드일 때는 데일리 페이지로 돌아감 (work_type만 필요하므로)
        if (widget.popupType == 3) {
          // 팝업에서 이동한 경우 데일리 페이지로 돌아감
          Navigator.of(context).popUntil((route) => route.isFirst || route.settings.name == '/match_card_all_list');
          return;
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const UserCareerInputKeyWord()),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("저장에 실패했습니다: ${response.statusCode}")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    _loadDataFromDB(); // ✅ DB에서 데이터 복원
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
    final bool scrolled = _verticalScrollController.hasClients &&
        _verticalScrollController.offset > 10;
    if (scrolled != _isScrolled) {
      if (!mounted) return;
      setState(() {
        _isScrolled = scrolled;
      });
    }
  }

  /// DB에서 데이터 복원
  Future<void> _loadDataFromDB() async {
    // 수정 모드이고 existingData가 있으면 우선 사용
    if (widget.isEditMode && widget.existingData != null) {
      try {
        final data = widget.existingData!;
        final workingConditions = data['workingConditions'] ?? data;
        setState(() {
          _selectedWorkTypes = parseList(data['work_types'] ?? []);
          _selectedWorkPeriod = workingConditions['period']?.toString() ?? "";
          final rawDate = workingConditions['date']?.toString() ?? "";
          _selectedWorkDate =
              rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
          _selectedWorkPay = workingConditions['pay']?.toString() ?? "";
          stepIndex = 0; // 첫 번째 스텝으로
        });
        return;
      } catch (e) {
        // 수정 모드 데이터 로드 실패 처리
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null || userId.isEmpty) return;

    // DB에서 근무 조건 데이터 조회
    try {
      final response = await http.get(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/user_career_input2/getJobData/$userId'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['ok'] == true && json['data'] != null) {
          final data = json['data'];
          final workingConditions = data['workingConditions'] ?? {};
          if (mounted) {
            setState(() {
              _selectedWorkTypes = List<String>.from(data['workTypes'] ?? []);
              _selectedWorkPeriod =
                  workingConditions['period']?.toString() ?? "";
              final rawDate = workingConditions['date']?.toString() ?? "";
              _selectedWorkDate =
                  rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
              _selectedWorkPay = workingConditions['pay']?.toString() ?? "";
              stepIndex = 0;
            });
          }
        }
      }
    } catch (e) {
      // DB 조회 오류 처리
    }

    // 진행 상태 복원 (페이지 이동용)
    final progressState = prefs.getString('work_type_progress_$userId');
    if (progressState != null) {
      if (progressState == 'work_1') {
        setState(() {
          stepIndex = 1; // 근무 기간 페이지
        });
      } else if (progressState == 'work_2') {
        setState(() {
          stepIndex = 2; // 근무 요일 페이지
        });
      } else if (progressState == 'work_3') {
        setState(() {
          stepIndex = 3; // 급여 페이지
        });
      }
    }
  }

  Future<void> saveJobData() async {
    await _saveJobData();
  }

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildWorkTypeStep();
      case 1:
        return _buildWorkPeriodStep();
      case 2:
        return _buildWorkDateStep();
      case 3:
        return _buildWorkPayStep();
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
          border: isSelected
              ? Border.all(
                  color: Colors.grey.shade300,
                  width: 1,
                )
              : null,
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

  // 스텝 0: 근무 형태 선택
  Widget _buildWorkTypeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '근무 형태를 선택해주세요!(최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ...workTypeOptions.map((workType) {
          final isSelected = _selectedWorkTypes.contains(workType);
          return _buildCheckboxItem(
            label: workType,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedWorkTypes.remove(workType);
                } else {
                  // 최대 3개까지 선택 가능
                  if (_selectedWorkTypes.length < 3) {
                    _selectedWorkTypes.add(workType);
                  } else {
                    // 최대 개수 초과 시 알림
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('근무형태는 최대 3개까지 선택 가능합니다.'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                }
              });
            },
          );
        }),
      ],
    );
  }

  // 스텝 1: 재직기간 선택
  Widget _buildWorkPeriodStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '재직기간을 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._workPeriodOptions.map((period) {
          final isSelected = _selectedWorkPeriod == period;
          return _buildCheckboxItem(
            label: period,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                _selectedWorkPeriod = isSelected ? "" : period;
              });
            },
          );
        }),
      ],
    );
  }

  // 스텝 2: 출근 가능 날짜 선택
  Widget _buildWorkDateStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '출근 가능 날짜를 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._workDateOptions.map((date) {
          final isSelected = _selectedWorkDate == date;
          return _buildCheckboxItem(
            label: date,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                _selectedWorkDate = isSelected ? "" : date;
              });
            },
          );
        }),
      ],
    );
  }

  // 스텝 3: 급여 선택
  Widget _buildWorkPayStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '급여를 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._workPayOptions.map((pay) {
          final isSelected = _selectedWorkPay == pay;
          return _buildCheckboxItem(
            label: pay,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                _selectedWorkPay = isSelected ? "" : pay;
              });
            },
          );
        }),
      ],
    );
  }

  // ✅ 팝업 모드에서 필요한 정보만 입력했는지 체크
  bool get _hasPopupRequiredData {
    if (widget.popupType == 3) {
      // 팝업3: 필수 정보 누락 - work_type만 필요
      return _selectedWorkTypes.isNotEmpty;
    }
    return false;
  }

  // ✅ 팝업 모드에서 완료 버튼 표시 여부
  bool get _shouldShowCompleteButton {
    return widget.popupType == 3 && stepIndex == 0 && _hasPopupRequiredData;
  }

  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        return true; // 미선택 시에도 건너뛰기 가능하도록 변경
      case 1:
        return _selectedWorkPeriod.isNotEmpty;
      case 2:
        return _selectedWorkDate.isNotEmpty;
      case 3:
        return _selectedWorkPay.isNotEmpty;
      default:
        return false;
    }
  }

  // 다음 스텝으로 이동
  void _nextStep() {
    if (!_isNextButtonEnabled) return;

    // ✅ 팝업 모드일 때는 stepIndex를 증가시키지 않음 (완료 버튼 유지)
    if (widget.popupType == 3 && stepIndex == 0 && _hasPopupRequiredData) {
      // 팝업 모드에서 필요한 정보가 입력되었으면 완료 버튼이 표시되므로 여기서는 아무것도 하지 않음
      return;
    }

    // stepIndex 0 (근무형태)에서 미선택 시 건너뛰기 팝업 표시
    if (stepIndex == 0 && _selectedWorkTypes.isEmpty) {
      showMatchingScoreWarningPopup(
        context,
        message: "매칭 점수에 영향을 줄 수 있어요!\n그래도 건너뛸까요?",
        subMessage: "근무형태는 추후 MY 페이지에서 추가할 수 있습니다.",
        onSkip: () {
          // 건너뛰기 시 경험과 성격 입력 페이지로 이동
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => const UserCareerInputKeyWord(),
            ),
          );
        },
        onCancel: () {
          // 취소 시 아무 동작 안함
        },
      );
      return;
    }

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

      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      if (userId != null && userId.isNotEmpty) {
        await prefs.setString('career_input_progress_$userId', 'career_2_2');
      }

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const UserCareerInputJob(),
          ),
        );
      }
    }
  }

  // 생략 가능 여부 확인
  bool get _canSkipCurrentStep {
    return stepIndex == 0 && _selectedWorkTypes.isEmpty;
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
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
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 말풍선 (다음 버튼 위에 표시)
                      if (_canSkipCurrentStep)
                        Positioned(
                          top: -38.h,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8.r),
                                    border: Border.all(color: Colors.black, width: 1),
                                  ),
                                  child: Text(
                                    '생략하기가 가능해요!',
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w600,
                                      fontFamily: 'NotoSansKR',
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                                // 말풍선 꼬리 (삼각형)
                                CustomPaint(
                                  size: Size(12.w, 8.h),
                                  painter: BubbleTailPainter(fillColor: Colors.white, strokeColor: Colors.black),
                                ),
                              ],
                            ),
                          ),
                        ),
                      // 다음 버튼
                      SizedBox(
                        height: 52.h,
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSaving || !_isNextButtonEnabled
                              ? null
                              : (_shouldShowCompleteButton || isLastStep
                                  ? () async {
                                      if (_isSaving) return;
                                      setState(() {
                                        _isSaving = true;
                                      });

                                      await _saveJobData();

                              // 수정 모드이면 profile_user.dart로 이동
                              if (widget.isEditMode) {
                                setState(() {
                                  _isSaving = false;
                                });
                                if (mounted) {
                                  Navigator.pop(context, true);
                                }
                                return;
                              }

                              // ✅ 팝업 모드일 때는 필요한 정보만 입력했으면 데일리 페이지로 돌아감
                              if (widget.popupType == 3 && _hasPopupRequiredData) {
                                setState(() {
                                  _isSaving = false;
                                });
                                if (mounted) {
                                  // 팝업에서 이동한 경우 데일리 페이지로 돌아감
                                  Navigator.of(context).popUntil((route) => route.isFirst || route.settings.name == '/match_card_all_list');
                                }
                                return;
                              }

                              setState(() {
                                _isSaving = false;
                              });

                              if (mounted) {
                                Navigator.of(context).push(_createCardRoute());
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
                    backgroundColor:
                        MaterialStateProperty.resolveWith((states) {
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
                              _shouldShowCompleteButton
                                  ? "완료"
                                  : (isLastStep
                                      ? "저장"
                                      : (_canSkipCurrentStep ? "생략하기" : "다음")),
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'NotoSansKR',
                                color: Colors.white,
                              ),
                            ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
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
                          "근무 조건을 입력해주세요!",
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
              currentStep: 5,
              totalSteps: 8,
            ),
          ),
        ],
      ),
    );
  }

  /// 좌우 슬라이드 애니메이션이 포함된 라우트
  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const UserCareerInputKeyWord(),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        // 왼쪽에서 오른쪽으로 슬라이드
        final offsetAnimation = Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOut,
        ));

        return SlideTransition(
          position: offsetAnimation,
          child: child,
        );
      },
    );
  }
}

// 말풍선 꼬리 그리기 Painter
class BubbleTailPainter extends CustomPainter {
  final Color fillColor;
  final Color strokeColor;

  BubbleTailPainter({required this.fillColor, required this.strokeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width / 2, size.height);
    path.lineTo(size.width, 0);
    path.close();

    // 배경 채우기
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // 외곽선 그리기 (아래쪽 두 변만)
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final strokePath = Path();
    strokePath.moveTo(0, 0);
    strokePath.lineTo(size.width / 2, size.height);
    strokePath.lineTo(size.width, 0);
    canvas.drawPath(strokePath, strokePaint);
  }

  @override
  bool shouldRepaint(BubbleTailPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor || oldDelegate.strokeColor != strokeColor;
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
