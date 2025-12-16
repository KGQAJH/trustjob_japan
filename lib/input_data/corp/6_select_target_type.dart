import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '5_select_job_opening_info.dart'; // ??전 ??이지
import '7_select_target_personality.dart'; // ??음 ??이지
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ?? Lottie ??니메이??
import 'package:table_calendar/table_calendar.dart';
import 'package:trustjob/config/app_config.dart'; // ????경 ??정 import

class CorpCareerInputKeyWord3 extends StatefulWidget {
  final bool isEditMode; // ??정 모드 ????
  final Map<String, dynamic>? existingData; // 기존 ??이??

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
  // ??텝 관??(0-4, ??5????텝)
  int stepIndex = 0;

  // ????션????택 ??태
  List<String> worklocations = []; // 근무 ??태 (??일 ??택)
  List<String> work_days = []; // 근무 ??자 (최?? 5??
  DateTime? _selectedWorkDate; // 출근 가????짜
  List<String> work_times = []; // 간주 근로 ??????(??일 ??택)
  List<String> jobExperiences = []; // 지??자 경험 (??중 ??택)

  bool _isSaving = false;

  // 중복 ????방??????한 ??본 ??이??????
  List<String> _originalWorklocations = [];
  List<String> _originalWorkDays = [];
  DateTime? _originalWorkDate;
  List<String> _originalWorkTimes = [];
  List<String> _originalJobExperiences = [];

  // ??이??변?????? ??인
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

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;

  // 체크박스 ??니메이??컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};

  // 근무 ??태 ??션
  final List<String> _locationOptions = ['본사', '지????업??, '??택 근무', '??이브리??];

  // 근무 ??자 ??션
  final List<String> _workDayOptions = [
    '??5??(????',
    '??6??(????',
    '격주 ??요??근무',
    '주말 근무 (??????함)',
    '??력근무??,
    '??차출퇴근제',
    '??간??택??(??트????',
    '교??근무 (2교??/3교??)',
    '??간근무',
    '??간/주간 교??근무',
    '??택근무',
    '??장근무 (??주)',
    '??근 (출장/??견)',
    '??기근무 (1개월 ??하)',
    '??로??트 ??위 근무',
    '??시근무 (24??간 ??영)',
    '??율근무??,
    '기?? (??사 ??규????름)'
  ];

  // 근무 ????????션
  final List<String> _workTimeOptions = [
    '08:00~17:00',
    '09:00~18:00',
    '10:00~19:00',
    '??차 출퇴??,
    '2교??',
    '3교??'
  ];

  // 지??자 경험 ??션
  final List<String> _jobExperienceOptions = [
    "개발",
    "??이??분석",
    "??자??,
    "기획/PM",
    "마????광고",
    "??업/CS",
    "금융/??계",
    "법률/??책",
    "??료/보건",
    "교육/강사",
    "??조/??????어",
    "건축/??계",
    "부??산",
    "물류/??송",
    "??술/미디??,
    "??포????레??너",
    "??식????드",
    "??션/뷰티",
    "??비??업",
    "관??????"
  ];

  // ??텝????목
  final List<String> _stepTitles = [
    '근무 ??태????택??주??요!',
    '근무 ??자????택??주??요! (최?? 5??',
    '출근 가????짜????택??주??요!',
    '간주 근로 ????쥴을 ??택??주??요!',
    '지??자??경험????택??주??요!',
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
    }

