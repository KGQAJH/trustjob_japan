import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '5_select_job_opening_info.dart'; // 이전 페이지
import '7_select_target_personality.dart'; // 다음 페이지
import '../user/99_check_point.dart'; // ✅ 매칭 점수 경고 팝업
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:table_calendar/table_calendar.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class CorpCareerInputKeyWord3 extends StatefulWidget {
  final bool isEditMode; // 수정 모드 여부
  final Map<String, dynamic>? existingData; // 기존 데이터

  const CorpCareerInputKeyWord3({
    Key? key,
    this.isEditMode = false,
    this.existingData,
  }) : super(key: key);

  @override
  CorpCareerInputKeyWord3State createState() => CorpCareerInputKeyWord3State();
}

class CorpCareerInputKeyWord3State extends State<CorpCareerInputKeyWord3>
    with TickerProviderStateMixin {
  // 스텝 관리 (0-4, 총 5개 스텝)
  int stepIndex = 0;

  // 각 섹션별 선택 상태
  List<String> worklocations = []; // 근무 형태 (단일 선택)
  List<String> work_days = []; // 근무 일자 (최대 5개)
  DateTime? _selectedWorkDate; // 출근 가능 날짜
  List<String> work_times = []; // 간주 근로 스케쥴 (단일 선택)
  List<String> jobExperiences = []; // 지원자 경험 (다중 선택)

  bool _isSaving = false;

  // 중복 저장 방지를 위한 원본 데이터 저장
  List<String> _originalWorklocations = [];
  List<String> _originalWorkDays = [];
  DateTime? _originalWorkDate;
  List<String> _originalWorkTimes = [];
  List<String> _originalJobExperiences = [];

  // 데이터 변경 여부 확인
  bool get _hasDataChanged {
    if (!_listEquals(worklocations, _originalWorklocations)) return true;
    if (!_listEquals(work_days, _originalWorkDays)) return true;
    if (_selectedWorkDate != _originalWorkDate) return true;
    if (!_listEquals(work_times, _originalWorkTimes)) return true;
    if (!_listEquals(jobExperiences, _originalJobExperiences)) return true;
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

  // ✅ 현재 스텝에서 생략 가능 여부 (스텝 0~3만 생략 가능, 스텝 4는 필수)
  bool get _canSkipCurrentStep {
    switch (stepIndex) {
      case 0:
        return worklocations.isEmpty;
      case 1:
        return work_days.isEmpty;
      case 2:
        return _selectedWorkDate == null;
      case 3:
        return work_times.isEmpty;
      case 4:
        return false; // 지원자 경험은 필수 입력 (생략 불가)
      default:
        return false;
    }
  }

  // ✅ 현재 스텝에 입력이 있는지 확인
  bool get _hasInputInCurrentStep {
    switch (stepIndex) {
      case 0:
        return worklocations.isNotEmpty;
      case 1:
        return work_days.isNotEmpty;
      case 2:
        return _selectedWorkDate != null;
      case 3:
        return work_times.isNotEmpty;
      case 4:
        return jobExperiences.isNotEmpty;
      default:
        return false;
    }
  }

  // ✅ 생략하기 팝업 표시
  void _showSkipPopup() {
    showMatchingScoreWarningPopup(
      context,
      message: "매칭 점수에 영향을 줄 수 있어요!\n그래도 건너뛸까요?",
      subMessage: "회사 근무 형태 조건 정보는 추후 MY 페이지에 추가할 수 있습니다",
      onSkip: () {
        _executeSkip();
      },
    );
  }

  // ✅ 생략 실행 - 지원자 경험 스텝(4)으로 바로 이동
  void _executeSkip() {
    setState(() {
      stepIndex = 4; // 지원자 경험 스텝으로 바로 이동
    });

    if (_verticalScrollController.hasClients) {
      _verticalScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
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
        await prefs.setString('corp_career_input_progress_$corpId', 'corp_4_3');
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

  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};

  // 근무 형태 옵션
  final List<String> _locationOptions = ['본사', '지방 사업장', '재택 근무', '하이브리드'];

  // 근무 일자 옵션
  final List<String> _workDayOptions = [
    '주 5일 (월~금)',
    '주 6일 (월~토)',
    '격주 토요일 근무',
    '주말 근무 (토/일 포함)',
    '탄력근무제',
    '시차출퇴근제',
    '시간선택제 (파트타임)',
    '교대근무 (2교대/3교대)',
    '야간근무',
    '야간/주간 교대근무',
    '재택근무',
    '현장근무 (상주)',
    '외근 (출장/파견)',
    '단기근무 (1개월 이하)',
    '프로젝트 단위 근무',
    '상시근무 (24시간 운영)',
    '자율근무제',
    '기타 (회사 내규에 따름)'
  ];

  // 근무 스케쥴 옵션
  final List<String> _workTimeOptions = [
    '08:00~17:00',
    '09:00~18:00',
    '10:00~19:00',
    '시차 출퇴근',
    '2교대',
    '3교대'
  ];

  // 지원자 경험 옵션
  final List<String> _jobExperienceOptions = [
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

  // 스텝별 제목
  final List<String> _stepTitles = [
    '근무 형태를 선택해주세요!',
    '근무 일자를 선택해주세요! (최대 5개)',
    '출근 가능 날짜를 선택해주세요!',
    '간주 근로 스케쥴을 선택해주세요!',
    '[필수]지원자의 경험을 선택해주세요! (최대 5개)',
  ];

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      worklocations = parseList(keywordData['work_location']);
      work_days = parseList(keywordData['work_days']);
      if (keywordData['date'] != null &&
          keywordData['date'].toString().isNotEmpty) {
        try {
          final dateStr = keywordData['date'].toString();
          _selectedWorkDate = dateStr.length >= 10
              ? DateTime.parse(dateStr.substring(0, 10))
              : DateTime.parse(dateStr);
        } catch (e) {
          _selectedWorkDate = null;
        }
      }
      work_times = parseList(keywordData['work_times']);
      jobExperiences = parseList(keywordData['job_experience']);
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

  /// 서버로 데이터 전송
  Future<void> _saveJobData() async {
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

    final Map<String, dynamic> jobData = {
      'corpId': corpId,
    };
    if (worklocations.isNotEmpty) {
      jobData['work_location'] = worklocations.toList();
    }
    if (work_days.isNotEmpty) {
      jobData['work_days'] = work_days.toList();
    }
    if (_selectedWorkDate != null) {
      jobData['date'] =
          "${_selectedWorkDate!.year}-${_selectedWorkDate!.month.toString().padLeft(2, '0')}-${_selectedWorkDate!.day.toString().padLeft(2, '0')}";
    }
    if (work_times.isNotEmpty) {
      jobData['work_times'] = work_times.toList();
    }
    if (jobExperiences.isNotEmpty) {
      jobData['job_experience'] = jobExperiences.join(',');
    }

    try {
      final response = await http.post(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/corp_career_input3/saveWorkConditions'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(jobData),
      );

      if (response.statusCode == 200) {
        print("키워드 정보 저장 성공!");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );

        // 저장 성공 후 원본 데이터 업데이트
        _originalWorklocations = List<String>.from(worklocations);
        _originalWorkDays = List<String>.from(work_days);
        _originalWorkDate = _selectedWorkDate;
        _originalWorkTimes = List<String>.from(work_times);
        _originalJobExperiences = List<String>.from(jobExperiences);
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

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);

    // 수정 모드면 기존 데이터 로드, 아니면 DB에서 복원
    if (widget.isEditMode && widget.existingData != null) {
      setData(widget.existingData!);
    } else {
      _loadDataFromDB();
    }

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
              worklocations = parseList(data['work_location']);
              work_days = parseList(data['work_days']);
              if (data['date'] != null && data['date'].toString().isNotEmpty) {
                try {
                  final dateStr = data['date'].toString();
                  _selectedWorkDate = dateStr.length >= 10
                      ? DateTime.parse(dateStr.substring(0, 10))
                      : DateTime.parse(dateStr);
                } catch (e) {
                  _selectedWorkDate = null;
                }
              }
              work_times = parseList(data['work_times']);
              jobExperiences = parseList(data['job_experience']);

              // 원본 데이터 저장 (중복 저장 방지용)
              _originalWorklocations = List<String>.from(worklocations);
              _originalWorkDays = List<String>.from(work_days);
              _originalWorkDate = _selectedWorkDate;
              _originalWorkTimes = List<String>.from(work_times);
              _originalJobExperiences = List<String>.from(jobExperiences);
            });
          }
        }
      }
    } catch (e) {}
  }

  Future<void> saveJobData() async {
    await _saveJobData();
  }

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildLocationStep(); // 근무 형태
      case 1:
        return _buildWorkDayStep(); // 근무 일자
      case 2:
        return _buildWorkDateStep(); // 출근 가능 날짜
      case 3:
        return _buildWorkTimeStep(); // 간주 근로 스케쥴
      case 4:
        return _buildJobExperienceStep(); // 지원자 경험
      default:
        return const SizedBox.shrink();
    }
  }

  // 출근 가능 날짜 선택 (캘린더)
  Widget _buildWorkDateStep() {
    final firstDay = DateTime.now(); // 오늘부터 시작 (과거 선택 불가)
    final lastDay = DateTime.now().add(const Duration(days: 365));
    final currentDate = _selectedWorkDate ?? DateTime.now();

    final safeFocusedDay = currentDate.isBefore(firstDay)
        ? firstDay
        : (currentDate.isAfter(lastDay) ? lastDay : currentDate);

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
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: Icon(Icons.chevron_left, color: Colors.black),
                onPressed: () {
                  final prevMonth =
                      DateTime(currentDate.year, currentDate.month - 1);
                  if (prevMonth.isAfter(firstDay) ||
                      isSameDay(prevMonth, firstDay)) {
                    setState(() {
                      _selectedWorkDate = prevMonth;
                    });
                  }
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () => _showYearPicker(),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      child: Text(
                        '${currentDate.year}년',
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showMonthPicker(),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      child: Text(
                        '${currentDate.month}월',
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: Icon(Icons.chevron_right, color: Colors.black),
                onPressed: () {
                  final nextMonth =
                      DateTime(currentDate.year, currentDate.month + 1);
                  if (nextMonth.isBefore(lastDay) ||
                      isSameDay(nextMonth, lastDay)) {
                    setState(() {
                      _selectedWorkDate = nextMonth;
                    });
                  }
                },
              ),
            ],
          ),
        ),
        TableCalendar(
          locale: 'ko_KR',
          firstDay: firstDay,
          lastDay: lastDay,
          focusedDay: safeFocusedDay,
          selectedDayPredicate: (day) =>
              _selectedWorkDate != null && isSameDay(_selectedWorkDate!, day),
          calendarFormat: CalendarFormat.month,
          enabledDayPredicate: (day) {
            // 과거 날짜는 선택 불가
            return !day
                .isBefore(DateTime.now().subtract(const Duration(days: 1)));
          },
          onDaySelected: (selected, focused) {
            // 과거 날짜는 선택 불가
            if (selected
                .isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
              return;
            }
            setState(() {
              _selectedWorkDate = selected;
            });
          },
          onPageChanged: (focused) {
            setState(() {
              _selectedWorkDate = focused;
            });
          },
          headerStyle: HeaderStyle(
            formatButtonVisible: false,
            titleCentered: false,
            leftChevronVisible: false,
            rightChevronVisible: false,
            titleTextStyle: TextStyle(
              fontSize: 0.sp,
              fontWeight: FontWeight.w600,
              fontFamily: 'NotoSansKR',
            ),
          ),
          daysOfWeekVisible: false,
          calendarStyle: CalendarStyle(
            outsideDaysVisible: false,
            weekendTextStyle: TextStyle(
              color: Colors.red[400],
              fontSize: 16.sp,
              fontFamily: 'NotoSansKR',
            ),
            defaultTextStyle: TextStyle(
              fontSize: 16.sp,
              fontFamily: 'NotoSansKR',
            ),
            selectedDecoration: BoxDecoration(
              color: Colors.black,
              shape: BoxShape.circle,
            ),
            todayDecoration: BoxDecoration(
              color: Colors.grey.shade300,
              shape: BoxShape.circle,
            ),
            disabledTextStyle: TextStyle(
              color: Colors.grey.shade300,
              fontSize: 16.sp,
              fontFamily: 'NotoSansKR',
            ),
          ),
        ),
      ],
    );
  }

  bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<void> _showYearPicker() async {
    final now = DateTime.now();
    final selectedYear = await showDialog<int>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('년도 선택'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: 5,
              itemBuilder: (context, index) {
                final year = now.year + index;
                return ListTile(
                  title: Text('$year년'),
                  onTap: () => Navigator.pop(context, year),
                );
              },
            ),
          ),
        );
      },
    );

    if (selectedYear != null && _selectedWorkDate != null) {
      setState(() {
        _selectedWorkDate = DateTime(
            selectedYear, _selectedWorkDate!.month, _selectedWorkDate!.day);
      });
    }
  }

  Future<void> _showMonthPicker() async {
    final selectedMonth = await showDialog<int>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('월 선택'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: 12,
              itemBuilder: (context, index) {
                final month = index + 1;
                return ListTile(
                  title: Text('$month월'),
                  onTap: () => Navigator.pop(context, month),
                );
              },
            ),
          ),
        );
      },
    );

    if (selectedMonth != null && _selectedWorkDate != null) {
      setState(() {
        _selectedWorkDate = DateTime(
            _selectedWorkDate!.year, selectedMonth, _selectedWorkDate!.day);
      });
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

  // 스텝 0: 근무 형태
  Widget _buildLocationStep() {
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
        ..._locationOptions.map((location) {
          final isSelected = worklocations.contains(location);
          return _buildCheckboxItem(
            label: location,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  worklocations.clear();
                } else {
                  worklocations = [location]; // 단일 선택
                }
              });
            },
          );
        }),
      ],
    );
  }

  // 스텝 1: 근무 일자
  Widget _buildWorkDayStep() {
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
        ..._workDayOptions.map((workDay) {
          final isSelected = work_days.contains(workDay);
          return _buildCheckboxItem(
            label: workDay,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  work_days.remove(workDay);
                } else {
                  if (work_days.length < 5) {
                    work_days.add(workDay);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('최대 5개까지 선택 가능합니다.')),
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

  // 스텝 3: 간주 근로 스케쥴
  Widget _buildWorkTimeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _stepTitles[3],
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._workTimeOptions.map((workTime) {
          final isSelected = work_times.contains(workTime);
          return _buildCheckboxItem(
            label: workTime,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  work_times.clear();
                } else {
                  work_times = [workTime]; // 단일 선택
                }
              });
            },
          );
        }),
      ],
    );
  }

  // 스텝 4: 지원자 경험
  Widget _buildJobExperienceStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _stepTitles[4],
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._jobExperienceOptions.map((experience) {
          final isSelected = jobExperiences.contains(experience);
          return _buildCheckboxItem(
            label: experience,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  jobExperiences.remove(experience);
                } else {
                  // ✅ 최대 5개까지만 선택 가능
                  if (jobExperiences.length < 5) {
                    jobExperiences.add(experience);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("최대 5개까지 선택 가능합니다.")),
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

  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        return true; // 근무 지역 - 생략 가능
      case 1:
        return true; // 근무 요일 - 생략 가능
      case 2:
        return true; // 근무 시작일 - 생략 가능
      case 3:
        return true; // 근무 시간 - 생략 가능
      case 4:
        return jobExperiences.isNotEmpty; // ✅ 지원자 경험 - 필수 선택
      default:
        return false;
    }
  }

  // 다음 스텝으로 이동
  void _nextStep() async {
    if (!_isNextButtonEnabled) return;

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
      final Map<String, dynamic> payload = {'corpId': corpId};

      // work_location (근무지)
      if (worklocations.isNotEmpty) {
        payload['work_location'] = worklocations;
      }
      // work_days (근무일)
      if (work_days.isNotEmpty) {
        payload['work_days'] = work_days;
      }
      // date (출근 가능 날짜)
      if (_selectedWorkDate != null) {
        payload['date'] = _selectedWorkDate;
      }
      // work_times (근무 시간)
      if (work_times.isNotEmpty) {
        payload['work_times'] = work_times;
      }
      // job_experience (지원자 경험)
      if (jobExperiences.isNotEmpty) {
        payload['job_experience'] = jobExperiences.join(',');
      }

      if (payload.length > 1) {
        final res = await http.post(
          Uri.parse(
              '${AppConfig.apiBaseUrl}/corp_career_input3/saveWorkConditions'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        );

        // 저장 성공 후 원본 데이터 업데이트
        if (res.statusCode == 200) {
          _originalWorklocations = List<String>.from(worklocations);
          _originalWorkDays = List<String>.from(work_days);
          _originalWorkDate = _selectedWorkDate;
          _originalWorkTimes = List<String>.from(work_times);
          _originalJobExperiences = List<String>.from(jobExperiences);
        }
      }
    } catch (e) {}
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
              'corp_career_input_progress_$corpId', 'corp_4_2');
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
  }

  // 하단 버튼
  Widget _buildBottomButton() {
    final isLastStep = stepIndex == 4;
    final showSkipBubble = _canSkipCurrentStep;
    final buttonText =
        _canSkipCurrentStep ? "생략하기" : (isLastStep ? "저장" : "다음");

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
                            "지원자 직책·근무지·근무일자·시간·복지 정보",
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
              currentStep: 7,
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

  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const CorpCareerInputKeyWord(),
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
