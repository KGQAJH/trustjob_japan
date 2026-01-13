import 'package:flutter/material.dart';
import '4_select_work_type.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../components/top_navigation_bar_nomal_form.dart';
import '6_input_self_introduce.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class UserCareerInputKeyWord extends StatefulWidget {
  final bool isEditMode;
  final Map<String, dynamic>? existingData;
  final int? popupType; // ✅ 팝업 타입 (1: 이미지, 2: 소개, 3: 필수)

  const UserCareerInputKeyWord({
    Key? key,
    this.isEditMode = false,
    this.existingData,
    this.popupType, // ✅ 팝업 타입 추가
  }) : super(key: key);

  @override
  UserCareerInputKeyWordState createState() => UserCareerInputKeyWordState();
}

class UserCareerInputKeyWordState extends State<UserCareerInputKeyWord>
    with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex = 0; // 0: 경험, 1: MBTI, 2: 어필

  List<String> jobExperience = [];
  List<String> appealList = [];
  bool _isSaving = false;

  // MBTI 선택 상태 (각 컬럼별로 0 또는 1)
  int _mbtiEnergy = 0; // 0: E, 1: I
  int _mbtiPerception = 0; // 0: S, 1: N
  int _mbtiJudgment = 0; // 0: T, 1: F
  int _mbtiPlanning = 0; // 0: J, 1: P

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;

  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};

  // 옵션 리스트 (popup_keyword_1.dart와 동일하게 통일)
  static final List<String> experienceOptions = [
    "개발",
    "데이터 분석",
    "디자인",
    "기획/PM",
    "마케팅/광고",
    "영업/CS",
    "금융/회계",
    "법률/정책",
    "의료/보건",
    "교육/강사",
    "제조/엔지니어",
    "건축/설계",
    "부동산",
    "물류/운송",
    "예술/미디어",
    "스포츠/트레이너",
    "요식업/푸드",
    "패션/뷰티",
    "서비스업",
    "관광/항공"
  ];

  static final List<String> appealOptions = [
    '차분한',
    '쿨한',
    '현실적인',
    '신중한',
    '상냥한',
    '자상한',
    '꼼꼼한',
    '센스있는',
    '창의적인',
    '도도한',
    '열정적인',
    '낙천적인',
    '리더형',
    '유머있는',
    '귀여운',
    '조용한',
    '신뢰적인',
    '사교적인',
    '성실한',
    '느긋한',
    '논리적인',
    '센치한',
    '사고적인'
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

  // MBTI 조합 설명 맵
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

  // 현재 선택된 MBTI 리스트 생성 (완성된 문자열 형식)
  List<String> get mbtiList {
    final energy = _mbtiEnergy == 0 ? 'E' : 'I';
    final perception = _mbtiPerception == 0 ? 'S' : 'N';
    final judgment = _mbtiJudgment == 0 ? 'T' : 'F';
    final planning = _mbtiPlanning == 0 ? 'J' : 'P';
    return [energy + perception + judgment + planning]; // "ENTJ" 형식으로 반환
  }

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      jobExperience = List<String>.from(keywordData['job_experience'] ?? []);
      final savedMbti = List<String>.from(keywordData['mbti'] ?? []);
      if (savedMbti.isNotEmpty) {
        // MBTI 문자열을 각 컬럼으로 변환 (예: ["ENTJ"] → E, N, T, J)
        final mbtiStr = savedMbti[0];
        if (mbtiStr.length == 4) {
          _mbtiEnergy = mbtiStr[0] == 'I' ? 1 : 0;
          _mbtiPerception = mbtiStr[1] == 'N' ? 1 : 0;
          _mbtiJudgment = mbtiStr[2] == 'F' ? 1 : 0;
          _mbtiPlanning = mbtiStr[3] == 'P' ? 1 : 0;
        }
      }
      appealList = List<String>.from(keywordData['appeal_status'] ?? []);
    });
  }

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    _loadDataFromDB(); // ✅ DB에서 데이터 복원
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
      await prefs.remove('career_input_progress_$userId');
      return;
    }

    await prefs.setString('career_input_progress_$userId', 'career_3');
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

        final savedMbti = parseList(data['mbti'] ?? []);
        final parsedJobExp = parseList(data['job_experience'] ?? []);
        final parsedAppeal = parseList(data['appeal_status'] ?? []);

        setState(() {
          jobExperience = parsedJobExp;
          if (savedMbti.isNotEmpty) {
            // MBTI 문자열을 각 컬럼으로 변환 (예: ["ENTJ"] → E, N, T, J)
            final mbtiStr = savedMbti[0];
            if (mbtiStr.length == 4) {
              _mbtiEnergy = mbtiStr[0] == 'I' ? 1 : 0;
              _mbtiPerception = mbtiStr[1] == 'N' ? 1 : 0;
              _mbtiJudgment = mbtiStr[2] == 'F' ? 1 : 0;
              _mbtiPlanning = mbtiStr[3] == 'P' ? 1 : 0;
            }
          }
          appealList = parsedAppeal;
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

    // DB에서 키워드 데이터 조회
    try {
      final response = await http.get(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/user_career_input3/getKeywordData/$userId'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['ok'] == true && json['data'] != null) {
          final data = json['data'];
          final savedMbti = List<String>.from(data['mbti'] ?? []);

          if (mounted) {
            setState(() {
              jobExperience = List<String>.from(data['job_experience'] ?? []);
              appealList = List<String>.from(data['appeal_status'] ?? []);

              // MBTI 문자열을 각 컬럼으로 변환 (예: ["ENTJ"] → E, N, T, J)
              if (savedMbti.isNotEmpty) {
                final mbtiStr = savedMbti[0];
                if (mbtiStr.length == 4) {
                  _mbtiEnergy = mbtiStr[0] == 'I' ? 1 : 0;
                  _mbtiPerception = mbtiStr[1] == 'N' ? 1 : 0;
                  _mbtiJudgment = mbtiStr[2] == 'F' ? 1 : 0;
                  _mbtiPlanning = mbtiStr[3] == 'P' ? 1 : 0;
                }
              }

              stepIndex = 0;
            });
          }
        }
      }
    } catch (e) {
      // DB 조회 오류 처리
    }

    // 진행 상태 복원 (페이지 이동용)
    final progressState = prefs.getString('personality_progress_$userId');
    if (progressState != null) {
      if (progressState == 'personality_1') {
        setState(() {
          stepIndex = 1; // MBTI 페이지
        });
      } else if (progressState == 'personality_2') {
        setState(() {
          stepIndex = 2; // 어필 포인트 페이지
        });
      }
    }
  }

  /// 리스트 파싱 헬퍼 메서드
  List<String> parseList(dynamic raw) {
    try {
      if (raw is String) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e.toString().trim()).toList();
          }
        } catch (_) {
          return raw
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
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

    if (jobExperience.isNotEmpty) payload['job_experience'] = jobExperience;
    if (mbtiList.isNotEmpty) payload['mbti'] = mbtiList;
    if (appealList.isNotEmpty) payload['appeal_status'] = appealList;

    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/user_career_input3/saveKeywordData'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (res.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("저장에 실패했습니다: ${res.statusCode}")),
        );
      }
    } catch (e) {
      if (!mounted) return;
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

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildExperienceStep();
      case 1:
        return _buildMbtiStep();
      case 2:
        return _buildAppealStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // 스텝 0: 경험 선택
  Widget _buildExperienceStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '[필수]업‧직종 관련 경험을 선택해주세요! (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ...experienceOptions.map((experience) {
          final isSelected = jobExperience.contains(experience);
          return _buildCheckboxItem(
            label: experience,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  jobExperience.remove(experience);
                } else {
                  if (jobExperience.length < 3) {
                    jobExperience.add(experience);
                  }
                }
              });
            },
          );
        }),
      ],
    );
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
          // 위 화살표 버튼 (▲)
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
          // 드래그 가능한 영역
          GestureDetector(
            onVerticalDragUpdate: (details) {
              // 드래그 중에는 아무것도 하지 않음
            },
            onVerticalDragEnd: (details) {
              if (details.primaryVelocity != null) {
                if (details.primaryVelocity! < -500 &&
                    selectedIndex < options.length - 1) {
                  // 아래로 드래그 (다음 옵션)
                  onChanged(selectedIndex + 1);
                } else if (details.primaryVelocity! > 500 &&
                    selectedIndex > 0) {
                  // 위로 드래그 (이전 옵션)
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
                  // 제목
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
                  // 선택된 이니셜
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
                  // 설명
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
          // 아래 화살표 버튼 (▼)
          GestureDetector(
            onTap: () {
              if (selectedIndex < options.length - 1) {
                onChanged(selectedIndex + 1);
              }
            },
            child: Icon(
              Icons.keyboard_arrow_down,
              size: 20.sp,
              color: selectedIndex < options.length - 1
                  ? const Color(0xFFEAB349)
                  : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  // 스텝 1: MBTI 선택
  Widget _buildMbtiStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '[필수]MBTI를 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 60.h),
        // 선택된 이니셜을 좌측 정렬로 표시 (INTJ, 인티제 형식)
        if (mbtiList.length == 4) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                mbtiList.join(''),
                style: TextStyle(
                  fontSize: 32.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                  color: const Color(0xFFEAB349),
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                _mbtiKoreanNames[mbtiList.join('')] ?? '',
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                  color: Colors.grey,
                ),
              ),
            ],
          ),
          // MBTI 조합 설명
          Text(
            _mbtiCombinationDescriptions[mbtiList.join('')] ?? '',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
              color: const Color(0xFFEAB349),
            ),
            textAlign: TextAlign.left,
          ),
        ],
        SizedBox(height: 60.h),
        // 4개 컬럼을 가로로 배치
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
              },
            ),
          ],
        ),
      ],
    );
  }

  // 스텝 2: 어필 선택
  Widget _buildAppealStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '[필수]성격 키워드를 선택해주세요! (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ...appealOptions.map((appeal) {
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
                  }
                }
              });
            },
          );
        }),
      ],
    );
  }

  // ✅ 팝업 모드에서 완료 버튼 표시 여부
  bool get _shouldShowCompleteButton {
    if (widget.popupType == 2) {
      // 각 스텝에서 필요한 정보가 입력되었을 때 완료 버튼 표시
      switch (stepIndex) {
        case 0:
          return jobExperience.isNotEmpty;
        case 1:
          return mbtiList.isNotEmpty;
        case 2:
          return appealList.isNotEmpty;
        default:
          return false;
      }
    }
    return false;
  }

  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        return jobExperience.isNotEmpty;
      case 1:
        return true; // MBTI는 항상 선택됨 (기본값)
      case 2:
        return appealList.isNotEmpty;
      default:
        return false;
    }
  }

  // 다음 스텝으로 이동
  void _nextStep() async {
    if (!_isNextButtonEnabled) return;

    // ✅ 팝업 모드일 때는 stepIndex를 증가시키지 않음 (완료 버튼 유지)
    if (widget.popupType == 2 && _shouldShowCompleteButton) {
      // 팝업 모드에서 필요한 정보가 입력되었으면 완료 버튼이 표시되므로 여기서는 아무것도 하지 않음
      return;
    }

    // ✅ 각 단계에서 DB에 저장
    await _saveCurrentStepData();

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

  /// 각 단계에서 현재 데이터를 DB에 부분 저장
  Future<void> _saveCurrentStepData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null || userId.isEmpty) {
      return;
    }

    final Map<String, dynamic> payload = {'userId': userId};

    // 현재 단계의 데이터만 추가
    if (jobExperience.isNotEmpty) payload['job_experience'] = jobExperience;
    if (mbtiList.isNotEmpty) payload['mbti'] = mbtiList;
    if (appealList.isNotEmpty) payload['appeal_status'] = appealList;

    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/user_career_input3/saveKeywordData'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (res.statusCode == 200) {
        // 키워드 단계별 저장 성공
      }
    } catch (e) {
      // 키워드 단계별 저장 오류 처리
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
        await prefs.setString('career_input_progress_$userId', 'career_2_3');
      }

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const UserCareerInputJobType(),
          ),
        );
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
                                setState(() {
                                  _isSaving = false;
                                });
                                if (mounted) {
                                  Navigator.pop(context, true);
                                }
                                return;
                              }

                              // ✅ 팝업 모드일 때는 데일리 페이지로 돌아감 (소개 정보만 필요하므로)
                              if (widget.popupType == 2) {
                                setState(() {
                                  _isSaving = false;
                                });
                                if (mounted) {
                                  // 팝업에서 이동한 경우 데일리 페이지로 돌아감
                                  Navigator.of(context).popUntil((route) => route.isFirst || route.settings.name == '/match_card_all_list');
                                }
                                return;
                              }

                              final prefs =
                                  await SharedPreferences.getInstance();
                              final userId = prefs.getString('userId');
                              if (userId != null && userId.isNotEmpty) {
                                await prefs.setString(
                                    'career_input_progress_$userId',
                                    'career_3_2');
                              }

                              setState(() {
                                _isSaving = false;
                              });

                              if (mounted) {
                                Navigator.of(context).push(_createCardRoute());
                              }
                            }
                          : (_shouldShowCompleteButton
                              ? () async {
                                  // ✅ 팝업 모드에서 완료 버튼 클릭 시
                                  setState(() {
                                    _isSaving = true;
                                  });

                                  try {
                                    await _saveKeywordData();

                                    setState(() {
                                      _isSaving = false;
                                    });

                                    if (mounted) {
                                      // 팝업에서 이동한 경우 데일리 페이지로 돌아감
                                      Navigator.of(context).popUntil((route) => route.isFirst || route.settings.name == '/match_card_all_list');
                                    }
                                  } catch (e) {
                                    setState(() {
                                      _isSaving = false;
                                    });

                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                            content: Text(
                                                "저장 중 오류가 발생했습니다: $e")),
                                      );
                                    }
                                  }
                                }
                              : _nextStep)),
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
                              : (isLastStep ? "저장" : "다음"),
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
                          "경험과 성격을 입력해주세요!",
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
              currentStep: 6,
              totalSteps: 8,
            ),
          ),
        ],
      ),
    );
  }

  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const UserCareerInputSelfIntro(),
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
