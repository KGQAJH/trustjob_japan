import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '6_select_target_type.dart'; // 이전 페이지
import '8_select_target_additional_data_etc.dart'; // 추가 정보 입력 페이지
import '../../input_data/user/99_check_point.dart'; // 체크포인트 팝업
import '../../maching_card/corp/match_card_all_list_corp.dart'; // 홈 화면
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';

class CorpCareerInputKeyWordIntro extends StatefulWidget {
  const CorpCareerInputKeyWordIntro({Key? key}) : super(key: key);

  @override
  CorpCareerInputKeyWordIntroState createState() =>
      CorpCareerInputKeyWordIntroState();
}

class CorpCareerInputKeyWordIntroState
    extends State<CorpCareerInputKeyWordIntro> with TickerProviderStateMixin {
  // 스텝 관리 (0-2, 총 3개 스텝)
  int stepIndex = 0;
  
  // 각 스텝별 선택 상태
  List<String> _selectedGrowth = []; // 우리 회사의 성장 방향 (최대 3개)
  List<String> _selectedAtmosphere = []; // 근무하는 분위기 (최대 3개)
  List<String> _selectedPerson = []; // 어떤 사람을 구직하고 싶은가 (최대 3개)
  
  // 직접 입력 상태
  bool _showCustomInput0 = false; // 스텝 0 직접 입력 표시 여부
  bool _showCustomInput1 = false; // 스텝 1 직접 입력 표시 여부
  bool _showCustomInput2 = false; // 스텝 2 직접 입력 표시 여부
  
  // 직접 입력 컨트롤러
  final TextEditingController _customInputController0 = TextEditingController();
  final TextEditingController _customInputController1 = TextEditingController();
  final TextEditingController _customInputController2 = TextEditingController();
  
  // 직접 입력 포커스 노드
  final FocusNode _customInputFocusNode0 = FocusNode();
  final FocusNode _customInputFocusNode1 = FocusNode();
  final FocusNode _customInputFocusNode2 = FocusNode();

  bool _isSaving = false;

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
  
  // 스텝 2: 어떤 사람을 구직하고 싶은가 옵션
  final List<String> _personOptions = [
    '성실하고 책임감 있는 사람',
    '스스로 업무를 찾아서 하는 적극적인 사람',
    '변화에 빠르게 적응하는 유연한 사람',
    '소통이 원활하고 협업을 좋아하는 사람',
    '꼼꼼하고 디테일에 강한 사람',
    '고객 중심 사고를 가진 사람',
    '긍정적이고 문제 해결을 즐기는 사람',
    '목표를 향해 집요하게 추진하는 사람',
    '규칙과 프로세스를 잘 지키는 사람',
    '창의적인 아이디어를 제안하는 사람',
    '성장 의지가 강한 사람',
    '팀의 분위기를 좋게 만드는 사람',
  ];
  
  // 스텝별 제목
  final List<String> _stepTitles = [
    '우리 회사의 성장 방향은? (최대 3개)',
    '근무하는 분위기는 어떤 편인가요? (최대 3개)',
    '어떤 사람을 구직하고 싶으신가요? (최대 3개)',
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
      if (keywordData['self_intro3'] != null && keywordData['self_intro3'].toString().isNotEmpty) {
        _selectedPerson = parseList(keywordData['self_intro3']);
      }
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
      print("parseList 오류: $e");
    }

    return [];
  }

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    _loadCachedData();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
    
    // 직접 입력 컨트롤러 리스너
    _customInputController0.addListener(() {
      _saveCachedData();
    });
    _customInputController1.addListener(() {
      _saveCachedData();
    });
    _customInputController2.addListener(() {
      _saveCachedData();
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
    _customInputController2.dispose();
    _customInputFocusNode0.dispose();
    _customInputFocusNode1.dispose();
    _customInputFocusNode2.dispose();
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

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null || corpId.isEmpty) return;

    final cacheKey = 'corp_career_input_cache_${corpId}_page5';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          _selectedGrowth = List<String>.from(data['selectedGrowth'] ?? []);
          _selectedAtmosphere = List<String>.from(data['selectedAtmosphere'] ?? []);
          _selectedPerson = List<String>.from(data['selectedPerson'] ?? []);
          _customInputController0.text = data['customInput0'] ?? '';
          _customInputController1.text = data['customInput1'] ?? '';
          _customInputController2.text = data['customInput2'] ?? '';
          _showCustomInput0 = data['showCustomInput0'] ?? false;
          _showCustomInput1 = data['showCustomInput1'] ?? false;
          _showCustomInput2 = data['showCustomInput2'] ?? false;
          stepIndex = data['stepIndex'] ?? 0;
        });
        debugPrint('📥 캐시 복원 완료 (corp_page5): $cacheKey');
      } catch (e) {
        debugPrint('⚠️ 캐시 복원 실패: $e');
      }
    }
  }

  /// 캐시에 데이터 저장
  Future<void> _saveCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null || corpId.isEmpty) return;

    final cacheKey = 'corp_career_input_cache_${corpId}_page5';
    final data = {
      'selectedGrowth': _selectedGrowth,
      'selectedAtmosphere': _selectedAtmosphere,
      'selectedPerson': _selectedPerson,
      'customInput0': _customInputController0.text,
      'customInput1': _customInputController1.text,
      'customInput2': _customInputController2.text,
      'showCustomInput0': _showCustomInput0,
      'showCustomInput1': _showCustomInput1,
      'showCustomInput2': _showCustomInput2,
      'stepIndex': stepIndex,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (corp_page5): $cacheKey');
  }

  /// 서버로 데이터 전송
  Future<void> saveCorpKeywordData() async {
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
      'self_intro3': _selectedPerson.join(','),
    };

    print("전송할 데이터: $keywordData");

    try {
      final response = await http.post(
        Uri.parse('https://api.itlab.io.kr/corp_career_input4/saveCorpKeywordData'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(keywordData),
      );

      if (response.statusCode == 200) {
        print("키워드 정보 저장 성공!");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );
      } else {
        print("저장 실패: ${response.body}");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("저장에 실패했습니다.")),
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
      'self_intro': _selectedGrowth.join(','),
      'self_intro2': _selectedAtmosphere.join(','),
      'self_intro3': _selectedPerson.join(','),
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
      case 2:
        return _buildPersonStep();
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
              _saveCachedData();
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
            _saveCachedData();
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
            _saveCachedData();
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
              _saveCachedData();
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
            _saveCachedData();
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
            _saveCachedData();
          },
        ),
      ],
    );
  }
  
  // 스텝 2: 어떤 사람을 구직하고 싶은가
  Widget _buildPersonStep() {
    final customInputValue = _customInputController2.text.trim();
    final hasCustomInput = customInputValue.isNotEmpty;
    final totalSelected = _selectedPerson.length + (hasCustomInput ? 1 : 0);
    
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
        ..._personOptions.map((option) {
          final isSelected = _selectedPerson.contains(option);
          return _buildCheckboxItem(
            label: option,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedPerson.remove(option);
                } else {
                  if (totalSelected < 3) {
                    _selectedPerson.add(option);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('최대 3개까지 선택 가능합니다.')),
                    );
                  }
                }
              });
              _saveCachedData();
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
                _customInputController2.clear();
                _showCustomInput2 = false;
              } else {
                if (totalSelected < 3) {
                  _showCustomInput2 = true;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _customInputFocusNode2.requestFocus();
                    SystemChannels.textInput.invokeMethod('TextInput.show');
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('최대 3개까지 선택 가능합니다.')),
                  );
                }
              }
            });
            _saveCachedData();
          },
        ),
        // 직접 입력 필드
        _buildCustomInputField(
          stepIndex: 2,
          controller: _customInputController2,
          focusNode: _customInputFocusNode2,
          isVisible: _showCustomInput2,
          onChanged: (value) {
            setState(() {
              if (value.trim().isEmpty) {
                _showCustomInput2 = false;
              }
            });
            _saveCachedData();
          },
        ),
      ],
    );
  }
  
  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        return _selectedGrowth.isNotEmpty || _customInputController0.text.trim().isNotEmpty;
      case 1:
        return _selectedAtmosphere.isNotEmpty || _customInputController1.text.trim().isNotEmpty;
      case 2:
        return _selectedPerson.isNotEmpty || _customInputController2.text.trim().isNotEmpty;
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
      await _saveCachedData();
                          final prefs = await SharedPreferences.getInstance();
                          final corpId = prefs.getString('corpId');
                          if (corpId != null && corpId.isNotEmpty) {
                            await prefs.setString(
          'corp_career_input_progress_$corpId', 'corp_4_3');
                            debugPrint('📍 진행 상태 되돌림: corp_4_3');
                          }

                          if (mounted) {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => CorpCareerInputKeyWord3(),
                              ),
                            );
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
    if (_customInputController2.text.trim().isNotEmpty) {
      if (!_selectedPerson.contains(_customInputController2.text.trim())) {
        _selectedPerson.add(_customInputController2.text.trim());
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
                            debugPrint('✅ 기업 경력 입력 완료 - 진행 상태 및 모든 캐시 삭제됨');
                          }

                              setState(() {
                                _isSaving = false;
                              });

                          if (mounted) {
                                // 체크포인트 팝업 표시
                                final prefs = await SharedPreferences.getInstance();
                                final corpId = prefs.getString('corpId') ?? '';
                                
                                showCheckPointPopupWithButtons(
                                  context,
                                  userId: corpId, // corpId를 userId 파라미터로 전달
                                  title: '매칭에 큰! 도움이 되는 추가 정보를 입력하시겠어요?',
                                  yesButtonText: '네!',
                                  onNoTap: () {
                                    // 아니요 버튼: 기존 홈으로 이동
                                    Navigator.of(context).pushReplacement(
                                      MaterialPageRoute(
                                        builder: (_) => MatchCardAllListCorp(
                                          title: "데일리",
                                          corpId: corpId,
                                        ),
                                      ),
                                    );
                                  },
                                  onYesTap: () {
                                    // 네! 버튼: 추가 정보 입력 페이지로 이동
                                    Navigator.of(context).pushReplacement(
                                      MaterialPageRoute(
                                        builder: (_) => const corpCareerbasicState(),
                                      ),
                                    );
                                  },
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

  @override
  Widget build(BuildContext context) {
    final double navBottomPadding = 16.h;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60.0 + navBottomPadding),
        child: TopNavigationBarNomalForm(
          title: '기업 정보 등록',
          isScrolled: _isScrolled,
          bottomPadding: navBottomPadding,
          onBack: null, // 헤더의 뒤로 버튼 제거
        ),
      ),
      body: Column(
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
                    "기업 소개·비전 정보",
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