    return [];
  }

  /// ??버????이????송
  Future<void> _saveJobData() async {
    // ??이???? 변경되지 ??았??면 ??????킵
    if (!_hasDataChanged) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그??이 ??요??니??")),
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("??워????보가 ????되??습??다.")),
        );

        // ??????공 ????본 ??이????데??트
        _originalWorklocations = List<String>.from(worklocations);
        _originalWorkDays = List<String>.from(work_days);
        _originalWorkDate = _selectedWorkDate;
        _originalWorkTimes = List<String>.from(work_times);
        _originalJobExperiences = List<String>.from(jobExperiences);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("????에 ??패??습??다.")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("??버??????결????패??습??다.")),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);

    // ??정 모드??기존 ??이??로드, ??니??DB??서 복원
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

  /// DB??서 ??이??복원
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

              // ??본 ??이??????(중복 ????방????
              _originalWorklocations = List<String>.from(worklocations);
              _originalWorkDays = List<String>.from(work_days);
              _originalWorkDate = _selectedWorkDate;
              _originalWorkTimes = List<String>.from(work_times);
              _originalJobExperiences = List<String>.from(jobExperiences);
            });
          }
        }
      }
    } catch (e) {
    }
  }

  Future<void> saveJobData() async {
    await _saveJobData();
  }

  // ??텝??컨텐??빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildLocationStep(); // 근무 ??태
      case 1:
        return _buildWorkDayStep(); // 근무 ??자
      case 2:
        return _buildWorkDateStep(); // 출근 가????짜
      case 3:
        return _buildWorkTimeStep(); // 간주 근로 ??????
      case 4:
        return _buildJobExperienceStep(); // 지??자 경험
      default:
        return const SizedBox.shrink();
    }
  }

  // 출근 가????짜 ??택 (캘린??
  Widget _buildWorkDateStep() {
    final firstDay = DateTime.now(); // ??늘부????작 (과거 ??택 불??)
    final lastDay = DateTime.now().add(const Duration(days: 365));
    final currentDate = _selectedWorkDate ?? DateTime.now();

    final safeFocusedDay = currentDate.isBefore(firstDay)
        ? firstDay
        : (currentDate.isAfter(lastDay) ? lastDay : currentDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '출근 가????짜????택??주??요!',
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
                        '${currentDate.year}??,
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
                        '${currentDate.month}??,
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
            // 과거 ??짜????택 불??
            return !day
                .isBefore(DateTime.now().subtract(const Duration(days: 1)));
          },
          onDaySelected: (selected, focused) {
            // 과거 ??짜????택 불??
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
          title: Text('??도 ??택'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: 5,
              itemBuilder: (context, index) {
                final year = now.year + index;
                return ListTile(
                  title: Text('$year??),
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
          title: Text('????택'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: 12,
              itemBuilder: (context, index) {
                final month = index + 1;
                return ListTile(
                  title: Text('$month??),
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

  // 체크박스 ??젯 (??니메이????함)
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

  // ??텝 0: 근무 ??태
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
                  worklocations = [location]; // ??일 ??택
                }
              });
            },
          );
        }),
      ],
    );
  }

  // ??텝 1: 근무 ??자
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
                      const SnackBar(content: Text('최?? 5개까지 ??택 가??합??다.')),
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

  // ??텝 3: 간주 근로 ??????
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
                  work_times = [workTime]; // ??일 ??택
                }
              });
            },
          );
        }),
      ],
    );
  }

  // ??텝 4: 지??자 경험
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
                  jobExperiences.add(experience); // ??중 ??택
                }
              });
            },
          );
        }),
      ],
    );
  }

  // ??음 버튼 ??성??????
  bool get _isNextButtonEnabled {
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
        return true; // 지??자 경험?? ??택??항
      default:
        return false;
    }
  }

  // ??음 ??텝??로 ??동
  void _nextStep() async {
    if (!_isNextButtonEnabled) return;

    // ??????계??서 DB??????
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

  /// ????계??서 ??재 ??이???? DB??부??????
  Future<void> _saveCurrentStepData() async {
    // ??이???? 변경되지 ??았??면 ??????킵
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
      // work_days (근무??
      if (work_days.isNotEmpty) {
        payload['work_days'] = work_days;
      }
      // date (출근 가????짜)
      if (_selectedWorkDate != null) {
        payload['date'] = _selectedWorkDate;
      }
      // work_times (근무 ??간)
      if (work_times.isNotEmpty) {
        payload['work_times'] = work_times;
      }
      // job_experience (지??자 경험)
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
        // ??????공 ????본 ??이????데??트
        if (res.statusCode == 200) {
          _originalWorklocations = List<String>.from(worklocations);
          _originalWorkDays = List<String>.from(work_days);
          _originalWorkDate = _selectedWorkDate;
          _originalWorkTimes = List<String>.from(work_times);
          _originalJobExperiences = List<String>.from(jobExperiences);
        }
      }
    } catch (e) {
    }
  }

  // ??전 ??텝??로 ??동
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
        // ??정 모드????로??로 ??동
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

  // ??단 버튼
  Widget _buildBottomButton() {
    final isLastStep = stepIndex == 4;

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
                    stepIndex > 0 ? "??전" : "??로",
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

                              await _saveJobData();

                              // ??경력 ??력 진행 ??태 ????(??정 모드가 ??닐 ??만)
                              if (!widget.isEditMode) {
                                final prefs =
                                    await SharedPreferences.getInstance();
                                final corpId = prefs.getString('corpId');
                                if (corpId != null && corpId.isNotEmpty) {
                                  await prefs.setString(
                                      'corp_career_input_progress_$corpId',
                                      'corp_4_3');
                                }
                              }

                              setState(() {
                                _isSaving = false;
                              });

                              if (mounted) {
                                if (widget.isEditMode) {
                                  // ??정 모드????로??로 ??동
                                  Navigator.of(context).pop(true);
                                } else {
                                  Navigator.of(context)
                                      .push(_createCardRoute());
                                }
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
                          isLastStep ? "???? : "??음",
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
    final double navHeight =
        dynamicTopPadding + 50.h; // dynamicTopPadding + title area

    // ??단 버튼 ??이 계산 (SafeArea ??함)
    final double bottomButtonHeight =
        52.h + 32.r + media.viewPadding.bottom; // 버튼 ??이 + padding + SafeArea

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ??단 콘텐????역 (??단 버튼 ??이만큼 bottom padding 추??)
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
                            "지??자 직책·근무지·근무??자·??간·복?? ??보",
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

          // 그라??이????버??이 (??크????에????시)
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

          // ??비게이????(최상??에 ??????우??
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopNavigationBarNomalForm(
              title: '기업 ??보 ??록',
              isScrolled: false, // ???? 그라??이??비활??화 (별도 그라??이????버??이 ??용)
              onBack: null, // ??더????로 버튼 ??거
              currentStep: 7,
              totalSteps: 9,
            ),
          ),

          // ??단 버튼 (고정)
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
        // ??쪽??서 ??른쪽으????라??드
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

// 체크마크 그리??Painter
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
