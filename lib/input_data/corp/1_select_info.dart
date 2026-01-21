// corp_career_input1.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '0_upload_shape.dart'; // 이전 페이지
import '2_select_future_and_mood.dart'; // 다음 페이지
import '../user/99_check_point.dart'; // ✅ 매칭 점수 경고 팝업
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class CorpCareerInput extends StatefulWidget {
  final String corpId; // ✅ corpId 필드 추가
  final bool isEditMode; // 수정 모드 여부
  final Map<String, dynamic>? existingData; // 기존 데이터

  const CorpCareerInput({
    Key? key,
    required this.corpId,
    this.isEditMode = false,
    this.existingData,
  }) : super(key: key);

  @override
  // State 클래스 이름을 public으로 변경
  CorpCareerInputState createState() => CorpCareerInputState();
}

class CorpCareerInputState extends State<CorpCareerInput>
    with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex = 0; // 0: 직원수, 1: 매출, 2: 업종, 3: 사내복지, 4: 정기 휴무일

  String selectedemployee = "";
  String selectedsales = "";
  List<String> selectedCategories = []; // 업종 (최대 3개)
  List<String> selectedWorkBenefits = []; // 사내복지 (모든 카테고리 통합)
  List<String> selectedWorkHolidays = []; // 정기 휴무일

  bool _isSaving = false;
  final int groupLimit = 2;

  List<Map<String, String?>> CorpData = [];

  // 중복 저장 방지를 위한 원본 데이터 저장
  String _originalEmployee = "";
  String _originalSales = "";
  List<String> _originalCategories = [];
  List<String> _originalWorkBenefits = [];
  List<String> _originalWorkHolidays = [];

  // 데이터 변경 여부 확인
  bool get _hasDataChanged {
    if (selectedemployee != _originalEmployee) return true;
    if (selectedsales != _originalSales) return true;
    if (!_listEquals(selectedCategories, _originalCategories)) return true;
    if (!_listEquals(selectedWorkBenefits, _originalWorkBenefits)) return true;
    if (!_listEquals(selectedWorkHolidays, _originalWorkHolidays)) return true;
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

  // 직원 수 옵션
  final List<String> _employeeOptions = [
    '10명 미만',
    '10명 이상',
    '30명 이상',
    '50명 이상',
    '100명 이상',
    '300명 이상',
    '500명 이상',
  ];

  // 매출액 옵션
  final List<String> _salesOptions = [
    '10억 미만',
    '10억 이상',
    '30억 이상',
    '50억 이상',
  ];

  // 업종 옵션 (최대 3개 선택)
  final List<String> _categoryOptions = [
    "농업·임업 및 어업",
    "광업",
    "제조업",
    "전기·가스·증기 및 공기조절 공급업",
    "수도·하수·폐기물 처리·원료 재생업",
    "건설업",
    "도매 및 소매업",
    "운수 및 창고업",
    "숙박 및 음식점업",
    "정보통신업",
    "금융 및 보험업",
    "부동산업",
    "전문·과학 및 기술 서비스업",
    "사업시설관리·사업지원 및 임대 서비스업",
    "공공행정·국방 및 사회보장 행정",
    "교육 서비스업",
    "보건업 및 사회복지 서비스업",
    "예술·스포츠 및 여가관련 서비스업",
    "협회 및 단체, 수리 및 기타 개인 서비스업",
    "가구 내 고용활동 및 달리 분류되지 않은 자가소비 생산활동",
    "국제 및 외국기관"
  ];

  // 휴무일 옵션 (6_select_target_type.dart에서 가져옴)
  final List<String> _holidayOptions = [
    "주 5일 근무(토·일 휴무)",
    "격주 토요일 휴무",
    "월 2회 토요일 휴무",
    "주 6일 근무(일요일 휴무)",
    "탄력근무 / 스케줄근무",
    "교대근무(2교대 / 3교대)",
    "시차 출퇴근제",
    "기타(회사 내규에 따름)",
  ];

  // 복지 카테고리별 옵션 (6_select_target_type.dart에서 가져옴, 모든 카테고리 통합)
  final Map<String, List<String>> _benefitCategories = {
    "급여, 성과": [
      "인센티브제",
      "성과급",
      "연봉 인상제",
      "명절 상여금",
      "장기근속 포상",
      "연말 보너스",
      "우수사원 포상",
      "직무능력급",
      "스톡옵션"
    ],
    "근무 환경": ["휴게공간/카페테리아", "자율복장", "사내식당/구내식당", "휴게실/수면실", "4대 보험"],
    "휴가, 정기 휴일": [
      "리프레시 휴가",
      "생일 휴가",
      "경조사 휴가",
      "출산/육아 휴가",
      "가족돌봄 휴가",
      "장기근속 휴가"
    ],
    "생활, 복지": [
      "기숙사 제공",
      "사택 지원",
      "주거 보조금",
      "교통비 지원",
      "자녀 학자금 지원",
      "통신비 지원",
      "식대·간식",
      "차량유지비 지원",
      "건강검진",
      "의료비 지원"
    ],
    "교육, 성장": [
      "직무 교육비 지원",
      "도서비 지원",
      "자격증 취득 지원",
      "외국어 교육",
      "멘토링 제도",
      "사내 세미나",
      "컨퍼런스 참가비 지원",
      "교육휴가",
      "리더십 교육",
      "교육·도서비"
    ],
    "문화, 행사": [
      "사내 동호회",
      "생일 파티",
      "명절 선물",
      "가족 초청 행사",
      "사내 행사(송년회, 창립기념일 등)",
      "문화생활 지원",
      "영화 관람 지원"
    ],
    "복지 포인트": [
      "복지 포인트",
      "자율 복지비",
      "사내몰 포인트",
      "선물카드 제공",
      "복지포인트로 문화/여가 사용",
      "연 1회 포상 포인트 지급"
    ]
  };

  // 모든 복지 옵션을 하나의 리스트로 통합
  List<String> get _allBenefitOptions {
    return _benefitCategories.values.expand((list) => list).toList();
  }

  void setData(Map<String, dynamic> jobPref) {
    setState(() {
      String rawDate = jobPref['employee']?.toString() ?? "";
      selectedemployee =
          rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
      selectedsales = jobPref['sales']?.toString() ?? "";
      selectedCategories = parseList(jobPref['category']);
      selectedWorkBenefits = parseList(jobPref['work_benefits']);
      selectedWorkHolidays = parseList(jobPref['work_holidays']);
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
    final jobData = {
      'corpId': corpId,
      'employee': selectedemployee, // ex) "10명 이상"
      'sales': selectedsales, // ex) "30억 이상"
    };

    // 업종은 쉼표로 구분된 문자열로 저장
    if (selectedCategories.isNotEmpty) {
      jobData['category'] = selectedCategories.join(',');
    }

    try {
      // 1. corp_information 저장
      final response1 = await http.post(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/corp_career_input1/saveCorpInformation'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(jobData),
      );

      if (response1.statusCode == 200) {
        // 업체 정보 저장 성공
      }

      // 2. work_benefits와 work_holidays를 corp_target에 저장
      final Map<String, dynamic> workConditionsData = {
        'corpId': corpId,
      };
      if (selectedWorkBenefits.isNotEmpty) {
        workConditionsData['work_benefits'] = selectedWorkBenefits;
      }
      if (selectedWorkHolidays.isNotEmpty) {
        workConditionsData['work_holidays'] = selectedWorkHolidays;
      }

      if (selectedWorkBenefits.isNotEmpty || selectedWorkHolidays.isNotEmpty) {
        final response2 = await http.post(
          Uri.parse(
              '${AppConfig.apiBaseUrl}/corp_career_input3/saveWorkConditions'),
          headers: {
            'Content-Type': 'application/json',
          },
          body: jsonEncode(workConditionsData),
        );

        if (response2.statusCode == 200) {
          // 근무 조건 저장 성공
        }
      }

      // 저장 성공 후 원본 데이터 업데이트
      _originalEmployee = selectedemployee;
      _originalSales = selectedsales;
      _originalCategories = List<String>.from(selectedCategories);
      _originalWorkBenefits = List<String>.from(selectedWorkBenefits);
      _originalWorkHolidays = List<String>.from(selectedWorkHolidays);

      if (response1.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("업체 정보가 저장되었습니다.")),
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

  @override
  void initState() {
    super.initState();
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
              selectedemployee = data['employee'] ?? "";
              selectedsales = data['sales'] ?? "";
              // category는 쉼표로 구분된 문자열로 저장되어 있음 (빈 문자열 제거)
              String categoryStr = data['category'] ?? "";
              selectedCategories = categoryStr.isNotEmpty
                  ? categoryStr.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList()
                  : [];
              selectedWorkBenefits =
                  List<String>.from(data['work_benefits'] ?? []);
              selectedWorkHolidays =
                  List<String>.from(data['work_holidays'] ?? []);

              // 원본 데이터 저장 (중복 저장 방지용)
              _originalEmployee = selectedemployee;
              _originalSales = selectedsales;
              _originalCategories = List<String>.from(selectedCategories);
              _originalWorkBenefits = List<String>.from(selectedWorkBenefits);
              _originalWorkHolidays = List<String>.from(selectedWorkHolidays);
            });
          }
        }
      }
    } catch (e) {
      // DB 데이터 로드 실패 처리
    }
  }

  Future<void> saveJobData() async {
    await _saveJobData();
  }

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildEmployeeStep();
      case 1:
        return _buildSalesStep();
      case 2:
        return _buildCategoryStep();
      case 3:
        return _buildWorkBenefitsStep();
      case 4:
        return _buildWorkHolidaysStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // 스텝 0: 직원 수 선택
  Widget _buildEmployeeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '회사 직원 수를 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._employeeOptions.map((employee) {
          final isSelected = selectedemployee == employee;
          return _buildCheckboxItem(
            label: employee,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                selectedemployee = isSelected ? "" : employee;
              });
            },
          );
        }),
      ],
    );
  }

  // 스텝 1: 매출액 선택
  Widget _buildSalesStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '회사 매출액을 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._salesOptions.map((sales) {
          final isSelected = selectedsales == sales;
          return _buildCheckboxItem(
            label: sales,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                selectedsales = isSelected ? "" : sales;
              });
            },
          );
        }),
      ],
    );
  }

  // 스텝 2: 업종 선택
  Widget _buildCategoryStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '[필수]업체의 업종을 선택해주세요! (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._categoryOptions.map((category) {
          final isSelected = selectedCategories.contains(category);
          return _buildCheckboxItem(
            label: category,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  selectedCategories.remove(category);
                } else {
                  // 최대 3개까지만 선택 가능
                  if (selectedCategories.length < 3) {
                    selectedCategories.add(category);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("최대 3개까지 선택 가능합니다.")),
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

  // 스텝 3: 사내복지 선택
  Widget _buildWorkBenefitsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '사내복지를 선택해주세요! (제한없음)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._allBenefitOptions.map((benefit) {
          final isSelected = selectedWorkBenefits.contains(benefit);
          return _buildCheckboxItem(
            label: benefit,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  selectedWorkBenefits.remove(benefit);
                } else {
                  selectedWorkBenefits.add(benefit);
                }
              });
            },
          );
        }),
      ],
    );
  }

  // 스텝 4: 정기 휴무일 선택
  Widget _buildWorkHolidaysStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '정기 휴무일을 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._holidayOptions.map((holiday) {
          final isSelected = selectedWorkHolidays.contains(holiday);
          return _buildCheckboxItem(
            label: holiday,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  selectedWorkHolidays.remove(holiday);
                } else {
                  selectedWorkHolidays.add(holiday);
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
        return true; // ✅ 직원수는 생략 가능
      case 1:
        return true; // ✅ 매출은 생략 가능
      case 2:
        return selectedCategories.isNotEmpty; // ✅ 업종은 필수 선택
      case 3:
        return true; // 사내복지는 선택사항
      case 4:
        return true; // 정기 휴무일은 선택사항
      default:
        return false;
    }
  }

  // ✅ 현재 스텝에서 생략 가능한지 여부
  bool get _canSkipCurrentStep {
    switch (stepIndex) {
      case 0:
        return selectedemployee.isEmpty; // 직원수 미선택 시 생략 가능
      case 1:
        return selectedsales.isEmpty; // 매출 미선택 시 생략 가능
      case 2:
        return false; // ✅ 업종은 필수 - 생략 불가
      case 3:
        return selectedWorkBenefits.isEmpty; // 사내복지 미선택 시 생략 가능
      case 4:
        return selectedWorkHolidays.isEmpty; // 정기 휴무일 미선택 시 생략 가능
      default:
        return false;
    }
  }

  // ✅ 현재 스텝에 입력값이 있는지 여부
  bool get _hasInputInCurrentStep {
    switch (stepIndex) {
      case 0:
        return selectedemployee.isNotEmpty;
      case 1:
        return selectedsales.isNotEmpty;
      case 2:
        return selectedCategories.isNotEmpty;
      case 3:
        return selectedWorkBenefits.isNotEmpty;
      case 4:
        return selectedWorkHolidays.isNotEmpty;
      default:
        return false;
    }
  }

  // ✅ 생략하기 클릭 시 팝업 표시
  void _showSkipPopup() {
    showMatchingScoreWarningPopup(
      context,
      message: "매칭 점수에 영향을 줄 수 있어요!\n그래도 건너뛸까요?",
      subMessage: "업체정보는 추후 MY 페이지에 추가할 수 있습니다",
      onSkip: () {
        _executeSkip();
      },
    );
  }

  // ✅ 생략 실행
  void _executeSkip() async {
    // ✅ 사내복지(3) 또는 정기휴무일(4)에서 생략 시 다음 페이지로 이동
    if (stepIndex >= 3) {
      final prefs = await SharedPreferences.getInstance();
      final corpId = prefs.getString('corpId');
      if (corpId != null && corpId.isNotEmpty) {
        await prefs.setString('corp_career_input_progress_$corpId', 'corp_2');
      }
      if (mounted) {
        Navigator.of(context).push(_createCardRoute());
      }
    } else {
      // 다음 스텝으로 이동
      setState(() {
        // ✅ 직원수(0) 또는 매출(1)에서 생략 시 업종(2)으로 바로 이동
        if (stepIndex == 0 || stepIndex == 1) {
          stepIndex = 2;
        } else {
          stepIndex++;
        }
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

  // 다음 스텝으로 이동
  void _nextStep() async {
    // ✅ 각 단계에서 DB에 저장
    await _saveCurrentStepData();

    if (stepIndex < 4) {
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
      // corp_information 저장 (employee, sales, category)
      final Map<String, dynamic> infoData = {'corpId': corpId};
      if (selectedemployee.isNotEmpty) infoData['employee'] = selectedemployee;
      if (selectedsales.isNotEmpty) infoData['sales'] = selectedsales;
      if (selectedCategories.isNotEmpty)
        infoData['category'] = selectedCategories.join(',');

      if (infoData.length > 1) {
        final res1 = await http.post(
          Uri.parse(
              '${AppConfig.apiBaseUrl}/corp_career_input1/saveCorpInformation'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(infoData),
        );
      }

      // corp_target 저장 (work_benefits, work_holidays)
      final Map<String, dynamic> targetData = {'corpId': corpId};
      if (selectedWorkBenefits.isNotEmpty)
        targetData['work_benefits'] = selectedWorkBenefits;
      if (selectedWorkHolidays.isNotEmpty)
        targetData['work_holidays'] = selectedWorkHolidays;

      if (targetData.length > 1) {
        final res2 = await http.post(
          Uri.parse(
              '${AppConfig.apiBaseUrl}/corp_career_input3/saveWorkConditions'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(targetData),
        );
      }

      // 저장 성공 후 원본 데이터 업데이트
      _originalEmployee = selectedemployee;
      _originalSales = selectedsales;
      _originalCategories = List<String>.from(selectedCategories);
      _originalWorkBenefits = List<String>.from(selectedWorkBenefits);
      _originalWorkHolidays = List<String>.from(selectedWorkHolidays);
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
      // 첫 번째 스텝에서 뒤로 버튼을 누르면
      if (widget.isEditMode) {
        // 수정 모드면 프로필로 이동
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      } else {
        // 일반 모드면 이전 페이지로 이동
        final prefs = await SharedPreferences.getInstance();
        final corpId = prefs.getString('corpId');
        if (corpId != null && corpId.isNotEmpty) {
          await prefs.setString('corp_career_input_progress_$corpId', 'corp_0');
        }

        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => CorpCareerImage(corpId: corpId ?? ''),
            ),
          );
        }
      }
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

  Widget _buildBottomButton() {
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
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // ✅ 말풍선 (생략 가능할 때만 표시)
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
                                  horizontal: 12.w, vertical: 6.h),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8.r),
                                border:
                                    Border.all(color: Colors.black, width: 1),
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
                              painter: BubbleTailPainter(
                                  fillColor: Colors.white,
                                  strokeColor: Colors.black),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // 다음/생략하기 버튼
                  SizedBox(
                    width: double.infinity,
                    height: 52.h,
                    child: ElevatedButton(
                      onPressed: _isSaving || !_isNextButtonEnabled
                          ? null
                          : (stepIndex == 4
                              ? () async {
                                  if (_isSaving) return;
                                  setState(() {
                                    _isSaving = true;
                                  });

                                  await _saveJobData();

                                  setState(() {
                                    _isSaving = false;
                                  });

                                  if (mounted) {
                                    if (widget.isEditMode) {
                                      // 수정 모드면 프로필로 이동
                                      Navigator.of(context).pop(true);
                                    } else {
                                      // 일반 모드면 다음 페이지로 이동
                                      // ✅ 경력 입력 진행 상태 저장
                                      final prefs =
                                          await SharedPreferences.getInstance();
                                      final corpId = prefs.getString('corpId');
                                      if (corpId != null && corpId.isNotEmpty) {
                                        await prefs.setString(
                                            'corp_career_input_progress_$corpId',
                                            'corp_2');
                                      }

                                      Navigator.of(context)
                                          .push(_createCardRoute());
                                    }
                                  }
                                }
                              // ✅ 생략 가능하면 팝업 표시, 아니면 다음 스텝
                              : (_canSkipCurrentStep
                                  ? _showSkipPopup
                                  : _nextStep)),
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
                              stepIndex == 4
                                  ? (_hasInputInCurrentStep ? "저장" : "생략하기")
                                  : (_hasInputInCurrentStep ? "다음" : "생략하기"),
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
                            "업체 정보를 입력해주세요!",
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
              currentStep: 2,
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
  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const CorpCareerInputKeyWordIntro(), // 이동할 다음 페이지 (corp_2)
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
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.strokeColor != strokeColor;
  }
}
