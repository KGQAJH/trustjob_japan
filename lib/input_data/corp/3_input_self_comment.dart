// corp_career_input2.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '2_select_future_and_mood.dart'; // 이전 페이지
import '4_select_target_info.dart'; // 다음 페이지
import '../user/99_check_point.dart'; // ✅ 매칭 점수 경고 팝업
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class CorpCareerInputData extends StatefulWidget {
  final String corpId;
  final int? initialStep; // 초기 스텝 설정
  final bool isEditMode; // 수정 모드 여부
  final Map<String, dynamic>? existingData; // 기존 데이터

  const CorpCareerInputData({
    Key? key,
    required this.corpId,
    this.initialStep,
    this.isEditMode = false,
    this.existingData,
  }) : super(key: key);

  @override
  CorpCareerInputDataState createState() => CorpCareerInputDataState();
}

class CorpCareerInputDataState extends State<CorpCareerInputData> {
  // 스텝 관리
  int stepIndex = 0; // 0: 회사에 대해 한마디!, 1: 우리 회사만의 장점!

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

  // 첫 번째 텍스트필드 용
  final TextEditingController _firstTextController = TextEditingController();
  final FocusNode _firstFocusNode = FocusNode();

  // 두 번째 텍스트필드 용
  final TextEditingController _secondTextController = TextEditingController();
  final FocusNode _secondFocusNode = FocusNode();

  String get corpIntroduce => _firstTextController.text;
  String get corpDifferent => _secondTextController.text;

  // 서버 URL (백엔드 엔드포인트)
  final String serverUrl = "${AppConfig.apiBaseUrl}/corp_career_input2";

  bool _isSaving = false; // 현재 저장 중인지 여부

  // 중복 저장 방지를 위한 원본 데이터 저장
  String _originalCorpIntroduce = "";
  String _originalCorpDifferent = "";

  // 데이터 변경 여부 확인
  bool get _hasDataChanged {
    if (_firstTextController.text.trim() != _originalCorpIntroduce) return true;
    if (_secondTextController.text.trim() != _originalCorpDifferent) return true;
    return false;
  }

  // ✅ 현재 스텝에서 생략 가능 여부 (입력이 없을 때)
  bool get _canSkipCurrentStep {
    switch (stepIndex) {
      case 0:
        return _firstTextController.text.trim().isEmpty;
      case 1:
        return _secondTextController.text.trim().isEmpty;
      default:
        return false;
    }
  }

  // ✅ 현재 스텝에 입력이 있는지 확인
  bool get _hasInputInCurrentStep {
    switch (stepIndex) {
      case 0:
        return _firstTextController.text.trim().isNotEmpty;
      case 1:
        return _secondTextController.text.trim().isNotEmpty;
      default:
        return false;
    }
  }

  // ✅ 생략하기 팝업 표시
  void _showSkipPopup() {
    String subMessage;
    switch (stepIndex) {
      case 0:
        subMessage = "회사에 대해 한마디 정보는 추후 MY 페이지에 추가할 수 있습니다";
        break;
      case 1:
        subMessage = "우리 회사만의 장점 정보는 추후 MY 페이지에 추가할 수 있습니다";
        break;
      default:
        subMessage = "해당 정보는 추후 MY 페이지에 추가할 수 있습니다";
    }

    showMatchingScoreWarningPopup(
      context,
      message: "매칭 점수에 영향을 줄 수 있어요!\n그래도 건너뛸까요?",
      subMessage: subMessage,
      onSkip: () {
        _executeSkip();
      },
    );
  }

  // ✅ 생략 실행
  void _executeSkip() {
    final isLastStep = stepIndex == 1;

    if (isLastStep) {
      // 마지막 스텝이면 다음 페이지로 이동
      _goToNextPage();
    } else {
      // 다음 스텝으로 이동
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

  // ✅ 다음 페이지로 이동
  Future<void> _goToNextPage() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
    });

    try {
      String corpIntroduce = _firstTextController.text.trim();
      String corpDifferent = _secondTextController.text.trim();

      // 데이터가 있으면 저장
      if (corpIntroduce.isNotEmpty || corpDifferent.isNotEmpty) {
        try {
          await _saveCorpIntroToDatabase(corpIntroduce, corpDifferent);
        } catch (saveError) {
          // 저장 실패해도 계속 진행
        }
      }
    } catch (e) {
      // 에러 처리
    }

    setState(() {
      _isSaving = false;
    });

