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
    _loadCachedData();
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
      debugPrint('🗑️ [수정 모드 진입] 자기소개/추가정보 진행 상태 삭제');
      return;
    }

    await prefs.setString('selfintro_input_progress_$userId', 'selfintro');
    debugPrint('📍 자기소개 페이지 진행 상태 저장: selfintro');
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

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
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
        debugPrint('📥 수정 모드 데이터 로드 완료');

        // 첫 번째 스텝의 포커스 설정
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _focusNode1.requestFocus();
        });
        return;
      } catch (e) {
        debugPrint('⚠️ 수정 모드 데이터 로드 실패: $e');
      }
    }

    // 캐시에서 데이터 복원
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null || userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page3_2';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          _introController1.text = data['selfIntroduction1'] ?? "";
          _introController2.text = data['selfIntroduction2'] ?? "";
          _introController3.text = data['selfIntroduction3'] ?? "";
          stepIndex = data['stepIndex'] ?? 0;
        });
        debugPrint('📥 캐시 복원 완료 (page3_2): $cacheKey');

        // 캐시 복원 후 해당 스텝의 포커스 설정
        WidgetsBinding.instance.addPostFrameCallback((_) {
          switch (stepIndex) {
            case 0:
              _focusNode1.requestFocus();
              break;
            case 1:
              _focusNode2.requestFocus();
              break;
            case 2:
              _focusNode3.requestFocus();
              break;
          }
        });
      } catch (e) {
        debugPrint('⚠️ 캐시 복원 실패: $e');
      }
    }
  }

  /// 캐시에 데이터 저장
  Future<void> _saveCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null || userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page3_2';
    final data = {
      'selfIntroduction1': _introController1.text,
      'selfIntroduction2': _introController2.text,
      'selfIntroduction3': _introController3.text,
      'stepIndex': stepIndex,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (page3_2): $cacheKey');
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

    print("전송할 데이터: $keywordData");

    try {
      final response = await http.post(
        Uri.parse('https://api.itlab.io.kr/user_career_input3/saveKeywordData'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(keywordData),
      );

      debugPrint('📥 자기소개 저장 응답: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        debugPrint("✅ 자기소개 정보 저장 성공");
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );
      } else {
        debugPrint("❌ 저장 실패: ${response.statusCode} - ${response.body}");
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("저장에 실패했습니다: ${response.statusCode}")),
        );
      }
    } catch (e) {
      print("서버 오류 발생: $e");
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
          maxLength: 100,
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
            _saveCachedData();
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
          maxLength: 100,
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
            _saveCachedData();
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
          maxLength: 100,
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
            _saveCachedData();
          },
        ),
      ],
    );
  }

  // 다음 스텝으로 이동
  void _nextStep() {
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
        debugPrint('🗑️ [수정 모드] 자기소개 진행 상태 삭제');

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
            debugPrint('🗑️ 자기소개 진행 상태 삭제');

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

      _saveCachedData();
    } else {
      // 수정 모드이고 첫 번째 스텝이면 profile_user.dart로 이동
      if (widget.isEditMode) {
        if (mounted) {
          Navigator.pop(context, true);
        }
        return;
      }

      await _saveCachedData();
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      if (userId != null && userId.isNotEmpty) {
        await prefs.setString('career_input_progress_$userId', 'career_3');
        debugPrint('📍 진행 상태 되돌림: career_3');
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
                  onPressed: _isSaving
                      ? null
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
                                    debugPrint('🗑️ [수정 모드] 자기소개 진행 상태 삭제');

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
                                        debugPrint('🗑️ 자기소개 진행 상태 삭제');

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
                              : _skipStep)
                          : (hasInput ? _nextStep : _skipStep)),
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
                          isLastStep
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
    final double navHeight = dynamicTopPadding + 40.h;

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
            ),
          ),
        ],
      ),
    );
  }
}
