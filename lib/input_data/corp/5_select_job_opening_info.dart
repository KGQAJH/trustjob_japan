import 'dart:async';
import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '4_select_target_info.dart'; // ??전 ??이지
import '6_select_target_type.dart'; // ??음 ??이지
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ?? Lottie ??니메이??
import 'package:trustjob/config/app_config.dart'; // ????경 ??정 import

class CorpCareerInputTarget2 extends StatefulWidget {
  final bool isEditMode; // ??정 모드 ????
  final Map<String, dynamic>? existingData; // 기존 ??이??

  const CorpCareerInputTarget2({
    Key? key,
    this.isEditMode = false,
    this.existingData,
  }) : super(key: key);

  @override
  CorpCareerInputTarget2State createState() => CorpCareerInputTarget2State();
}

class CorpCareerInputTarget2State extends State<CorpCareerInputTarget2>
    with TickerProviderStateMixin {
  // ??텝 관??
  int stepIndex = 0; // 0: 구인 직종, 1: 직책, 2: 경력 ??무, 3: ??망 ??직 기간, 4: 급여

  /// ??택??값들
  List<String> selectedJobs = []; // ??택????직??목록 (최?? 3??
  List<String> selectedWorkPositions = []; // ??택??직책 목록 (최?? 3??
  String _selectedCareer = ""; // 경력 ??무
  String _selectedWorkPeriod = ""; // ??망 ??직 기간
  DateTime? _selectedWorkDate; // 출근 가????짜
  String _selectedWorkPay = ""; // 급여

  // 구인 직종 ??택 ??태
  String? selectedMainCategory; // ??택????분류
  String? selectedCategoryInitial; // ??택??초성 ??터

  // 구직직종 ??이??(3_select_job_category.dart?? ??일)
  final Map<String, List<String>> jobData = {
    // 1. ??비??직
    '??비??직': [
      '매장관????매',
      '??통/물류',
      '고객??비????담',
      '미용/뷰티',
      '??식/조리',
      '바리????',
      '??박/??행/관??,
      '????/??포??,
      '??벤????로모션',
      '주차/발렛',
      '??내/리셉??매표',
      '반려??물/??????,
      '??봄/??양/간병',
      '배달/??이??,
    ],

    // 2. ??무??
    '??무??: [
      '경영/기획/??략',
      '??사/총무/교육',
      '??계/??무/??무',
      '마????광고/??보',
      '법무/??허/규제',
      '??무보조/문서관??,
      '비서/??원지??,
      '구매/??재관??,
      '공공??정/공공기??',
      'CS/??업관??,
      'ESG/CSR',
    ],

    // 3. ??산/기술??
    '??산/기술??: [
      '??조/??산/조립',
      '??장/검??출고',
      '??질관??검??QC)',
      '??산관??공정관??,
      '??비/보전/??비',
      '??기/??자기술',
      '기계/금속(CNC/밀????반)',
      '??동차정??차량??비',
      '??전관??,
      '??경/??기물????,
    ],

    // 4. IT/개발
    'IT/개발': [
      '??개??,
      '??개??,
      '게임개발',
      '??론??엔??백엔??,
      '??이??AI/ML',
      'DB/??트??크/보안',
      '??라??드/DevOps',
      'HW/??베??드',
      'QA/??스??,
      'IT기획/PM',
      'IT??영/??크??컬지??,
    ],

    // 5. ??자??
    '??자??: [
      '그래??디??인',
      '??모바??디??인',
      'UI/UX??자??,
      '??품/??업??자??,
      '모션그래????상',
      '3D??자??,
      '??션??자??,
      '??테리어??자??,
    ],

    // 6. ??업/??매
    '??업/??매': [
      '??업관??지??,
      '??업기획/??략',
      'B2B/법인??업',
      'B2C/??매??업',
      '기술??업',
      '??외??업',
      'MD(??품기획)',
      '??레마??????웃바운??,
    ],

    // 7. 건설/건축
    '건설/건축': [
      '건축??계/감리',
      '??목??계/감리',
      '??장관????공',
      '??기/??신/??방??비',
      '건설기술/??전관??,
      '??테리어??공/??내건축',
      '건설??비??전',
    ],

    // 8. ??료/보건
    '??료/보건': [
      '??사',
      '??사',
      '간호/간호조무??,
      '물리치료/??업치료',
      '방사??사/??상병리',
      '치과??생/치기??,
      '보건/??생/검??,
      '??료기기/??약',
      '??상??험/CRA',
    ],

    // 9. 교육
    '교육': [
      '??치??초등교육',
      '중등교육',
      '고등교육',
      '??원강사',
      '기업교육/강사',
      '직업??련/??격교육',
      '??국??교??TESOL/??국??????',
      '??라??교????리??이??강??,
    ],

    // 10. 미디??
    '미디??: [
      '방송/촬영/조명',
      '??예/매니지먼트',
      '출판/??집/교정',
      '광고/카피??이??,
      '??론/??문/기자',
      '??토그래????상촬영',
      '??리??이????튜??,
    ],

    // 11. ??문??
    '??문??: [
      '금융/보험',
      '법률/변????무',
      '??계/??무/감사',
      '변리사/??허',
      '번역/??역',
      '컨설??경영/??략)',
      '??담/??리/코칭',
    ],

    // 12. 기??
    '기??': [
      '??전/배송',
      '경비/보안',
      '????/미화',
      '??설관??주택관??,
      '??순??무',
      '??림??업',
      '??서비스/지??,
      '기??',
    ],
  };

  // 직책 ??션 (6_select_target_type.dart??서 가??옴)
  final List<String> _positionOptions = [
    "????이??,
    "??원",
    "??사",
    "부??,
    "차장",
    "과장",
    "????,
    "??트??,
    "매니??",
    "리더",
    "????,
    "주임",
    "??원",
    "??입",
  ];

  // 경력 ??무 ??션
  final List<String> _careerOptions = [
    '1??차',
    '2??차',
    '3??차 ??상',
    '5??차 ??상',
    '10??차 ??상',
    '???? ??음',
  ];

  // ??망 ??직 기간 ??션 (User?? ??일)
  final List<String> _workPeriodOptions = [
    '1개월',
    '3개월',
    '6개월',
    '1????상',
    '??????음',
  ];

  // 급여 ??션
  final List<String> _payOptions = [
    '??의',
    '최????급 ??상',
    '??????음',
  ];

  // 체크박스 ??니메이??컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};

  /// ??이??????중인지 ????
  bool _isSaving = false;

  // 중복 ????방??????한 ??본 ??이??????
  List<String> _originalJobs = [];
  List<String> _originalWorkPositions = [];
  String _originalCareer = "";
  String _originalWorkPeriod = "";
  DateTime? _originalWorkDate;
  String _originalWorkPay = "";

  // ??이??변?????? ??인
  bool get _hasDataChanged {
    if (!_listEquals(selectedJobs, _originalJobs)) return true;
    if (!_listEquals(selectedWorkPositions, _originalWorkPositions))
      return true;
    if (_selectedCareer != _originalCareer) return true;
    if (_selectedWorkPeriod != _originalWorkPeriod) return true;
    if (_selectedWorkDate != _originalWorkDate) return true;
    if (_selectedWorkPay != _originalWorkPay) return true;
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

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());

    // ??정 모드??기존 ??이??로드, ??니??DB??서 복원
    if (widget.isEditMode && widget.existingData != null) {
      setData(widget.existingData!);
    } else {
      _loadDataFromDB(); // ??DB??서 ??이??복원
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
              // DB??서 로드????위 ??????"??위???? > ??위????" ??식??로 변??
              final loadedJobs = List<String>.from(data['jobs'] ?? []);
              selectedJobs = loadedJobs.map((job) {
                // ???? ">"가 ??함??어 ??으??그??????용
                if (job.contains('>')) return job;
                // ??위 ????????는 경우, ??위 ???? 찾기
                for (final category in jobData.keys) {
                  if (jobData[category]!.contains(job)) {
                    return '$category > $job';
                  }
                }
                return job; // 매칭??는 ??위 ????????으??그????
              }).toList();
              selectedWorkPositions =
                  List<String>.from(data['work_positions'] ?? []);
              _selectedCareer = (data['career'] is List &&
                      (data['career'] as List).isNotEmpty)
                  ? (data['career'] as List).first.toString()
                  : (data['career']?.toString() ?? "");
              _selectedWorkPeriod = data['period']?.toString() ?? "";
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
              _selectedWorkPay = data['pay']?.toString() ?? "";

              // ??본 ??이??????(중복 ????방????
              _originalJobs = List<String>.from(selectedJobs);
              _originalWorkPositions = List<String>.from(selectedWorkPositions);
              _originalCareer = _selectedCareer;
              _originalWorkPeriod = _selectedWorkPeriod;
              _originalWorkDate = _selectedWorkDate;
              _originalWorkPay = _selectedWorkPay;
            });
          }
        }
      }
    } catch (e) {
    }
  }

  void setData(Map<String, dynamic> jobPref) {
    setState(() {
      // 기존 ??이???? "??위???? > ??위????" ??식??로 변??
      final parsedJobs = parseList(jobPref['jobs']);
      selectedJobs = parsedJobs.map((job) {
        // ???? ">"가 ??함??어 ??으??그??????용
        if (job.contains('>')) return job;
        // ??위 ????????는 경우, ??위 ???? 찾기
        for (final category in jobData.keys) {
          if (jobData[category]!.contains(job)) {
            return '$category > $job';
          }
        }
        return job; // 매칭??는 ??위 ????????으??그????
      }).toList();
      selectedWorkPositions = parseList(jobPref['work_positions']);
      _selectedCareer = jobPref['career']?.toString() ?? "";
      _selectedWorkPeriod = jobPref['period'] ?? "";
      if (jobPref['date'] != null && jobPref['date'].toString().isNotEmpty) {
        try {
          final dateStr = jobPref['date'].toString();
          _selectedWorkDate = dateStr.length >= 10
              ? DateTime.parse(dateStr.substring(0, 10))
              : DateTime.parse(dateStr);
        } catch (e) {
          _selectedWorkDate = null;
        }
      }
      _selectedWorkPay = jobPref['pay']?.toString() ?? "";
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

  Future<void> _saveJobData() async {
    // ??이???? 변경되지 ??았??면 ??????킵
    if (!_hasDataChanged) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("로그??이 ??요??니??")),
      );
      return;
    }

    // ?????? ">" 기점??로 ??른??????위 ????)??????
    final jobsForStorage = selectedJobs.map((job) {
      if (job.contains('>')) {
        // ">" 기점??로 ??른??값만 추출
        return job.split('>').last.trim();
      }
      return job; // ">"가 ??으??그????????
    }).toList();

    final Map<String, dynamic> jobData = {
      'corpId': corpId,
      'jobs': jobsForStorage, // ??위 ??????????
      'work_positions': selectedWorkPositions,
      'career': _selectedCareer,
      'period': _selectedWorkPeriod,
      'date': _selectedWorkDate != null
          ? "${_selectedWorkDate!.year}-${_selectedWorkDate!.month.toString().padLeft(2, '0')}-${_selectedWorkDate!.day.toString().padLeft(2, '0')}"
          : "",
      'pay': _selectedWorkPay,
    };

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
          SnackBar(content: Text("근무 ??보가 ????되??습??다.")),
        );

        // ??????공 ????본 ??이????데??트
        _originalJobs = List<String>.from(selectedJobs);
        _originalWorkPositions = List<String>.from(selectedWorkPositions);
        _originalCareer = _selectedCareer;
        _originalWorkPeriod = _selectedWorkPeriod;
        _originalWorkDate = _selectedWorkDate;
        _originalWorkPay = _selectedWorkPay;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("????에 ??패??습??다.")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("??버??????결????패??습??다.")),
      );
    }
  }

  // ???? 초성 추출 ??수
  String getInitialConsonant(String text) {
    if (text.isEmpty) return '';
    final firstChar = text[0];
    final code = firstChar.codeUnitAt(0);

    if (code >= 0xAC00 && code <= 0xD7A3) {
      final initialIndex = (code - 0xAC00) ~/ (21 * 28);
      const initials = [
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??
      ];
      return initials[initialIndex];
    }
    return '';
  }

  // 초성 ??터 버튼 ??젯
  Widget _buildInitialFilter({
    required List<String> items,
    required String? selectedInitial,
    required Function(String?) onInitialSelected,
  }) {
    final Set<String> availableInitials = {};
    for (final item in items) {
      final initial = getInitialConsonant(item);
      if (initial.isNotEmpty) {
        availableInitials.add(initial);
      }
    }

    const initialOrder = [
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??
    ];
    final sortedInitials = availableInitials.toList()
      ..sort((a, b) {
        final indexA = initialOrder.indexOf(a);
        final indexB = initialOrder.indexOf(b);
        if (indexA == -1 && indexB == -1) return a.compareTo(b);
        if (indexA == -1) return 1;
        if (indexB == -1) return -1;
        return indexA.compareTo(indexB);
      });

    return Wrap(
      spacing: 8.w,
      runSpacing: 8.h,
      children: [
        GestureDetector(
          onTap: () => onInitialSelected(null),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(
              '??체',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                fontFamily: 'NotoSansKR',
                color: selectedInitial == null
                    ? const Color(0xFFEAB349)
                    : Colors.grey,
              ),
            ),
          ),
        ),
        ...sortedInitials.map((initial) {
          final isSelected = selectedInitial == initial;
          return GestureDetector(
            onTap: () => onInitialSelected(isSelected ? null : initial),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                initial,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansKR',
                  color: isSelected ? const Color(0xFFEAB349) : Colors.grey,
                ),
              ),
            ),
          );
        }),
      ],
    );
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

  // ??텝??컨텐??빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildJobCategoryStep();
      case 1:
        return _buildWorkPositionStep();
      case 2:
        return _buildCareerStep();
      case 3:
        return _buildWorkPeriodStep();
      case 4:
        return _buildPayStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // ??텝 0: 구인 직종 ??택 (메인/??브)
  Widget _buildJobCategoryStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '구인 직종????택??주??요! (최?? 3??',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),

        // ??택??직종 목록 ??시
        if (selectedJobs.isNotEmpty) ...[
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: selectedJobs.map((job) {
              // UI ??시: "??위???? > ??위????" ??식 (">" ??함)
              final displayText = job.contains('>') ? job : job;
              return Chip(
                label: Text(
                  displayText,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: 'NotoSansKR',
                    color: const Color(0xFFEAB349),
                  ),
                ),
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: const Color(0xFFEAB349),
                  width: 1.5,
                ),
                deleteIcon: Icon(Icons.close,
                    size: 18.sp, color: const Color(0xFFEAB349)),
                onDeleted: () {
                  setState(() {
                    selectedJobs.remove(job);
                  });
                },
              );
            }).toList(),
          ),
          SizedBox(height: 20.h),
        ],

        if (selectedMainCategory == null) ...[
          _buildInitialFilter(
            items: jobData.keys.toList(),
            selectedInitial: selectedCategoryInitial,
            onInitialSelected: (initial) {
              setState(() {
                selectedCategoryInitial = initial;
              });
            },
          ),
          SizedBox(height: 16.h),
          ...jobData.keys.where((category) {
            if (selectedCategoryInitial == null) return true;
            return getInitialConsonant(category) == selectedCategoryInitial;
          }).map((category) {
            return _buildCheckboxItem(
              label: category,
              isSelected: false,
              onTap: () {
                setState(() {
                  selectedMainCategory = category;
                  selectedCategoryInitial = null;
                });
              },
            );
          }),
        ] else ...[
          Text(
            selectedMainCategory!,
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
              color: Colors.black,
            ),
          ),
          SizedBox(height: 8.h),
          _buildInitialFilter(
            items: jobData[selectedMainCategory!] ?? [],
            selectedInitial: selectedCategoryInitial,
            onInitialSelected: (initial) {
              setState(() {
                selectedCategoryInitial = initial;
              });
            },
          ),
          SizedBox(height: 16.h),
          ...(jobData[selectedMainCategory!] ?? []).where((job) {
            if (selectedCategoryInitial == null) return true;
            return getInitialConsonant(job) == selectedCategoryInitial;
          }).map((job) {
            // ??카테고리 ??함????체 문자??로 비교 (UI ??시?? "??위???? > ??위????")
            final fullJobName = '$selectedMainCategory > $job';
            // UI ??시??으??비교 (">" ??함)
            final isSelected = selectedJobs.any((j) => j == fullJobName || (j.contains('>') && j.split('>').last.trim() == job));
            return _buildCheckboxItem(
              label: job,
              isSelected: isSelected,
              onTap: () {
                setState(() {
                  if (isSelected) {
                    // ">" ??함????체 문자????거
                    selectedJobs.removeWhere((j) => j == fullJobName || (j.contains('>') && j.split('>').last.trim() == job));
                  } else {
                    // 최?? 3개까지 ??택 가??
                    if (selectedJobs.length < 3) {
                      // ??UI ??시?? "??위???? > ??위????" ??식??로 ????
                      selectedJobs.add(fullJobName);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('최?? 3개까지 ??택 가??합??다.')),
                      );
                    }
                  }
                });
              },
            );
          }),
        ],
      ],
    );
  }

  // ??텝 1: 직책 ??택
  Widget _buildWorkPositionStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '직책????택??주??요! (최?? 3??',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._positionOptions.map((position) {
          final isSelected = selectedWorkPositions.contains(position);
          return _buildCheckboxItem(
            label: position,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  selectedWorkPositions.remove(position);
                } else {
                  if (selectedWorkPositions.length < 3) {
                    selectedWorkPositions.add(position);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('최?? 3개까지 ??택 가??합??다.')),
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

  // ??텝 2: 경력 ??무 ??택
  Widget _buildCareerStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '경력 ??무????택??주??요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._careerOptions.map((career) {
          final isSelected = _selectedCareer == career;
          return _buildCheckboxItem(
            label: career,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedCareer = "";
                } else {
                  _selectedCareer = career;
                }
              });
            },
          );
        }),
      ],
    );
  }

  // ??텝 3: ??망 ??직 기간 ??택
  Widget _buildWorkPeriodStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '??망 ??직 기간????택??주??요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._workPeriodOptions.map((period) {
          final isSelected = _selectedWorkPeriod == period;
          return _buildCheckboxItem(
            label: period,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedWorkPeriod = "";
                } else {
                  _selectedWorkPeriod = period;
                }
              });
            },
          );
        }),
      ],
    );
  }

  // ??텝 4: 급여 ??택
  Widget _buildPayStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '급여????택??주??요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._payOptions.map((pay) {
          final isSelected = _selectedWorkPay == pay;
          return _buildCheckboxItem(
            label: pay,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedWorkPay = "";
                } else {
                  _selectedWorkPay = pay;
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
        return selectedJobs.isNotEmpty;
      case 1:
        return selectedWorkPositions.isNotEmpty;
      case 2:
        return _selectedCareer.isNotEmpty;
      case 3:
        return _selectedWorkPeriod.isNotEmpty;
      case 4:
        return _selectedWorkPay.isNotEmpty;
      default:
        return false;
    }
  }

  // ??음 ??텝??로 ??동
  void _nextStep() async {
    if (!_isNextButtonEnabled) return;

    // ??????계??서 DB??????
    await _saveCurrentStepData();

    if (stepIndex == 0 && selectedMainCategory != null) {
      setState(() {
        selectedMainCategory = null;
        selectedCategoryInitial = null;
        stepIndex++;
      });

      if (_verticalScrollController.hasClients) {
        _verticalScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
      return;
    }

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

      // jobs (직종) - ?????? ">" 기점??로 ??른??????위 ????)??????
      if (selectedJobs.isNotEmpty) {
        final jobsForStorage = selectedJobs.map((job) {
          if (job.contains('>')) {
            // ">" 기점??로 ??른??값만 추출
            return job.split('>').last.trim();
          }
          return job; // ">"가 ??으??그????????
        }).toList();
        payload['jobs'] = jobsForStorage;
      }
      // work_positions (직책)
      if (selectedWorkPositions.isNotEmpty) {
        payload['work_positions'] = selectedWorkPositions;
      }
      // career (경력)
      if (_selectedCareer.isNotEmpty) {
        payload['career'] = _selectedCareer;
      }
      // period (??직기간)
      if (_selectedWorkPeriod.isNotEmpty) {
        payload['period'] = _selectedWorkPeriod;
      }
      // pay (급여)
      if (_selectedWorkPay.isNotEmpty) {
        payload['pay'] = _selectedWorkPay;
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
          _originalJobs = List<String>.from(selectedJobs);
          _originalWorkPositions = List<String>.from(selectedWorkPositions);
          _originalCareer = _selectedCareer;
          _originalWorkPeriod = _selectedWorkPeriod;
          _originalWorkDate = _selectedWorkDate;
          _originalWorkPay = _selectedWorkPay;
        }
      }
    } catch (e) {
    }
  }

  // ??전 ??텝??로 ??동
  void _previousStep() async {
    if (stepIndex == 0 && selectedMainCategory != null) {
      setState(() {
        selectedMainCategory = null;
        selectedCategoryInitial = null;
      });
      return;
    }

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
          await prefs.setString('corp_career_input_progress_$corpId', 'corp_3');
        }

        if (mounted) {
          Navigator.of(context).pushReplacement(
            _createCardRoute(
              builder: (_) => CorpCareerInputTarget(),
            ),
          );
        }
      }
    }
  }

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
                                      'corp_4');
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
                                  // ??음 ??이지????동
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
                            "구인 조건????력??주??요!",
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
              currentStep: 6,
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

  /// 좌우 ??라??드 ??니메이??이 ??함????우??
  Route _createCardRoute({Widget Function(BuildContext)? builder}) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) => builder != null
          ? builder(context)
          : const CorpCareerInputKeyWord3(), // ??동????음 ??이지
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

