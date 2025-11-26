import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '4_select_need_job_category.dart'; // 이전 페이지
import '6_select_target_type.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CorpCareerInputKeyWord extends StatefulWidget {
  const CorpCareerInputKeyWord({Key? key}) : super(key: key);

  @override
  CorpCareerInputKeyWordState createState() => CorpCareerInputKeyWordState();
}

class CorpCareerInputKeyWordState extends State<CorpCareerInputKeyWord> with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex = 0; // 0: MBTI, 1: 성격, 2: 어떤 인재를 채용하고 싶나요?, 3: 지원자의 어떤 부분에 높은 점수를 주고 싶나요?

  List<String> jobExperience = []; // 업직종 관련 경험 (팝업에서 설정)
  List<String> appealList = []; // 어필 키워드
  List<String> selectedMbtiList = []; // 선택된 MBTI 조합 리스트 (최대 3개)
  List<String> _selectedPerson = []; // 어떤 인재를 채용하고 싶나요? (최대 3개)
  List<String> _selectedSpecialty = []; // 지원자의 어떤 부분에 높은 점수를 주고 싶나요? (최대 3개)
  bool _isSaving = false;
  
  // MBTI 선택 상태 (각 컬럼별로 0 또는 1) - 현재 선택 중인 MBTI
  int _mbtiEnergy = 0; // 0: E, 1: I
  int _mbtiPerception = 0; // 0: S, 1: N
  int _mbtiJudgment = 0; // 0: T, 1: F
  int _mbtiPlanning = 0; // 0: J, 1: P
  
  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;
  
  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};

  // 성격 키워드 옵션
  final List<String> _appealOptions = [
    '차분한', '쿨한', '현실적인', '신중한', '상냥한', '자상한',
    '꼼꼼한', '센스있는', '창의적인', '도도한', '열정적인', '낙천적인',
    '리더형', '유머있는', '귀여운', '조용한', '신뢰적인', '사교적인',
    '성실한', '느긋한', '논리적인', '센치한', '사고적인'
  ];
  
  // 어떤 인재를 채용하고 싶나요? 옵션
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
  
  // 지원자의 어떤 부분에 높은 점수를 주고 싶나요? 옵션
  final List<String> _specialtyOptions = [
    "커뮤니케이션", "문제 해결 능력", "팀워크/협업", "빠른 학습 능력",
    "리더십", "시간 관리", "멀티태스킹", "문서 작성",
    "프레젠테이션/발표", "서비스 마인드", "외국어 능력", "데이터 분석",
    "디자인 툴 활용", "SNS·콘텐츠 제작", "마케팅 감각", "협상·세일즈 스킬",
    "창의적인 아이디어", "분석적 사고", "통계 해석", "스트레스 관리",
    "긍정 마인드", "글로벌 이해",
  ];
  
  // MBTI 설명 맵 (개별 이니셜)
  final Map<String, String> _mbtiDescriptions = {
    'E': '외향형',
    'I': '내향형',
    'S': '감각형',
    'N': '직관형',
    'T': '사고형',
    'F': '감정형',
    'J': '판단형(체계적)',
    'P': '인식형(융통성)',
  };
  
  // MBTI 조합 설명 맵 (현재 미사용, 향후 확장 가능)
  // ignore: unused_field
  final Map<String, String> _mbtiCombinationDescriptions = {
    'INTJ': '목표를 향해 조용히 전략을 설계하는 완벽주의 전략가',
    'INTP': '호기심으로 세상을 해부하는 논리적 탐구자',
    'ENTJ': '효율과 성과를 위해 움직이는 타고난 리더형 지휘관',
    'ENTP': '토론과 아이디어로 세상을 뒤흔드는 발명가형 혁신가',
    'INFJ': '깊은 통찰로 사람을 이해하는 조용한 상담가',
    'INFP': '마음속 가치에 충실하며 따뜻함을 전하는 이상주의자',
    'ENFJ': '타인을 이끄는 따뜻하고 karisma 있는 조화중재자',
    'ENFP': '열정과 창의력으로 주변을 밝히는 에너지 폭발형 탐험가',
    'ISTJ': '책임감 강하고 체계적으로 움직이는 현실주의 관리자',
    'ISFJ': '세심하고 헌신적으로 주변을 챙기는 수호자',
    'ESTJ': '규율과 조직을 중요시하는 현실적 리더형 관리자',
    'ESFJ': '배려와 화합을 중시하는 따뜻한 조화주의자',
    'ISTP': '문제 해결 중심으로 조용히 움직이는 실전형 장인',
    'ISFP': '자유롭고 온화하며 감성적인 아티스트',
    'ESTP': '순간 판단과 행동력이 뛰어난 모험가형 사업가',
    'ESFP': '사람들 속에서 에너지를 발산하는 천생 엔터테이너',
  };
  
  // MBTI 한글 이름 맵
  final Map<String, String> _mbtiKoreanNames = {
    'INTJ': '인티제',
    'INTP': '인팁',
    'ENTJ': '엔티제',
    'ENTP': '엔팁',
    'INFJ': '인프제',
    'INFP': '인프피',
    'ENFJ': '엔프제',
    'ENFP': '엔프피',
    'ISTJ': '잇티제',
    'ISFJ': '잇프제',
    'ESTJ': '엣티제',
    'ESFJ': '엣프제',
    'ISTP': '잇티피',
    'ISFP': '잇프피',
    'ESTP': '엣티피',
    'ESFP': '엣프피',
  };
  
  // 현재 선택 중인 MBTI 조합 생성 (문자열로)
  String get currentMbtiString {
    final energy = _mbtiEnergy == 0 ? 'E' : 'I';
    final perception = _mbtiPerception == 0 ? 'S' : 'N';
    final judgment = _mbtiJudgment == 0 ? 'T' : 'F';
    final planning = _mbtiPlanning == 0 ? 'J' : 'P';
    return energy + perception + judgment + planning;
  }
  
  // 서버 전송용 MBTI 리스트 (백엔드가 배열을 쉼표로 구분된 문자열로 변환)
  List<String> get mbtiList {
    return selectedMbtiList; // ["INTJ", "ENFP"] -> 백엔드에서 "INTJ,ENFP"로 변환
  }

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      jobExperience = List<String>.from(keywordData['job_experience'] ?? []);
      final savedMbti = keywordData['mbti'];
      if (savedMbti != null) {
        if (savedMbti is List) {
          // 리스트 형태로 저장된 경우 (각 MBTI가 4개 문자 배열)
          selectedMbtiList = savedMbti.map((mbti) {
            if (mbti is List && mbti.length >= 4) {
              return mbti.join('');
            } else if (mbti is String && mbti.length == 4) {
              return mbti;
            }
            return '';
          }).where((mbti) => mbti.isNotEmpty).toList().cast<String>();
        } else if (savedMbti is String) {
          // 문자열 형태로 저장된 경우
          if (savedMbti.length == 4) {
            selectedMbtiList = [savedMbti];
          }
        }
      }
      appealList = List<String>.from(keywordData['appeal_status'] ?? []);
      _selectedPerson = parseList(keywordData['self_intro3'] ?? []);
      _selectedSpecialty = parseList(keywordData['specialty'] ?? []);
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
      debugPrint('⚠️ parseList 오류: $e');
    }
    return [];
  }

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    _loadCachedData();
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

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null || corpId.isEmpty) return;

    final cacheKey = 'corp_career_input_cache_${corpId}_page4';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          jobExperience = List<String>.from(data['jobExperience'] ?? []);
          selectedMbtiList = List<String>.from(data['selectedMbtiList'] ?? []);
          _mbtiEnergy = data['mbtiEnergy'] ?? 0;
          _mbtiPerception = data['mbtiPerception'] ?? 0;
          _mbtiJudgment = data['mbtiJudgment'] ?? 0;
          _mbtiPlanning = data['mbtiPlanning'] ?? 0;
          appealList = List<String>.from(data['appealList'] ?? []);
          _selectedPerson = List<String>.from(data['selectedPerson'] ?? []);
          _selectedSpecialty = List<String>.from(data['selectedSpecialty'] ?? []);
          stepIndex = data['stepIndex'] ?? 0;
        });
        debugPrint('📥 캐시 복원 완료 (corp_page4): $cacheKey');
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

    final cacheKey = 'corp_career_input_cache_${corpId}_page4';
    final data = {
      'jobExperience': jobExperience,
      'selectedMbtiList': selectedMbtiList,
      'mbtiEnergy': _mbtiEnergy,
      'mbtiPerception': _mbtiPerception,
      'mbtiJudgment': _mbtiJudgment,
      'mbtiPlanning': _mbtiPlanning,
      'appealList': appealList,
      'selectedPerson': _selectedPerson,
      'selectedSpecialty': _selectedSpecialty,
      'stepIndex': stepIndex,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (corp_page4): $cacheKey');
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

    final Map<String, dynamic> payload = {'corpId': corpId};

    if (jobExperience.isNotEmpty) payload['job_experience'] = jobExperience;
    if (mbtiList.isNotEmpty) payload['mbti'] = mbtiList;
    if (appealList.isNotEmpty) payload['appeal_status'] = appealList;
    if (_selectedPerson.isNotEmpty) payload['self_intro3'] = _selectedPerson;
    if (_selectedSpecialty.isNotEmpty) payload['specialty'] = _selectedSpecialty;

    debugPrint('📤 전송할 데이터: $payload');

    try {
      final response = await http.post(
        Uri.parse('https://api.itlab.io.kr/corp_career_input4/saveCorpKeywordData'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(payload),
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
      "job_experience": jobExperience,
      "mbti": mbtiList,
      "appeal_status": appealList,
      "self_intro3": _selectedPerson,
      "specialty": _selectedSpecialty,
    };
  }

  Future<void> saveKeywordData() async {
    await saveCorpKeywordData();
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

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildMbtiStep();
      case 1:
        return _buildAppealStep();
      case 2:
        return _buildPersonStep();
      case 3:
        return _buildSpecialtyStep();
      default:
        return const SizedBox.shrink();
    }
  }
  
  // MBTI 컬럼 위젯 빌드
  Widget _buildMbtiColumn({
    required String title,
    required List<String> options,
    required int selectedIndex,
    required Function(int) onChanged,
  }) {
    final selectedValue = options[selectedIndex];
    final description = _mbtiDescriptions[selectedValue] ?? '';
    
    return Expanded(
      child: Column(
        children: [
          GestureDetector(
            onTap: () {
              if (selectedIndex > 0) {
                onChanged(selectedIndex - 1);
              }
            },
            child: Icon(
              Icons.keyboard_arrow_up,
              size: 20.sp,
              color: selectedIndex > 0 ? const Color(0xFFEAB349) : Colors.grey,
            ),
          ),
          SizedBox(height: 8.h),
          GestureDetector(
            onVerticalDragUpdate: (details) {},
            onVerticalDragEnd: (details) {
              if (details.primaryVelocity != null) {
                if (details.primaryVelocity! < -500 && selectedIndex < options.length - 1) {
                  onChanged(selectedIndex + 1);
                } else if (details.primaryVelocity! > 500 && selectedIndex > 0) {
                  onChanged(selectedIndex - 1);
                }
              }
            },
        child: Container(
          width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 20.h),
          child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
            children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    selectedValue,
                style: TextStyle(
                      fontSize: 28.sp,
                  fontWeight: FontWeight.bold,
                      fontFamily: 'NotoSansKR',
                  color: Colors.black,
                ),
              ),
                  SizedBox(height: 6.h),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 8.h),
          GestureDetector(
            onTap: () {
              if (selectedIndex < options.length - 1) {
                onChanged(selectedIndex + 1);
              }
            },
            child: Icon(
              Icons.keyboard_arrow_down,
              size: 20.sp,
              color: selectedIndex < options.length - 1 ? const Color(0xFFEAB349) : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
  
  // MBTI 조합 프레임 위젯 (작은 크기)
  Widget _buildMbtiCombinationCard(String mbti) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(
          color: const Color(0xFFEAB349),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            mbti,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
              color: const Color(0xFFEAB349),
            ),
          ),
          SizedBox(width: 4.w),
          Text(
            _mbtiKoreanNames[mbti] ?? '',
            style: TextStyle(
              fontSize: 14.sp,
              fontFamily: 'NotoSansKR',
              color: Colors.grey,
            ),
          ),
          SizedBox(width: 8.w),
          GestureDetector(
            onTap: () {
              setState(() {
                selectedMbtiList.remove(mbti);
              });
              _saveCachedData();
            },
            child: Icon(
              Icons.close,
              size: 18.sp,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  // 스텝 0: MBTI 선택
  Widget _buildMbtiStep() {
    final currentMbti = currentMbtiString;
    final canAdd = selectedMbtiList.length < 3 && !selectedMbtiList.contains(currentMbti);
    
    return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
        Text(
          'MBTI를 선택해주세요! (최대 3개)',
                style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        
        // 선택된 MBTI 조합 프레임들 (작은 크기)
        if (selectedMbtiList.isNotEmpty) ...[
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: selectedMbtiList.map((mbti) {
              return _buildMbtiCombinationCard(mbti);
            }).toList(),
          ),
          SizedBox(height: 20.h),
        ],
        
        // MBTI 컨트롤 프레임
        Row(
          children: [
            _buildMbtiColumn(
              title: '에너지 방향',
              options: ['E', 'I'],
              selectedIndex: _mbtiEnergy,
              onChanged: (index) {
                setState(() {
                  _mbtiEnergy = index;
                });
                _saveCachedData();
              },
            ),
            SizedBox(width: 8.w),
            _buildMbtiColumn(
              title: '인식',
              options: ['S', 'N'],
              selectedIndex: _mbtiPerception,
              onChanged: (index) {
                setState(() {
                  _mbtiPerception = index;
                });
                _saveCachedData();
              },
            ),
            SizedBox(width: 8.w),
            _buildMbtiColumn(
              title: '판단',
              options: ['T', 'F'],
              selectedIndex: _mbtiJudgment,
              onChanged: (index) {
                setState(() {
                  _mbtiJudgment = index;
                });
                _saveCachedData();
              },
            ),
            SizedBox(width: 8.w),
            _buildMbtiColumn(
              title: '계획성',
              options: ['J', 'P'],
              selectedIndex: _mbtiPlanning,
              onChanged: (index) {
                        setState(() {
                  _mbtiPlanning = index;
                });
                _saveCachedData();
              },
            ),
          ],
        ),
        
        // 추가 버튼 (MBTI 컨트롤 프레임 밑에 배치)
        SizedBox(height: 20.h),
        SizedBox(
          width: double.infinity,
          height: 48.h,
          child: ElevatedButton(
            onPressed: canAdd
                ? () {
                    setState(() {
                      if (selectedMbtiList.length < 3 && !selectedMbtiList.contains(currentMbti)) {
                        selectedMbtiList.add(currentMbti);
                      } else if (selectedMbtiList.length >= 3) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('최대 3개까지 추가 가능합니다.')),
                        );
                      } else if (selectedMbtiList.contains(currentMbti)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('이미 추가된 MBTI입니다.')),
                        );
                      }
                    });
                    _saveCachedData();
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: canAdd ? const Color(0xFFEAB349) : Colors.grey.shade300,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            child: Text(
              '추가',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                fontFamily: 'NotoSansKR',
                color: canAdd ? Colors.white : Colors.grey,
              ),
            ),
          ),
        ),
      ],
    );
  }
  
  // 스텝 1: 성격 선택
  Widget _buildAppealStep() {
    return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
        Text(
          '성격 키워드를 선택해주세요! (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._appealOptions.map((appeal) {
          final isSelected = appealList.contains(appeal);
          return _buildCheckboxItem(
            label: appeal,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  appealList.remove(appeal);
                } else {
                  if (appealList.length < 3) {
                    appealList.add(appeal);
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
      ],
    );
  }
  
  // 스텝 2: 어떤 인재를 채용하고 싶나요?
  Widget _buildPersonStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '어떤 인재를 채용하고 싶나요? (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._personOptions.map((person) {
          final isSelected = _selectedPerson.contains(person);
          return _buildCheckboxItem(
            label: person,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedPerson.remove(person);
                } else {
                  if (_selectedPerson.length < 3) {
                    _selectedPerson.add(person);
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
      ],
    );
  }
  
  // 스텝 3: 지원자의 어떤 부분에 높은 점수를 주고 싶나요?
  Widget _buildSpecialtyStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
        Text(
          '지원자의 어떤 부분에 높은 점수를 주고 싶나요? (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._specialtyOptions.map((specialty) {
          final isSelected = _selectedSpecialty.contains(specialty);
          return _buildCheckboxItem(
            label: specialty,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedSpecialty.remove(specialty);
                } else {
                  if (_selectedSpecialty.length < 3) {
                    _selectedSpecialty.add(specialty);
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
      ],
    );
  }
  
  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        return selectedMbtiList.isNotEmpty; // 최소 1개 이상 선택되어야 함
      case 1:
        return appealList.isNotEmpty;
      case 2:
        return _selectedPerson.isNotEmpty;
      case 3:
        return _selectedSpecialty.isNotEmpty;
      default:
        return false;
    }
  }
  
  // 다음 스텝으로 이동
  void _nextStep() {
    if (!_isNextButtonEnabled) return;
    
    _saveCachedData();
    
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
      _saveCachedData();
    } else {
      await _saveCachedData();
      final prefs = await SharedPreferences.getInstance();
                                final corpId = prefs.getString('corpId');
                                if (corpId != null && corpId.isNotEmpty) {
                                  await prefs.setString(
            'corp_career_input_progress_$corpId', 'corp_3_2');
                                  debugPrint('📍 진행 상태 되돌림: corp_3_2');
                                }

                                if (mounted) {
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (_) => CorpCareerInputTarget2(),
                                    ),
                                  );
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
                              
                              await saveCorpKeywordData();

                              final prefs = await SharedPreferences.getInstance();
                                final corpId = prefs.getString('corpId');
                                if (corpId != null && corpId.isNotEmpty) {
                                  await prefs.setString(
                                    'corp_career_input_progress_$corpId', 'corp_4_2');
                                  debugPrint('📍 진행 상태 저장: corp_4_2');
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
                    "지원자 경험·MBTI·성격 정보",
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

  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 700),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const CorpCareerInputKeyWord3(),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final rotate = Tween(begin: -1.0, end: 0.0).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeInOut),
        );
        return AnimatedBuilder(
          animation: rotate,
          child: child,
          builder: (context, child) {
            final angle = rotate.value * 3.1416 / 2;
            return Transform(
              transform: Matrix4.rotationY(angle),
              alignment: Alignment.center,
              child: child,
            );
          },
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
