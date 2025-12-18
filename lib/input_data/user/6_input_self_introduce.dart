import 'package:flutter/material.dart';
import '5_select_personality.dart';
import '99_check_point.dart';
import '7_select_additional_data_etc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../maching_card/user/match_card_all_list.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class UserCareerInputSelfIntro extends StatefulWidget {
  final bool isEditMode;
  final Map<String, dynamic>? existingData;

  const UserCareerInputSelfIntro({
    Key? key,
    this.isEditMode = false,
    this.existingData,
  }) : super(key: key);

  @override
  UserCareerInputSelfIntroState createState() =>
      UserCareerInputSelfIntroState();
}

class UserCareerInputSelfIntroState extends State<UserCareerInputSelfIntro> {
  // 스텝 관리
  int stepIndex = 0; // 0: 자기소개1, 1: 자기소개2, 2: 자기소개3

  bool _isSaving = false;

  late FocusNode _focusNode1;
  late FocusNode _focusNode2;
  late FocusNode _focusNode3;

  final TextEditingController _introController1 = TextEditingController();
  final TextEditingController _introController2 = TextEditingController();
  final TextEditingController _introController3 = TextEditingController();

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      _introController1.text = keywordData['self_intro'] ?? "";
      _introController2.text = keywordData['self_intro2'] ?? "";
      _introController3.text = keywordData['self_intro3'] ?? "";
    });
  }

  @override
  void initState() {
    _focusNode1 = FocusNode();
    _focusNode2 = FocusNode();
    _focusNode3 = FocusNode();
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    _loadDataFromDB();
    _saveProgressState(); // 진행 상태 저장
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleScrollChange();
      // 첫 스텝 진입 시 자동 포커스
      if (stepIndex == 0) {
        _focusNode1.requestFocus();
      }
    });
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
      return;
    }

    await prefs.setString('selfintro_input_progress_$userId', 'selfintro');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
  }

  @override
  void dispose() {
    _focusNode1.dispose();
    _focusNode2.dispose();
    _focusNode3.dispose();
    _introController1.dispose();
    _introController2.dispose();
    _introController3.dispose();
    _verticalScrollController.removeListener(_handleScrollChange);
    _verticalScrollController.dispose();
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

  /// DB에서 데이터 로드
  Future<void> _loadDataFromDB() async {
    // 수정 모드이고 existingData가 있으면 우선 사용
    if (widget.isEditMode && widget.existingData != null) {
      try {
        final data = widget.existingData!;
        setState(() {
          _introController1.text = data['self_intro']?.toString() ?? "";
          _introController2.text = data['self_intro2']?.toString() ?? "";
          _introController3.text = data['self_intro3']?.toString() ?? "";
          stepIndex = 0; // 첫 번째 스텝으로
        });

        // 첫 번째 스텝의 포커스 설정
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _focusNode1.requestFocus();
        });
        return;
      } catch (e) {
        // 수정 모드 데이터 로드 실패 처리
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
              _introController1.text = data['self_intro']?.toString() ?? "";
              _introController2.text = data['self_intro2']?.toString() ?? "";
              _introController3.text = data['self_intro3']?.toString() ?? "";
              stepIndex = 0;
            });

            // 첫 번째 스텝의 포커스 설정
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _focusNode1.requestFocus();
            });
          }
        }
      }
    } catch (e) {
      // DB 데이터 로드 실패 처리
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

    final keywordData = {
      'userId': userId,
      'self_intro': _introController1.text,
      'self_intro2': _introController2.text,
      'self_intro3': _introController3.text,
    };

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/user_career_input3/saveKeywordData'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(keywordData),
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("저장에 실패했습니다: ${response.statusCode}")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  Map<String, dynamic> getKeywordData() {
    return {
      'self_intro': _introController1.text,
      'self_intro2': _introController2.text,
      'self_intro3': _introController3.text,
    };
  }

  Future<void> saveKeywordData() async {
    await _saveKeywordData();
  }

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildIntroStep1();
      case 1:
        return _buildIntroStep2();
      case 2:
        return _buildIntroStep3();
      default:
        return const SizedBox.shrink();
    }
  }

  // 스텝 0: 자기소개 1
  Widget _buildIntroStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '나를 한줄로 표현해 주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        TextField(
          controller: _introController1,
          focusNode: _focusNode1,
          minLines: 1,
          maxLines: 5,
          maxLength: 500,
          style: TextStyle(
            fontSize: 15.sp,
            color: Colors.black,
            fontFamily: 'NotoSansKR',
          ),
          decoration: InputDecoration(
            labelText: '나를 표현해 주세요.',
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
          onChanged: (value) {
            setState(() {}); // 버튼 상태 업데이트를 위해 setState 호출
          },
        ),
      ],
    );
  }

  // 스텝 1: 자기소개 2
  Widget _buildIntroStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '나의 경험·경력을 이야기해 주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        TextField(
          controller: _introController2,
          focusNode: _focusNode2,
          minLines: 1,
          maxLines: 5,
          maxLength: 500,
          style: TextStyle(
            fontSize: 15.sp,
            color: Colors.black,
            fontFamily: 'NotoSansKR',
          ),
          decoration: InputDecoration(
            labelText: '경험과 경력을 알려주세요.',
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
          onChanged: (value) {
            setState(() {}); // 버튼 상태 업데이트를 위해 setState 호출
          },
        ),
      ],
    );
  }

  // 스텝 2: 자기소개 3
  Widget _buildIntroStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '가치관·성격·일하는 방식을 이야기해 주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        TextField(
          controller: _introController3,
          focusNode: _focusNode3,
          minLines: 1,
          maxLines: 5,
          maxLength: 500,
          style: TextStyle(
            fontSize: 15.sp,
            color: Colors.black,
            fontFamily: 'NotoSansKR',
          ),
          decoration: InputDecoration(
            labelText: '가치관이나 성격, 일하는 방식을 알려주세요.',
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
          onChanged: (value) {
            setState(() {}); // 버튼 상태 업데이트를 위해 setState 호출
          },
        ),
      ],
    );
  }

  // 다음 스텝으로 이동
  void _nextStep() {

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

      // 스텝 변경 후 포커스 설정
      WidgetsBinding.instance.addPostFrameCallback((_) {
        switch (stepIndex) {
          case 1:
            _focusNode2.requestFocus();
            break;
          case 2:
            _focusNode3.requestFocus();
            break;
        }
      });
    }
  }

  // 생략하기 (빈 값으로 다음 스텝으로 이동 또는 저장)
  Future<void> _skipStep() async {
    // 각 스텝별 경고 팝업 메시지
    String warningMessage = "";
    String subMessage = "";

    switch (stepIndex) {
      case 0:
        warningMessage = "매칭 점수에 영향을 줄 수 있어요!\n그래도 건너뛸까요?";
        subMessage = "한줄 표현은 추후 MY 페이지에서 추가할 수 있습니다.";
        break;
      case 1:
        warningMessage = "매칭 점수에 영향을 줄 수 있어요!\n그래도 건너뛸까요?";
        subMessage = "나의 경험·경력 표현은 추후 MY 페이지에서 추가할 수 있습니다.";
        break;
      case 2:
        warningMessage = "매칭 점수에 영향을 줄 수 있어요!\n그래도 건너뛸까요?";
        subMessage = "나의 가치관·성격·일하는 방식 표현은 추후 MY 페이지에서 추가할 수 있습니다.";
        break;
    }

    // 경고 팝업 표시
    showMatchingScoreWarningPopup(
      context,
      message: warningMessage,
      subMessage: subMessage,
      onSkip: () async {
        await _executeSkipStep();
      },
      onCancel: () {
        // 취소 시 아무 동작 안함
      },
    );
  }

  // 실제 건너뛰기 실행
  Future<void> _executeSkipStep() async {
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

      // 스텝 변경 후 포커스 설정
      WidgetsBinding.instance.addPostFrameCallback((_) {
        switch (stepIndex) {
          case 1:
            _focusNode2.requestFocus();
            break;
          case 2:
            _focusNode3.requestFocus();
            break;
        }
      });
    } else {
      // 마지막 스텝에서 생략하기를 누르면 저장 로직 실행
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

      // 체크포인트 팝업 표시
      if (mounted) {
        final prefs = await SharedPreferences.getInstance();
        final userId = prefs.getString('userId') ?? '';

        showCheckPointPopupWithButtons(
          context,
          userId: userId,
          onNoTap: () async {
            // "아니오" 클릭 시 진행 상태 삭제 후 홈으로 이동
            final prefs = await SharedPreferences.getInstance();
            await prefs.remove('selfintro_input_progress_$userId');
            await prefs.remove('career_input_progress_$userId'); // ✅ 경력 입력 진행 상태도 삭제

            if (mounted) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (_) => MatchCardAllList(
                    title: "데일리",
                    userId: userId,
                    currentUserType: 'user',
                  ),
                ),
                (route) => false,
              );
            }
          },
          onYesTap: () {
            // "네!" 클릭 시 추가 정보 입력 페이지로 이동
            if (mounted) {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => const UserCareerbasicState(),
                ),
              );
            }
          },
          yesButtonText: "네!",
          title: "매칭에 큰! 도움이 되는 추가 정보를 기입하시겠어요?",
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

      // 이전 스텝으로 이동 후 포커스 설정
      WidgetsBinding.instance.addPostFrameCallback((_) {
        switch (stepIndex) {
          case 0:
            _focusNode1.requestFocus();
            break;
          case 1:
            _focusNode2.requestFocus();
            break;
        }
      });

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
        await prefs.setString('career_input_progress_$userId', 'career_3');
      }

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const UserCareerInputKeyWord(),
          ),
        );
      }
    }
  }

  // 생략 가능 여부 확인 (각 스텝에서 입력값이 비어있을 때)
  bool get _canSkipCurrentStep {
    switch (stepIndex) {
      case 0:
        return _introController1.text.trim().isEmpty;
      case 1:
        return _introController2.text.trim().isEmpty;
      case 2:
        return _introController3.text.trim().isEmpty;
      default:
        return false;
    }
  }

  // 하단 버튼
  Widget _buildBottomButton() {
    final isLastStep = stepIndex == 2;
    final bool hasInput;
    switch (stepIndex) {
      case 0:
        hasInput = _introController1.text.trim().isNotEmpty;
        break;
      case 1:
        hasInput = _introController2.text.trim().isNotEmpty;
        break;
      case 2:
        hasInput = _introController3.text.trim().isNotEmpty;
        break;
      default:
        hasInput = false;
    }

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
                      // 말풍선 (생략 가능할 때만 표시 - 마지막 스텝 포함)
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
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12.w,
                                    vertical: 6.h,
                                  ),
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
                        width: double.infinity,
                        height: 52.h,
                        child: ElevatedButton(
                          onPressed: _isSaving
                              ? null
                              // ✅ 마지막 스텝에서도 생략 가능 (현재 스텝 입력 없으면 _skipStep)
                              : (isLastStep
                                  ? (hasInput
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

                                          // 체크포인트 팝업 표시
                                          if (mounted) {
                                            final prefs =
                                                await SharedPreferences.getInstance();
                                            final userId =
                                                prefs.getString('userId') ?? '';

                                            showCheckPointPopupWithButtons(
                                              context,
                                              userId: userId,
                                              onNoTap: () async {
                                                // "아니오" 클릭 시 진행 상태 삭제 후 홈으로 이동
                                                final prefs = await SharedPreferences.getInstance();
                                                await prefs.remove('selfintro_input_progress_$userId');
                                                await prefs.remove('career_input_progress_$userId'); // ✅ 경력 입력 진행 상태도 삭제

                                                if (mounted) {
                                                  Navigator.of(context)
                                                      .pushAndRemoveUntil(
                                                    MaterialPageRoute(
                                                      builder: (_) => MatchCardAllList(
                                                        title: "데일리",
                                                        userId: userId,
                                                        currentUserType: 'user',
                                                      ),
                                                    ),
                                                    (route) => false,
                                                  );
                                                }
                                              },
                                              onYesTap: () {
                                                // "네!" 클릭 시 추가 정보 입력 페이지로 이동
                                                if (mounted) {
                                                  Navigator.of(context).pushReplacement(
                                                    MaterialPageRoute(
                                                      builder: (_) =>
                                                          const UserCareerbasicState(),
                                                    ),
                                                  );
                                                }
                                              },
                                              yesButtonText: "네!",
                                              title: "매칭에 큰! 도움이 되는 추가 정보를 기입하시겠어요?",
                                            );
                                          }
                                        }
                                      // ✅ 마지막 스텝에서도 입력 없으면 생략하기
                                      : _skipStep)
                                  : (hasInput ? _nextStep : _skipStep)),
                          style: ButtonStyle(
                            elevation: WidgetStateProperty.all(0),
                            shape: WidgetStateProperty.all(
                              RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            backgroundColor:
                                WidgetStateProperty.resolveWith((states) {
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
                                  isLastStep
                                      // ✅ 마지막 스텝: 입력 있으면 저장, 없으면 생략하기
                                      ? (hasInput ? "저장" : "생략하기")
                                      : (hasInput ? "다음" : "생략하기"),
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'NotoSansKR',
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ], // Stack children 닫기
                  ), // Stack 닫기
                ), // Expanded 닫기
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
                          "자기소개를 작성해주세요!",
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
              currentStep: 7,
              totalSteps: 8,
            ),
          ),
        ],
      ),
    );
  }
}

// 말풍선 꼬리를 그리는 CustomPainter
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