    if (widget.isEditMode) {
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } else {
      final prefs = await SharedPreferences.getInstance();
      final corpId = prefs.getString('corpId');
      if (corpId != null && corpId.isNotEmpty) {
        await prefs.setString('corp_career_input_progress_$corpId', 'corp_3');
      }

      if (mounted) {
        Navigator.of(context).push(
          _createCardRoute(
            const CorpCareerInputTarget(),
          ),
        );
      }
    }
  }

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;

  void setData(Map<String, dynamic> data) {
    setState(() {
      _firstTextController.text = data['corp_introduce'] ?? '';
      _secondTextController.text = data['corp_different'] ?? '';
    });
  }

  // 수정 모드에서 기존 데이터 로드
  void _loadExistingData() {
    if (widget.isEditMode && widget.existingData != null) {
      setState(() {
        _firstTextController.text = widget.existingData!['corp_introduce'] ?? '';
        _secondTextController.text = widget.existingData!['corp_different'] ?? '';
      });
    }
  }

  @override
  void initState() {
    super.initState();
    // 초기 스텝 설정
    if (widget.initialStep != null) {
      stepIndex = widget.initialStep!;
    }
    
    _verticalScrollController.addListener(_handleScrollChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
    
    // 수정 모드면 기존 데이터 로드, 아니면 DB에서 복원
    if (widget.isEditMode) {
      _loadExistingData();
    } else {
      _loadDataFromDB(); // ✅ DB에서 데이터 복원
    }

    // ✅ 텍스트 변경 시 상태 업데이트
    _firstTextController.addListener(() => setState(() {}));
    _secondTextController.addListener(() => setState(() {}));
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
  }
  
  @override
  void dispose() {
    _firstTextController.dispose();
    _secondTextController.dispose();
    _firstFocusNode.dispose();
    _secondFocusNode.dispose();
    _verticalScrollController.removeListener(_handleScrollChange);
    _verticalScrollController.dispose();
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


  /// DB에서 데이터 복원
  Future<void> _loadDataFromDB() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null || corpId.isEmpty) return;

    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/corp-data/all?corpId=$corpId'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['ok'] == true && json['data'] != null) {
          final data = json['data'];
          if (mounted) {
            setState(() {
              _firstTextController.text = data['corp_introduce'] ?? "";
              _secondTextController.text = data['corp_different'] ?? "";

              // 원본 데이터 저장 (중복 저장 방지용)
              _originalCorpIntroduce = _firstTextController.text.trim();
              _originalCorpDifferent = _secondTextController.text.trim();
            });
          }
        }
      }
    } catch (e) {
      // DB 데이터 로드 실패 처리
    }
  }

  /// 각 단계에서 현재 데이터를 DB에 부분 저장
  Future<void> _saveCurrentStepData() async {
    // 데이터가 변경되지 않았으면 저장 스킵
    if (!_hasDataChanged) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null || corpId.isEmpty) {
      return;
    }

    try {
      final Map<String, dynamic> payload = {'corpId': corpId};

      // corp_introduce (회사에 대해 한마디)
      final corpIntroduce = _firstTextController.text.trim();
      if (corpIntroduce.isNotEmpty) {
        payload['corp_introduce'] = corpIntroduce;
      }

      // corp_different (우리 회사만의 장점)
      final corpDifferent = _secondTextController.text.trim();
      if (corpDifferent.isNotEmpty) {
        payload['corp_different'] = corpDifferent;
      }

      if (payload.length > 1) {
        final res = await http.post(
          Uri.parse('${AppConfig.apiBaseUrl}/corp_career_input2/saveCorpIntro'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        );
      }

      // 저장 성공 후 원본 데이터 업데이트
      _originalCorpIntroduce = _firstTextController.text.trim();
      _originalCorpDifferent = _secondTextController.text.trim();
    } catch (e) {
      // 단계별 저장 오류 처리
    }
  }

  // 사용자 ID 가져오기
  Future<String?> _getcorpId() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("로그인 상태를 확인해주세요.")),
      );
    }
    return corpId;
  }

  // 회사 소개 데이터를 저장하는 메서드
  Future<void> _saveCorpIntroToDatabase(
      String corpIntroduce, String corpDifferent) async {
    // 데이터가 변경되지 않았으면 저장 스킵
    if (!_hasDataChanged) {
      return;
    }

    try {
      final corpId = await _getcorpId();
      if (corpId == null) {
        return;
      }

      final requestData = {
        "corpId": corpId,
        "corp_introduce": corpIntroduce,
        "corp_different": corpDifferent,
      };

      final url = Uri.parse("$serverUrl/saveCorpIntro");

      final response = await http
          .post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestData),
      )
          .timeout(const Duration(seconds: 15), onTimeout: () {
        throw TimeoutException("서버 응답이 없습니다.");
      });

      if (response.statusCode == 200) {
        // 저장 성공 후 원본 데이터 업데이트
        _originalCorpIntroduce = corpIntroduce;
        _originalCorpDifferent = corpDifferent;
      } else {
        throw Exception("회사 소개 데이터 저장 실패");
      }
    } on TimeoutException catch (e) {
      throw e;
    } catch (e) {
      throw e;
    }
  }

  // Combined 페이지에서 호출할 public 메서드
  Future<void> saveIntroData() async {
    setState(() {
      _isSaving = true;
    });
    try {
      String corpIntroduce = _firstTextController.text.trim();
      String corpDifferent = _secondTextController.text.trim();

      if (corpIntroduce.isEmpty || corpDifferent.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("모든 필드를 입력해주세요.")),
        );
        return;
      }

      await _saveCorpIntroToDatabase(corpIntroduce, corpDifferent);
    } catch (e) {
      throw e;
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  Widget _buildBottomButton() {
    final isLastStep = stepIndex == 1;
    final showSkipBubble = _canSkipCurrentStep;
    final buttonText = _canSkipCurrentStep ? "생략하기" : (isLastStep ? "저장" : "다음");

    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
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
                  onPressed: _isSaving
                      ? null
                      : () async {
                          if (stepIndex > 0) {
                            // 이전 스텝으로 이동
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
                            // 첫 번째 스텝이면 이전 페이지로 이동
                            if (widget.isEditMode) {
                              // 수정 모드면 프로필로 이동
                              if (mounted) {
                                Navigator.of(context).pop(true);
                              }
                            } else {
                              // ✅ 진행 상태를 이전 페이지로 되돌리기
                              final prefs = await SharedPreferences.getInstance();
                              final corpId = prefs.getString('corpId');
                              if (corpId != null && corpId.isNotEmpty) {
                                await prefs.setString(
                                    'corp_career_input_progress_$corpId', 'corp_2');
                              }

                              if (mounted) {
                                // ✅ 이전 페이지로 이동 (최종 스텝으로)
                                Navigator.of(context).pushReplacement(
                                  _createCardRoute(
                                    CorpCareerInputKeyWordIntro(initialStep: 1),
                                  ),
                                );
                              }
                            }
                          }
                        },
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
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // ✅ 말풍선 (생략하기 상태일 때만 표시)
                  if (showSkipBubble)
                    Positioned(
                      top: -38.h,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 6.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8.r),
                                border: Border.all(
                                  color: Colors.black,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                "생략하기가 가능해요!",
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w500,
                                  fontFamily: 'NotoSansKR',
                                  color: Colors.black,
                                ),
                              ),
                            ),
                            CustomPaint(
                              size: Size(12.w, 6.h),
                              painter: BubbleTailPainter(
                                fillColor: Colors.white,
                                strokeColor: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  SizedBox(
                    height: 52.h,
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving
                          ? null
                          : (_canSkipCurrentStep
                              ? _showSkipPopup
                              : () async {
                                  if (_isSaving) return;

                                  if (stepIndex == 0) {
                                    // ✅ 단계별 저장
                                    await _saveCurrentStepData();

                                    // 다음 스텝으로 이동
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
                                  } else if (stepIndex == 1) {
                                    // 마지막 스텝 - 다음 페이지로 이동
                                    await _goToNextPage();
                                  }
                                }),
                      style: ButtonStyle(
                        elevation: WidgetStateProperty.all(0),
                        shape: WidgetStateProperty.all(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        backgroundColor: WidgetStateProperty.resolveWith((states) {
                          if (states.contains(WidgetState.disabled)) {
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
                              buttonText,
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
                          // 스텝 인디케이터
                          _buildStepIndicator(),
                          SizedBox(height: 20.h),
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
              title: '업체 기본 정보',
              isScrolled: false, // 내부 그라데이션 비활성화 (별도 그라데이션 오버레이 사용)
              currentStep: 4,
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

  // 스텝 인디케이터
  Widget _buildStepIndicator() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 20.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 스텝 1
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 24.w,
                  height: 24.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: stepIndex >= 0 ? const Color(0xFFEAB349) : Colors.grey.shade300,
                  ),
                  child: Center(
                    child: Text(
                      '1',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                        color: stepIndex >= 0 ? Colors.white : Colors.grey.shade600,
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    '회사에 대해 한마디!',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: stepIndex == 0 ? FontWeight.bold : FontWeight.normal,
                      color: stepIndex == 0 ? const Color(0xFFEAB349) : Colors.grey.shade600,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                ),
              ],
            ),
          ),
          // 연결선
          Container(
            width: 20.w,
            height: 2.h,
            color: stepIndex >= 1 ? const Color(0xFFEAB349) : Colors.grey.shade300,
          ),
          // 스텝 2
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 24.w,
                  height: 24.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: stepIndex >= 1 ? const Color(0xFFEAB349) : Colors.grey.shade300,
                  ),
                  child: Center(
                    child: Text(
                      '2',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                        color: stepIndex >= 1 ? Colors.white : Colors.grey.shade600,
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    '우리 회사만의 장점',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: stepIndex == 1 ? FontWeight.bold : FontWeight.normal,
                      color: stepIndex == 1 ? const Color(0xFFEAB349) : Colors.grey.shade600,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildFirstStep();
      case 1:
        return _buildSecondStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // 스텝 0: 회사에 대해 한마디!
  Widget _buildFirstStep() {
    // 스텝이 변경될 때 포커스 설정
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (stepIndex == 0 && mounted) {
        _firstFocusNode.requestFocus();
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '회사에 대해 한마디!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 100.h),
        TextField(
          controller: _firstTextController,
          focusNode: _firstFocusNode,
          autofocus: true,
          minLines: 1,
          maxLines: 5,
          maxLength: 500,
          style: TextStyle(
            fontSize: 15.sp,
            color: Colors.black,
            fontFamily: 'NotoSansKR',
          ),
          decoration: InputDecoration(
            labelText: '회사에 대해 한마디!',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            labelStyle: TextStyle(
              fontSize: 16.sp,
              color: Colors.black,
              fontFamily: 'NotoSansKR',
            ),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black, width: 1.0),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black, width: 1.0),
            ),
            counterStyle: TextStyle(
              fontSize: 12.sp,
              color: Colors.grey,
              fontFamily: 'NotoSansKR',
            ),
          ),
          textInputAction: TextInputAction.done,
          onChanged: (_) {
            setState(() {});
          },
          onSubmitted: (_) {
            if (_firstTextController.text.trim().isNotEmpty) {
              setState(() {
                stepIndex++;
              });
              _firstFocusNode.unfocus();
              if (_verticalScrollController.hasClients) {
                _verticalScrollController.animateTo(
                  0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                );
              }
            }
          },
        ),
      ],
    );
  }

  // 스텝 1: 우리 회사만의 장점!
  Widget _buildSecondStep() {
    // 스텝이 변경될 때 포커스 설정
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (stepIndex == 1 && mounted) {
        _secondFocusNode.requestFocus();
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '우리 회사만의 장점!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 100.h),
        TextField(
          controller: _secondTextController,
          focusNode: _secondFocusNode,
          autofocus: true,
          minLines: 1,
          maxLines: 5,
          maxLength: 500,
          style: TextStyle(
            fontSize: 15.sp,
            color: Colors.black,
            fontFamily: 'NotoSansKR',
          ),
          decoration: InputDecoration(
            labelText: '우리 회사만의 장점!',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            labelStyle: TextStyle(
              fontSize: 16.sp,
              color: Colors.black,
              fontFamily: 'NotoSansKR',
            ),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black, width: 1.0),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black, width: 1.0),
            ),
            counterStyle: TextStyle(
              fontSize: 12.sp,
              color: Colors.grey,
              fontFamily: 'NotoSansKR',
            ),
          ),
          textInputAction: TextInputAction.done,
          onChanged: (_) {
            setState(() {});
          },
        ),
      ],
    );
  }

  /// 좌우 슬라이드 애니메이션이 포함된 라우트
  Route _createCardRoute(Widget page) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        // 하단 버튼은 고정, 상위 부분만 슬라이드
        return Stack(
          children: [
            // 하단 버튼 영역 (고정)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: 100.h,
                color: Colors.white,
              ),
            ),
            // 상위 콘텐츠 영역 (슬라이드)
            SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1.0, 0.0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              )),
              child: child,
            ),
          ],
        );
      },
    );
  }
}

// ✅ 말풍선 꼬리 그리기 Painter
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

    // 채우기
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // 테두리 (좌측, 우측만)
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final strokePath = Path();
    strokePath.moveTo(0, 0);
    strokePath.lineTo(size.width / 2, size.height);
    strokePath.lineTo(size.width, 0);
    canvas.drawPath(strokePath, strokePaint);
  }

  @override
  bool shouldRepaint(BubbleTailPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.strokeColor != strokeColor;
  }
}

