import 'dart:async';
import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '3_input_self_comment.dart'; // 이전 페이지
import '5_select_job_opening_info.dart'; // 다음 페이지
import '../user/99_check_point.dart'; // ✅ 매칭 점수 경고 팝업
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class CorpCareerInputTarget extends StatefulWidget {
  final int? initialStep; // 초기 스텝 설정
  final bool isEditMode; // 수정 모드 여부
  final Map<String, dynamic>? existingData; // 기존 데이터

  const CorpCareerInputTarget({
    Key? key,
    this.initialStep,
    this.isEditMode = false,
    this.existingData,
  }) : super(key: key);

  @override
  CorpCareerInputTargetState createState() => CorpCareerInputTargetState();
}

class CorpCareerInputTargetState extends State<CorpCareerInputTarget>
    with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex = 0; // 0: 희망 지원자 성별, 1: 희망 지원자 국적, 2: 고용형태, 3: 희망 지원자 연령대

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

  /// 선택된 값들 (모두 리스트로 변경)
  List<String> _selectedAge = []; // 선택된 연령대 목록
  List<String> _selectedGender = []; // 선택된 성별 목록 (리스트로 변경)
  List<String> _selectedNationality = []; // 선택된 국적 목록 (리스트로 변경)
  List<String> _selectedWorkTypes = []; // 선택된 고용형태 목록

  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};

  // 지역 데이터
  final Map<String, List<String>> _locationData = {
    '강원도': [
      '강릉시',
      '춘천시',
      '철원군',
      '홍천군',
      '횡성군',
      '평창군',
      '원주시',
      '화천군',
      '양구군',
      '속초시',
      '인제군',
      '양양군',
      '동해시',
      '영월군',
      '태백시',
      '삼척시',
      '정선군'
    ],
    '경기도': [
      '고양시',
      '남양주시',
      '부천시',
      '성남시 (분당/판교)',
      '수원시',
      '시흥시',
      '안산시',
      '안양시',
      '용인시',
      '의정부시',
      '평택시',
      '하남시',
      '화성시',
      '구리시',
      '광명시',
      '군포시',
      '김포시',
      '과천시',
      '안성시',
      '양주시',
      '의왕시',
      '여주시',
      '오산시',
      '이천시',
      '파주시',
      '포천시',
      '광주시(경기)',
      '양평군',
      '가평군',
      '동두천시',
      '연천군'
    ],
    '경상남도': [
      '김해시',
      '진주시',
      '창원시',
      '통영시',
      '사천시',
      '거제시',
      '밀양시',
      '양산시',
      '의령군',
      '합천군',
      '함안군',
      '창녕군',
      '고성군',
      '남해군',
      '하동군',
      '산청군',
      '함양군',
      '거창군'
    ],
    '경상북도': [
      '경산시',
      '구미시',
      '포항시',
      '경주시',
      '김천시',
      '안동시',
      '영주시',
      '영천시',
      '상주시',
      '문경시',
      '의성군',
      '청송군',
      '영양군',
      '영덕군',
      '청도군',
      '고령군',
      '성주군',
      '칠곡군',
      '예천군',
      '봉화군',
      '울진군',
      '울릉군'
    ],
    '광주광역시': ['동구', '북구', '서구', '광산구', '남구'],
    '대구광역시': ['남구', '달서구', '수성구', '중구', '달성군', '북구', '동구', '서구'],
    '대전광역시': ['서구', '유성구', '중구', '동구', '대덕구'],
    '부산광역시': [
      '남구',
      '북구',
      '금정구',
      '해운대구',
      '동구',
      '동래구',
      '부산진구',
      '서구',
      '영도구',
      '연제구',
      '사상구',
      '사하구',
      '중구',
      '기장군'
    ],
    '서울특별시': [
      '강남구',
      '강동구',
      '강북구',
      '강서구',
      '관악구',
      '광진구',
      '구로구',
      '금천구',
      '노원구',
      '도봉구',
      '동대문구',
      '동작구',
      '마포구',
      '서대문구',
      '서초구',
      '성동구',
      '성북구',
      '송파구',
      '양천구',
      '영등포구',
      '용산구',
      '은평구',
      '종로구',
      '중구',
      '중랑구'
    ],
    '세종특별자치시': ['전체'],
    '울산광역시': ['남구', '중구', '동구', '북구', '울주군'],
    '인천광역시': ['남동구', '부평구', '계양구', '미추홀구', '동구', '서구', '강화군', '옹진군', '연수구'],
    '전라남도': [
      '목포시',
      '순천시',
      '여수시',
      '나주시',
      '광양시',
      '담양군',
      '곡성군',
      '구례군',
      '고흥군',
      '보성군',
      '화순군',
      '장흥군',
      '강진군',
      '해남군',
      '영암군',
      '무안군',
      '함평군',
      '영광군',
      '장성군',
      '완도군',
      '진도군',
      '신안군'
    ],
    '전라북도': [
      '전주시',
      '군산시',
      '익산시',
      '정읍시',
      '남원시',
      '김제시',
      '완주군',
      '진안군',
      '무주군',
      '장수군',
      '임실군',
      '순창군',
      '고창군',
      '부안군'
    ],
    '제주특별자치도': ['서귀포시', '제주시'],
    '충청남도': [
      '공주시',
      '보령시',
      '아산시',
      '서산시',
      '논산시',
      '계룡시',
      '당진시',
      '금산군',
      '부여군',
      '서천군',
      '청양군',
      '홍성군',
      '예산군',
      '태안군'
    ],
  };

  // 성별 옵션
  static final List<String> genderOptions = [
    '남성',
    '여성',
    '상관없어요',
  ];

  // 국적 옵션
  static final List<String> nationalityOptions = [
    '한국인',
    '중국인',
    '일본인',
    '미국인',
    '이외 국가',
  ];

  // 연령대 옵션
  static final List<String> ageOptions = [
    '10대',
    '20대',
    '30대',
    '40대',
    '50대',
    '60대',
    '상관없음',
  ];

  // 고용형태 옵션
  final List<String> _workTypeOptions = [
    '정규직',
    '계약직',
    '아르바이트',
    '인턴',
    '프리랜서',
  ];

  /// 데이터 저장 중인지 여부
  bool _isSaving = false;

  // 중복 저장 방지를 위한 원본 데이터 저장
  List<String> _originalAge = [];
  List<String> _originalGender = [];
  List<String> _originalNationality = [];
  List<String> _originalWorkTypes = [];

  // 데이터 변경 여부 확인
  bool get _hasDataChanged {
    if (!_listEquals(_selectedAge, _originalAge)) return true;
    if (!_listEquals(_selectedGender, _originalGender)) return true;
    if (!_listEquals(_selectedNationality, _originalNationality)) return true;
    if (!_listEquals(_selectedWorkTypes, _originalWorkTypes)) return true;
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

  // ✅ 현재 스텝에서 생략 가능 여부 (입력이 없을 때)
  bool get _canSkipCurrentStep {
    switch (stepIndex) {
      case 0:
        return _selectedGender.isEmpty;
      case 1:
        return _selectedNationality.isEmpty;
      case 2:
        return _selectedWorkTypes.isEmpty;
      case 3:
        return _selectedAge.isEmpty;
      default:
        return false;
    }
  }

  // ✅ 현재 스텝에 입력이 있는지 확인
  bool get _hasInputInCurrentStep {
    switch (stepIndex) {
      case 0:
        return _selectedGender.isNotEmpty;
      case 1:
        return _selectedNationality.isNotEmpty;
      case 2:
        return _selectedWorkTypes.isNotEmpty;
      case 3:
        return _selectedAge.isNotEmpty;
      default:
        return false;
    }
  }

  // ✅ 생략하기 팝업 표시
  void _showSkipPopup() {
    showMatchingScoreWarningPopup(
      context,
      message: "매칭 점수에 영향을 줄 수 있어요!\n그래도 건너뛸까요?",
      subMessage: "지원자 조건 정보는 추후 MY 페이지에 추가할 수 있습니다",
      onSkip: () {
        _executeSkip();
      },
    );
  }

  // ✅ 생략 실행 - 바로 다음 페이지(구인 조건)로 이동
  void _executeSkip() {
    _goToNextPage();
  }

  // ✅ 다음 페이지로 이동
  Future<void> _goToNextPage() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
    });

    await _saveJobData();

    if (!widget.isEditMode) {
      final prefs = await SharedPreferences.getInstance();
      final corpId = prefs.getString('corpId');
      if (corpId != null && corpId.isNotEmpty) {
        await prefs.setString('corp_career_input_progress_$corpId', 'corp_3_2');
      }
    }

    setState(() {
      _isSaving = false;
    });

    if (mounted) {
      if (widget.isEditMode) {
        Navigator.of(context).pop(true);
      } else {
        Navigator.of(context).push(_createCardRoute());
      }
    }
  }

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;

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
    if (widget.isEditMode && widget.existingData != null) {
      setData(widget.existingData!);
    } else {
      _loadDataFromDB(); // ✅ DB에서 데이터 복원
    }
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
              _selectedGender = List<String>.from(data['gender'] ?? []);
              // nationality는 문자열 그대로 저장되어 있음
              _selectedNationality =
                  List<String>.from(data['nationality'] ?? []);
              _selectedAge = List<String>.from(data['age'] ?? []);
              _selectedWorkTypes = List<String>.from(data['work_types'] ?? []);

              // 원본 데이터 저장 (중복 저장 방지용)
              _originalGender = List<String>.from(_selectedGender);
              _originalNationality = List<String>.from(_selectedNationality);
              _originalAge = List<String>.from(_selectedAge);
              _originalWorkTypes = List<String>.from(_selectedWorkTypes);
            });
          }
        }
      }
    } catch (e) {
      // DB 데이터 로드 실패 처리
    }
  }

  void setData(Map<String, dynamic> jobPref) {
    setState(() {
      _selectedAge = parseList(jobPref['age']);
      // 성별과 국적도 리스트로 처리
      if (jobPref['gender'] != null) {
        if (jobPref['gender'] is List) {
          _selectedGender = List<String>.from(jobPref['gender']);
        } else {
          final genderStr = jobPref['gender'].toString();
          _selectedGender = genderStr.isNotEmpty ? [genderStr] : [];
        }
      } else {
        _selectedGender = [];
      }

      // nationality는 문자열 그대로 저장
      _selectedNationality = parseList(jobPref['nationality']);

      // 고용형태
      _selectedWorkTypes = parseList(jobPref['work_types']);
    });
  }

  List<String> parseList(dynamic raw) {
    try {
      // JSON 문자열이면 디코드
      if (raw is String) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
          }
        } catch (_) {
          // 쉼표로만 나눈 일반 문자열로 처리 (빈 문자열 제거)
          return raw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        }
      }

      // 이미 List<String>이거나 List<dynamic>이 들어온 경우
      if (raw is List) {
        return raw
            .expand((item) {
              try {
                // 이중 인코딩된 항목 처리: '["정규직"]' 같은 것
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

  Future<void> _saveJobData() async {
    // 데이터가 변경되지 않았으면 저장 스킵
    if (!_hasDataChanged) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    /* 🎯 값이 있는 항목만 Map에 담기 */
    // 성별: 첫 번째 선택값만 전송 (기존 호환성 유지)
    final genderValue = _selectedGender.isNotEmpty ? _selectedGender.first : "";

    final jobData = {
      'corpId': corpId,
      'gender': genderValue.isEmpty ? null : genderValue,
      'nationality': _selectedNationality.isEmpty
          ? null
          : _selectedNationality.join(','), // 문자열 그대로 저장: "한국인,중국인"
      'age': _selectedAge.isEmpty ? null : _selectedAge.join(','),
      'work_types':
          _selectedWorkTypes.isEmpty ? null : _selectedWorkTypes.join(','),
    };

    try {
      final response = await http.post(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/corp_career_input3/saveWorkConditions'), // 실제 서버 주소
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(jobData),
      );

      if (response.statusCode == 200) {
        // 저장 성공 후 원본 데이터 업데이트
        _originalGender = List<String>.from(_selectedGender);
        _originalNationality = List<String>.from(_selectedNationality);
        _originalAge = List<String>.from(_selectedAge);
        _originalWorkTypes = List<String>.from(_selectedWorkTypes);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("근무 정보가 저장되었습니다.")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("저장에 실패했습니다.")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  // 체크박스 위젯 (애니메이션 포함) - 4_select_work_type.dart와 동일한 구조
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
        return _buildGenderStep();
      case 1:
        return _buildNationalityStep();
      case 2:
        return _buildWorkTypeStep();
      case 3:
        return _buildAgeStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // 스텝 0: 희망 지원자 성별 선택
  Widget _buildGenderStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '희망 지원자 성별을 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ...genderOptions.map((gender) {
          final isSelected = _selectedGender.contains(gender);
          return _buildCheckboxItem(
            label: gender,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedGender.remove(gender);
                } else {
                  // 단일 선택 (기존 선택 제거 후 새로 선택)
                  _selectedGender = [gender];
                }
              });
            },
          );
        }),
      ],
    );
  }

  // 스텝 1: 희망 지원자 국적 선택
  Widget _buildNationalityStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '희망 지원자 국적을 선택해주세요! (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ...nationalityOptions.map((nationality) {
          final isSelected = _selectedNationality.contains(nationality);
          return _buildCheckboxItem(
            label: nationality,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedNationality.remove(nationality);
                } else {
                  // 최대 3개까지 선택 가능
                  if (_selectedNationality.length < 3) {
                    _selectedNationality.add(nationality);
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
      ],
    );
  }

  // 스텝 2: 고용형태 선택
  Widget _buildWorkTypeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '고용형태를 선택해주세요! (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._workTypeOptions.map((workType) {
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
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('최대 3개까지 선택 가능합니다.')),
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

  // 스텝 3: 희망 지원자 연령대 선택
  Widget _buildAgeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '희망 지원자 연령대를 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ...ageOptions.map((age) {
          final isSelected = _selectedAge.contains(age);
          return _buildCheckboxItem(
            label: age,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedAge.remove(age);
                } else {
                  // 최대 4개까지 선택 가능
                  if (_selectedAge.length < 4) {
                    _selectedAge.add(age);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('최대 4개까지 선택 가능합니다.')),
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

  // 헤더 제목 가져오기
  String get _headerTitle {
    return '업체 기본 정보';
  }

  // 다음 버튼 활성화 여부 - 항상 true (생략 가능)
  bool get _isNextButtonEnabled {
    return true;
  }

  // 다음 스텝으로 이동
  void _nextStep() async {
    if (!_isNextButtonEnabled) return;

    // ✅ 각 단계에서 DB에 저장
    await _saveCurrentStepData();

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

      // gender
      if (_selectedGender.isNotEmpty) {
        payload['gender'] = _selectedGender.first;
      }
      // nationality (문자열 그대로 저장)
      if (_selectedNationality.isNotEmpty) {
        payload['nationality'] = _selectedNationality;
      }
      // work_types (고용형태)
      if (_selectedWorkTypes.isNotEmpty) {
        payload['work_types'] = _selectedWorkTypes;
      }
      // age
      if (_selectedAge.isNotEmpty) {
        payload['age'] = _selectedAge;
      }

      if (payload.length > 1) {
        final res = await http.post(
          Uri.parse(
              '${AppConfig.apiBaseUrl}/corp_career_input3/saveWorkConditions'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        );
      }

      // 저장 성공 후 원본 데이터 업데이트
      _originalGender = List<String>.from(_selectedGender);
      _originalNationality = List<String>.from(_selectedNationality);
      _originalWorkTypes = List<String>.from(_selectedWorkTypes);
      _originalAge = List<String>.from(_selectedAge);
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
      // 첫 번째 스텝이면 이전 페이지로 이동
      if (widget.isEditMode) {
        // 수정 모드면 프로필로 이동
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      } else {
        final prefs = await SharedPreferences.getInstance();
        final corpId = prefs.getString('corpId');
        if (corpId != null && corpId.isNotEmpty) {
          await prefs.setString('corp_career_input_progress_$corpId', 'corp_2');
        }

        if (mounted) {
          Navigator.of(context).pushReplacement(
            _createCardRoute(
              CorpCareerInputData(corpId: corpId ?? '', initialStep: 1),
            ),
          );
        }
      }
    }
  }

  Widget _buildBottomButton() {
    final isLastStep = stepIndex == 3;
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
    final double navHeight =
        dynamicTopPadding + 50.h; // dynamicTopPadding + title area

    // 하단 버튼 높이 계산 (SafeArea 포함)
    final double bottomButtonHeight =
        52.h + 32.r + media.viewPadding.bottom; // 버튼 높이 + padding + SafeArea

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
                            "지원자 조건을 입력해주세요!",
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
              title: _headerTitle,
              isScrolled: false, // 내부 그라데이션 비활성화 (별도 그라데이션 오버레이 사용)
              currentStep: 5,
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

/// 좌우 슬라이드 애니메이션이 포함된 라우트
Route _createCardRoute([Widget? page]) {
  return PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, animation, secondaryAnimation) =>
        page ?? const CorpCareerInputTarget2(), // 이동할 다음 페이지 (3_2)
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