// ??도/????택 ??업 ??젯
class _YearMonthPicker extends StatefulWidget {
  final String title;
  final List<String> items;
  final int selectedIndex;
  final List<int> values;
  final Function(int) onSelected;

  const _YearMonthPicker({
    required this.title,
    required this.items,
    required this.selectedIndex,
    required this.values,
    required this.onSelected,
  });

  @override
  State<_YearMonthPicker> createState() => _YearMonthPickerState();
}

class _YearMonthPickerState extends State<_YearMonthPicker>
    with TickerProviderStateMixin {
  int _selectedIndex = 0;
  final Map<String, AnimationController> _checkAnimationControllers = {};

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.selectedIndex;
  }

  @override
  void dispose() {
    for (var controller in _checkAnimationControllers.values) {
      controller.dispose();
    }
    _checkAnimationControllers.clear();
    super.dispose();
  }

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
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16.sp,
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

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      builder: (_, scrollController) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  icon: Icon(Icons.close, color: Colors.black),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black,
                ),
              ),
              SizedBox(height: 24.h),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  itemCount: widget.items.length,
                  itemBuilder: (context, index) {
                    final isSelected = _selectedIndex == index;
                    return _buildCheckboxItem(
                      label: widget.items[index],
                      isSelected: isSelected,
                      onTap: () {
                        setState(() {
                          _selectedIndex = index;
                        });
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: EdgeInsets.all(16.r),
                child: SizedBox(
                  width: double.infinity,
                  height: 52.h,
                  child: ElevatedButton(
                    onPressed: () {
                      final selectedValue = widget.onSelected(_selectedIndex);
                      Navigator.of(context).pop(selectedValue);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEAB349),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Text(
                      '??인',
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
      ),
    );
  }
}
