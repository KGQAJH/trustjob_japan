import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '1_select_info.dart'; // 이전 페이지
import '3_input_self_comment.dart'; // 추가 정보 입력 페이지
import '../user/99_check_point.dart'; // ✅ 매칭 점수 경고 팝업
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:flutter/services.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class CorpCareerInputKeyWordIntro extends StatefulWidget {
  final int? initialStep; // 초기 스텝 설정
  final bool isEditMode; // 수정 모드 여부
  final Map<String, dynamic>? existingData; // 기존 데이터

  const CorpCareerInputKeyWordIntro({
    Key? key,
    this.initialStep,
    this.isEditMode = false,
    this.existingData,
  }) : super(key: key);

  @override
  CorpCareerInputKeyWordIntroState createState() =>
      CorpCareerInputKeyWordIntroState();
}

class CorpCareerInputKeyWordIntroState
    extends State<CorpCareerInputKeyWordIntro> with TickerProviderStateMixin {
  // 스텝 관리 (0-1, 총 2개 스텝)
  int stepIndex = 0;
  
  // 각 스텝별 선택 상태
  List<String> _selectedGrowth = []; // 우리 회사의 성장 방향 (최대 3개)
  List<String> _selectedAtmosphere = []; // 근무하는 분위기 (최대 3개)
  
  // 직접 입력 상태
  bool _showCustomInput0 = false; // 스텝 0 직접 입력 표시 여부
  bool _showCustomInput1 = false; // 스텝 1 직접 입력 표시 여부
  
  // 직접 입력 컨트롤러
  final TextEditingController _customInputController0 = TextEditingController();
  final TextEditingController _customInputController1 = TextEditingController();
  
  // 직접 입력 포커스 노드
  final FocusNode _customInputFocusNode0 = FocusNode();
  final FocusNode _customInputFocusNode1 = FocusNode();

  bool _isSaving = false;

  // 중복 저장 방지를 위한 원본 데이터 저장
  List<String> _originalGrowth = [];
  List<String> _originalAtmosphere = [];

  // 데이터 변경 여부 확인
  bool get _hasDataChanged {
    if (!_listEquals(_selectedGrowth, _originalGrowth)) return true;
    if (!_listEquals(_selectedAtmosphere, _originalAtmosphere)) return true;
    return false;
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    final sortedA = List<String>.from(a)..sort();
    final sortedB = List<String>.from(b)..sort();
    for (int i = 0; i < sortedA.length; i++) {
      if (sortedA[i] != sortedB[i]) return false;
    }
    return true;
  }

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;
  
  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};
  
  // 스텝 0: 우리 회사의 성장 방향 옵션
  final List<String> _growthOptions = [
    '빠른 규모 확장(스케일업)',
    '안정적인 성장을 추구',
    '신기술·신사업 적극 도입',
    '글로벌 시장 진출 중',
    '지역 기반 확장 중',
    '고객 경험 중심 성장',
    '내부 프로세스 고도화',
    '브랜드 가치 강화 중',
    '장기적·지속 가능한 성장 목표',
    '조직 문화 개선 및 인재 확보 중심',
  ];
  
  // 스텝 1: 근무하는 분위기 옵션
  final List<String> _atmosphereOptions = [
    '서로 존중하며 수평적인 분위기',
    '목표 중심의 집중 근무 문화',
    '자유롭고 활발한 커뮤니케이션',
    '꼼꼼하고 체계적인 방식 선호',
    '빠르게 실행하고 개선하는 스타일',
    '도전과 변화를 즐기는 분위기',
    '편안하고 따뜻한 가족 같은 분위기',
    '책임감 강하고 자율적인 문화',
    '데이터 기반 의사결정',
    '회의보다 실제 일 중심의 실용 문화',
  ];
  
  // 스텝별 제목
  final List<String> _stepTitles = [
    '우리 회사의 성장 방향은? (최대 3개)',
    '근무하는 분위기는 어떤 편인가요? (최대 3개)',
  ];

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      // 기존 텍스트 필드 데이터를 리스트로 변환
      if (keywordData['self_intro'] != null && keywordData['self_intro'].toString().isNotEmpty) {
        _selectedGrowth = parseList(keywordData['self_intro']);
      }
      if (keywordData['self_intro2'] != null && keywordData['self_intro2'].toString().isNotEmpty) {
        _selectedAtmosphere = parseList(keywordData['self_intro2']);
      }
      // 수정 모드에서 직접 입력 값도 복원
      if (keywordData['customInput0'] != null) {
        _customInputController0.text = keywordData['customInput0'].toString();
        if (_customInputController0.text.trim().isNotEmpty) {
          _showCustomInput0 = true;
        }
      }
      if (keywordData['customInput1'] != null) {
        _customInputController1.text = keywordData['customInput1'].toString();
        if (_customInputController1.text.trim().isNotEmpty) {
          _showCustomInput1 = true;
        }
      }
    });
  }

  List<String> parseList(dynamic raw) {
    try {
      if (raw is String) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
          }
        } catch (_) {
          return raw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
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
            .where((e) => e.isNotEmpty)
            .toList();
      }
    } catch (e) {
      // parseList 오류 처리
    }

    return [];
  }

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    
    // initialStep이 있으면 해당 스텝으로 설정
    if (widget.initialStep != null) {
      stepIndex = widget.initialStep!;
    }
    
    // 수정 모드면 기존 데이터 로드, 아니면 DB에서 복원
    if (widget.isEditMode && widget.existingData != null) {
      setData(widget.existingData!);
    } else {
      _loadDataFromDB();
    }
    
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
    
    // 직접 입력 컨트롤러 리스너 - 상태만 업데이트
    _customInputController0.addListener(() {
      setState(() {});
    });
    _customInputController1.addListener(() {
      setState(() {});
    });
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
  }
  
  @override
  void dispose() {
    _customInputController0.dispose();
    _customInputController1.dispose();
    _customInputFocusNode0.dispose();
    _customInputFocusNode1.dispose();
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
              // self_intro -> 성장 방향
              if (data['self_intro'] != null && data['self_intro'].toString().isNotEmpty) {
                _selectedGrowth = parseList(data['self_intro']);
              }
              // self_intro2 -> 근무 분위기
              _selectedAtmosphere = List<String>.from(data['self_intro2'] ?? []);

              // 원본 데이터 저장 (중복 저장 방지용)
              _originalGrowth = List<String>.from(_selectedGrowth);
              _originalAtmosphere = List<String>.from(_selectedAtmosphere);
            });
          }
        }
      }
    } catch (e) {
      // DB 데이터 로드 실패 처리
    }
  }

  /// 서버로 데이터 전송
  Future<void> saveCorpKeywordData() async {
    // 데이터가 변경되지 않았으면 저장 스킵
    if (!_hasDataChanged) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    // 선택된 항목들을 쉼표로 구분된 문자열로 변환
    final keywordData = {
      'corpId': corpId,
      'self_intro': _selectedGrowth.join(','),
      'self_intro2': _selectedAtmosphere.join(','),
    };

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/corp_career_input4/saveCorpKeywordData'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(keywordData),
      );

      if (response.statusCode == 200) {
        // 저장 성공 후 원본 데이터 업데이트
        _originalGrowth = List<String>.from(_selectedGrowth);
        _originalAtmosphere = List<String>.from(_selectedAtmosphere);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("저장에 실패했습니다.")),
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
      'self_intro': _selectedGrowth.join(','),
      'self_intro2': _selectedAtmosphere.join(','),
    };
  }

  Future<void> saveKeywordData() async {
    await saveCorpKeywordData();
  }

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildGrowthStep();
      case 1:
        return _buildAtmosphereStep();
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
  
  // 직접 입력 위젯
  Widget _buildCustomInputField({
    required int stepIndex,
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool isVisible,
    required Function(String) onChanged,
  }) {
    if (!isVisible) return const SizedBox.shrink();
    
    return Container(
      margin: EdgeInsets.only(top: 16.h),
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: Colors.grey.shade300),
      ),
                child: TextField(
        controller: controller,
        focusNode: focusNode,
        maxLines: 2,
        maxLength: 50,
        style: TextStyle(
          fontSize: 16.sp,
                      color: Colors.black,
          fontFamily: 'NotoSansKR',
        ),
                  decoration: InputDecoration(
          hintText: '직접 입력하세요',
          hintStyle: TextStyle(
            fontSize: 16.sp,
                        color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
                    border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.r),
          ),
                    filled: true,
                    fillColor: Colors.white,
          contentPadding: EdgeInsets.all(12.r),
        ),
        onChanged: onChanged,
      ),
    );
  }
  
  // 스텝 0: 우리 회사의 성장 방향
  Widget _buildGrowthStep() {
    final customInputValue = _customInputController0.text.trim();
    final hasCustomInput = customInputValue.isNotEmpty;
    final totalSelected = _selectedGrowth.length + (hasCustomInput ? 1 : 0);
    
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
        ..._growthOptions.map((option) {
          final isSelected = _selectedGrowth.contains(option);
          return _buildCheckboxItem(
            label: option,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedGrowth.remove(option);
                } else {
                  if (totalSelected < 3) {
                    _selectedGrowth.add(option);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('최대 3개까지 선택 가능합니다.')),
                    );
                  }
                }
              });
            },
          );
        }),
        // 직접 입력 옵션
        _buildCheckboxItem(
          label: '직접 입력',
          isSelected: hasCustomInput,
          onTap: () {
            setState(() {
              if (hasCustomInput) {
                _customInputController0.clear();
                _showCustomInput0 = false;
              } else {
                if (totalSelected < 3) {
                  _showCustomInput0 = true;
                  // 포커스 및 키보드 활성화
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _customInputFocusNode0.requestFocus();
                    SystemChannels.textInput.invokeMethod('TextInput.show');
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('최대 3개까지 선택 가능합니다.')),
                  );
                }
              }
            });
          },
        ),
        // 직접 입력 필드
        _buildCustomInputField(
          stepIndex: 0,
          controller: _customInputController0,
          focusNode: _customInputFocusNode0,
          isVisible: _showCustomInput0,
          onChanged: (value) {
            setState(() {
              if (value.trim().isEmpty) {
                _showCustomInput0 = false;
              }
            });
          },
        ),
      ],
    );
  }
  
  // 스텝 1: 근무하는 분위기
  Widget _buildAtmosphereStep() {
    final customInputValue = _customInputController1.text.trim();
    final hasCustomInput = customInputValue.isNotEmpty;
    final totalSelected = _selectedAtmosphere.length + (hasCustomInput ? 1 : 0);
    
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
        ..._atmosphereOptions.map((option) {
          final isSelected = _selectedAtmosphere.contains(option);
          return _buildCheckboxItem(
            label: option,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedAtmosphere.remove(option);
                } else {
                  if (totalSelected < 3) {
                    _selectedAtmosphere.add(option);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('최대 3개까지 선택 가능합니다.')),
                    );
                  }
                }
              });
            },
          );
        }),
        // 직접 입력 옵션
        _buildCheckboxItem(
          label: '직접 입력',
          isSelected: hasCustomInput,
          onTap: () {
            setState(() {
              if (hasCustomInput) {
                _customInputController1.clear();
                _showCustomInput1 = false;
              } else {
                if (totalSelected < 3) {
                  _showCustomInput1 = true;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _customInputFocusNode1.requestFocus();
                    SystemChannels.textInput.invokeMethod('TextInput.show');
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('최대 3개까지 선택 가능합니다.')),
                  );
                }
              }
            });
          },
        ),
        // 직접 입력 필드
        _buildCustomInputField(
          stepIndex: 1,
          controller: _customInputController1,
          focusNode: _customInputFocusNode1,
          isVisible: _showCustomInput1,
          onChanged: (value) {
            setState(() {
              if (value.trim().isEmpty) {
                _showCustomInput1 = false;
              }
            });
          },
        ),
      ],
    );
  }
  
  // ✅ 현재 스텝에서 생략 가능 여부 (입력이 없을 때)
  bool get _canSkipCurrentStep {
    switch (stepIndex) {
      case 0:
        return _selectedGrowth.isEmpty && _customInputController0.text.trim().isEmpty;
      case 1:
        return _selectedAtmosphere.isEmpty && _customInputController1.text.trim().isEmpty;
      default:
        return false;
    }
  }

  // ✅ 현재 스텝에 입력이 있는지 확인
  bool get _hasInputInCurrentStep {
    switch (stepIndex) {
      case 0:
        return _selectedGrowth.isNotEmpty || _customInputController0.text.trim().isNotEmpty;
      case 1:
        return _selectedAtmosphere.isNotEmpty || _customInputController1.text.trim().isNotEmpty;
      default:
        return false;
    }
  }

  // 다음 버튼 활성화 여부 - 항상 true (생략 가능)
  bool get _isNextButtonEnabled {
    return true;
  }

  // ✅ 생략하기 팝업 표시
  void _showSkipPopup() {
    showMatchingScoreWarningPopup(
      context,
      message: "매칭 점수에 영향을 줄 수 있어요!\n그래도 건너뛸까요?",
      subMessage: "업체 소개·비전 정보는 추후 MY 페이지에 추가할 수 있습니다",
      onSkip: () {
        _executeSkip();
      },
    );
  }

  // ✅ 생략 실행 - 바로 다음 페이지(회사에 대해 한마디)로 이동
  void _executeSkip() {
    _goToNextPage();
  }

  // ✅ 다음 페이지로 이동
  Future<void> _goToNextPage() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
    });

    _prepareDataForServer();
    await saveCorpKeywordData();

    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId != null && corpId.isNotEmpty) {
      await prefs.remove('corp_career_input_progress_$corpId');
      await prefs.remove('corp_career_input_cache_${corpId}_page0');
      await prefs.remove('corp_career_input_cache_${corpId}_page1');
      await prefs.remove('corp_career_input_cache_${corpId}_page3');
      await prefs.remove('corp_career_input_cache_${corpId}_page4');
      await prefs.remove('corp_career_input_cache_${corpId}_page5');
    }

    setState(() {
      _isSaving = false;
    });

    if (mounted) {
      if (widget.isEditMode) {
        Navigator.of(context).pop(true);
      } else {
        final prefs = await SharedPreferences.getInstance();
        final corpId = prefs.getString('corpId');
        if (corpId != null && corpId.isNotEmpty) {
          await prefs.setString(
              'corp_career_input_progress_$corpId', 'corp_3');
        }

        Navigator.of(context).push(
          _createCardRoute(
            CorpCareerInputData(corpId: corpId ?? ''),
          ),
        );
      }
    }
  }
  
  // 다음 스텝으로 이동
  void _nextStep() async {
    if (!_isNextButtonEnabled) return;

    // ✅ 각 단계에서 DB에 저장
    await _saveCurrentStepData();

    if (stepIndex < 1) {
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

      // corp_introduce (회사 소개)
      final corpIntroduce = _customInputController0.text.trim();
      if (corpIntroduce.isNotEmpty) {
        payload['corp_introduce'] = corpIntroduce;
      }

      // corp_different (회사 장점/차별점)
      final corpDifferent = _customInputController1.text.trim();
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
      _originalGrowth = List<String>.from(_selectedGrowth);
      _originalAtmosphere = List<String>.from(_selectedAtmosphere);
    } catch (e) {
      // 단계별 저장 오류 처리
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
      if (widget.isEditMode) {
        // 수정 모드면 프로필로 이동
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      } else {
        final prefs = await SharedPreferences.getInstance();
        final corpId = prefs.getString('corpId');
        if (corpId != null && corpId.isNotEmpty) {
          await prefs.setString(
              'corp_career_input_progress_$corpId', 'corp_1');
        }

        if (mounted) {
          Navigator.of(context).pushReplacement(
            _createCardRoute(
              CorpCareerInput(corpId: corpId ?? ''),
            ),
          );
        }
      }
    }
  }
  
  // 서버 전송용 데이터 준비 (직접 입력 포함)
  void _prepareDataForServer() {
    // 직접 입력 값이 있으면 리스트에 추가
    if (_customInputController0.text.trim().isNotEmpty) {
      if (!_selectedGrowth.contains(_customInputController0.text.trim())) {
        _selectedGrowth.add(_customInputController0.text.trim());
      }
    }
    if (_customInputController1.text.trim().isNotEmpty) {
      if (!_selectedAtmosphere.contains(_customInputController1.text.trim())) {
        _selectedAtmosphere.add(_customInputController1.text.trim());
      }
    }
  }
  
  // 하단 버튼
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
                              : (isLastStep ? _goToNextPage : _nextStep)),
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
                          Text(
                            "업체 소개·비전 정보",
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
              title: '업체 정보 등록',
              isScrolled: false, // 내부 그라데이션 비활성화 (별도 그라데이션 오버레이 사용)
              onBack: null, // 헤더의 뒤로 버튼 제거
              currentStep: 3,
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

  /// 좌우 슬라이드 애니메이션이 포함된 라우트
  Route _createCardRoute(Widget page) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) => page,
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
