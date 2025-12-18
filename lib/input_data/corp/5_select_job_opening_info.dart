import 'dart:async';
import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '4_select_target_info.dart'; // 이전 페이지
import '6_select_target_type.dart'; // 다음 페이지
import '../user/99_check_point.dart'; // ✅ 매칭 점수 경고 팝업
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class CorpCareerInputTarget2 extends StatefulWidget {
  final bool isEditMode; // 수정 모드 여부
  final Map<String, dynamic>? existingData; // 기존 데이터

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
  // 스텝 관리
  int stepIndex = 0; // 0: 구인 직종, 1: 직책, 2: 경력 유무, 3: 희망 재직 기간, 4: 급여

  /// 선택된 값들
  List<String> selectedJobs = []; // 선택된 업직종 목록 (최대 3개)
  List<String> selectedWorkPositions = []; // 선택된 직책 목록 (최대 3개)
  String _selectedCareer = ""; // 경력 유무
  String _selectedWorkPeriod = ""; // 희망 재직 기간
  DateTime? _selectedWorkDate; // 출근 가능 날짜
  String _selectedWorkPay = ""; // 급여

  // 구인 직종 선택 상태
  String? selectedMainCategory; // 선택된 대분류
  String? selectedCategoryInitial; // 선택된 초성 필터

  // 구직직종 데이터 (3_select_job_category.dart와 동일)
  final Map<String, List<String>> jobData = {
    // 1. 서비스직
    '서비스직': [
      '매장관리/판매',
      '유통/물류',
      '고객서비스/상담',
      '미용/뷰티',
      '음식/조리',
      '바리스타',
      '숙박/여행/관광',
      '레저/스포츠',
      '이벤트/프로모션',
      '주차/발렛',
      '안내/리셉션/매표',
      '반려동물/펫케어',
      '돌봄/요양/간병',
      '배달/라이더',
    ],

    // 2. 사무직
    '사무직': [
      '경영/기획/전략',
      '인사/총무/교육',
      '회계/재무/세무',
      '마케팅/광고/홍보',
      '법무/특허/규제',
      '사무보조/문서관리',
      '비서/임원지원',
      '구매/자재관리',
      '공공행정/공공기관',
      'CS/영업관리',
      'ESG/CSR',
    ],

    // 3. 생산/기술직
    '생산/기술직': [
      '제조/생산/조립',
      '포장/검수/출고',
      '품질관리/검사(QC)',
      '생산관리/공정관리',
      '설비/보전/정비',
      '전기/전자기술',
      '기계/금속(CNC/밀링/선반)',
      '자동차정비/차량정비',
      '안전관리',
      '환경/폐기물관리',
    ],

    // 4. IT/개발
    'IT/개발': [
      '웹개발',
      '앱개발',
      '게임개발',
      '프론트엔드/백엔드',
      '데이터/AI/ML',
      'DB/네트워크/보안',
      '클라우드/DevOps',
      'HW/임베디드',
      'QA/테스터',
      'IT기획/PM',
      'IT운영/테크니컬지원',
    ],

    // 5. 디자인
    '디자인': [
      '그래픽디자인',
      '웹/모바일디자인',
      'UI/UX디자인',
      '제품/산업디자인',
      '모션그래픽/영상',
      '3D디자인',
      '패션디자인',
      '인테리어디자인',
    ],

    // 6. 영업/판매
    '영업/판매': [
      '영업관리/지원',
      '영업기획/전략',
      'B2B/법인영업',
      'B2C/소매영업',
      '기술영업',
      '해외영업',
      'MD(상품기획)',
      '텔레마케팅/아웃바운드',
    ],

    // 7. 건설/건축
    '건설/건축': [
      '건축설계/감리',
      '토목설계/감리',
      '현장관리/시공',
      '전기/통신/소방설비',
      '건설기술/안전관리',
      '인테리어시공/실내건축',
      '건설장비운전',
    ],

    // 8. 의료/보건
    '의료/보건': [
      '의사',
      '약사',
      '간호/간호조무사',
      '물리치료/작업치료',
      '방사선사/임상병리',
      '치과위생/치기공',
      '보건/위생/검사',
      '의료기기/제약',
      '임상시험/CRA',
    ],

    // 9. 교육
    '교육': [
      '유치원/초등교육',
      '중등교육',
      '고등교육',
      '학원강사',
      '기업교육/강사',
      '직업훈련/자격교육',
      '한국어교육(TESOL/외국인지도)',
      '온라인교육/크리에이터강의',
    ],

    // 10. 미디어
    '미디어': [
      '방송/촬영/조명',
      '연예/매니지먼트',
      '출판/편집/교정',
      '광고/카피라이팅',
      '언론/신문/기자',
      '포토그래퍼/영상촬영',
      '크리에이터/유튜버',
    ],

    // 11. 전문직
    '전문직': [
      '금융/보험',
      '법률/변호/노무',
      '회계/세무/감사',
      '변리사/특허',
      '번역/통역',
      '컨설팅(경영/전략)',
      '상담/심리/코칭',
    ],

    // 12. 기타
    '기타': [
      '운전/배송',
      '경비/보안',
      '청소/미화',
      '시설관리/주택관리',
      '단순노무',
      '농림어업',
      '퀵서비스/지입',
      '기타',
    ],
  };

  // 직책 옵션 (6_select_target_type.dart에서 가져옴)
  final List<String> _positionOptions = [
    "대표이사",
    "임원",
    "이사",
    "부장",
    "차장",
    "과장",
    "팀장",
    "파트장",
    "매니저",
    "리더",
    "대리",
    "주임",
    "사원",
    "신입",
  ];

  // 경력 유무 옵션
  final List<String> _careerOptions = [
    '1년차',
    '2년차',
    '3년차 이상',
    '5년차 이상',
    '10년차 이상',
    '상관 없음',
  ];

  // 희망 재직 기간 옵션 (User와 통일)
  final List<String> _workPeriodOptions = [
    '1개월',
    '3개월',
    '6개월',
    '1년 이상',
    '상관없음',
  ];

  // 급여 옵션
  final List<String> _payOptions = [
    '협의',
    '최저시급 이상',
    '상관없음',
  ];

  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};

  /// 데이터 저장 중인지 여부
  bool _isSaving = false;

  // 중복 저장 방지를 위한 원본 데이터 저장
  List<String> _originalJobs = [];
  List<String> _originalWorkPositions = [];
  String _originalCareer = "";
  String _originalWorkPeriod = "";
  DateTime? _originalWorkDate;
  String _originalWorkPay = "";

  // 데이터 변경 여부 확인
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

  // ✅ 필수 입력 페이지 - 생략 불가
  bool get _canSkipCurrentStep => false;

  // ✅ 현재 스텝에 입력이 있는지 확인
  bool get _hasInputInCurrentStep {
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
        await prefs.setString('corp_career_input_progress_$corpId', 'corp_4');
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
              // DB에서 로드한 하위 항목을 "상위항목 > 하위항목" 형식으로 변환
              final loadedJobs = List<String>.from(data['jobs'] ?? []);
              selectedJobs = loadedJobs.map((job) {
                // 이미 ">"가 포함되어 있으면 그대로 사용
                if (job.contains('>')) return job;
                // 하위 항목만 있는 경우, 상위 항목 찾기
                for (final category in jobData.keys) {
                  if (jobData[category]!.contains(job)) {
                    return '$category > $job';
                  }
                }
                return job; // 매칭되는 상위 항목이 없으면 그대로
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

              // 원본 데이터 저장 (중복 저장 방지용)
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
    } catch (e) {}
  }

  void setData(Map<String, dynamic> jobPref) {
    setState(() {
      // 기존 데이터를 "상위항목 > 하위항목" 형식으로 변환
      final parsedJobs = parseList(jobPref['jobs']);
      selectedJobs = parsedJobs.map((job) {
        // 이미 ">"가 포함되어 있으면 그대로 사용
        if (job.contains('>')) return job;
        // 하위 항목만 있는 경우, 상위 항목 찾기
        for (final category in jobData.keys) {
          if (jobData[category]!.contains(job)) {
            return '$category > $job';
          }
        }
        return job; // 매칭되는 상위 항목이 없으면 그대로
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
      print("parseList 오류: $e");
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
      print("유저 ID 없음 - 데이터 저장 중단");
      return;
    }

    // 저장 시: ">" 기점으로 오른쪽 값(하위 항목)만 저장
    final jobsForStorage = selectedJobs.map((job) {
      if (job.contains('>')) {
        // ">" 기점으로 오른쪽 값만 추출
        return job.split('>').last.trim();
      }
      return job; // ">"가 없으면 그대로 저장
    }).toList();

    final Map<String, dynamic> jobData = {
      'corpId': corpId,
      'jobs': jobsForStorage, // 하위 항목만 저장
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
        print("근무 정보 저장 성공!");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("근무 정보가 저장되었습니다.")),
        );

        // 저장 성공 후 원본 데이터 업데이트
        _originalJobs = List<String>.from(selectedJobs);
        _originalWorkPositions = List<String>.from(selectedWorkPositions);
        _originalCareer = _selectedCareer;
        _originalWorkPeriod = _selectedWorkPeriod;
        _originalWorkDate = _selectedWorkDate;
        _originalWorkPay = _selectedWorkPay;
      } else {
        print("저장 실패: ${response.body}");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("저장에 실패했습니다.")),
        );
      }
    } catch (e) {
      print("서버 오류 발생: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  // 한글 초성 추출 함수
  String getInitialConsonant(String text) {
    if (text.isEmpty) return '';
    final firstChar = text[0];
    final code = firstChar.codeUnitAt(0);

    if (code >= 0xAC00 && code <= 0xD7A3) {
      final initialIndex = (code - 0xAC00) ~/ (21 * 28);
      const initials = [
        'ㄱ',
        'ㄲ',
        'ㄴ',
        'ㄷ',
        'ㄸ',
        'ㄹ',
        'ㅁ',
        'ㅂ',
        'ㅃ',
        'ㅅ',
        'ㅆ',
        'ㅇ',
        'ㅈ',
        'ㅉ',
        'ㅊ',
        'ㅋ',
        'ㅌ',
        'ㅍ',
        'ㅎ'
      ];
      return initials[initialIndex];
    }
    return '';
  }

  // 초성 필터 버튼 위젯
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
      'ㄱ',
      'ㄲ',
      'ㄴ',
      'ㄷ',
      'ㄸ',
      'ㄹ',
      'ㅁ',
      'ㅂ',
      'ㅃ',
      'ㅅ',
      'ㅆ',
      'ㅇ',
      'ㅈ',
      'ㅉ',
      'ㅊ',
      'ㅋ',
      'ㅌ',
      'ㅍ',
      'ㅎ'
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
              '전체',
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

  // 스텝별 컨텐츠 빌드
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

  // 스텝 0: 구인 직종 선택 (메인/서브)
  Widget _buildJobCategoryStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '[필수]구인 직종을 선택해주세요! (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),

        // 선택된 직종 목록 표시
        if (selectedJobs.isNotEmpty) ...[
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: selectedJobs.map((job) {
              // UI 표시: "상위항목 > 하위항목" 형식 (">" 포함)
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
            // ✅ 카테고리 포함한 전체 문자열로 비교 (UI 표시용: "상위항목 > 하위항목")
            final fullJobName = '$selectedMainCategory > $job';
            // UI 표시용으로 비교 (">" 포함)
            final isSelected = selectedJobs.any((j) =>
                j == fullJobName ||
                (j.contains('>') && j.split('>').last.trim() == job));
            return _buildCheckboxItem(
              label: job,
              isSelected: isSelected,
              onTap: () {
                setState(() {
                  if (isSelected) {
                    // ">" 포함된 전체 문자열 제거
                    selectedJobs.removeWhere((j) =>
                        j == fullJobName ||
                        (j.contains('>') && j.split('>').last.trim() == job));
                  } else {
                    // 최대 3개까지 선택 가능
                    if (selectedJobs.length < 3) {
                      // ✅ UI 표시용: "상위항목 > 하위항목" 형식으로 저장
                      selectedJobs.add(fullJobName);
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
      ],
    );
  }

  // 스텝 1: 직책 선택
  Widget _buildWorkPositionStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '[필수]직책을 선택해주세요! (최대 3개)',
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

  // 스텝 2: 경력 유무 선택
  Widget _buildCareerStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '[필수]경력 유무를 선택해주세요!',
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

  // 스텝 3: 희망 재직 기간 선택
  Widget _buildWorkPeriodStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '[필수]희망 재직 기간을 선택해주세요!',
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

  // 스텝 4: 급여 선택
  Widget _buildPayStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '[필수]급여를 선택해주세요!',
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

  // 다음 버튼 활성화 여부 - 필수 입력이므로 선택해야 활성화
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

  // 다음 스텝으로 이동
  void _nextStep() async {
    if (!_isNextButtonEnabled) return;

    // ✅ 각 단계에서 DB에 저장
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

      // jobs (직종) - 저장 시: ">" 기점으로 오른쪽 값(하위 항목)만 저장
      if (selectedJobs.isNotEmpty) {
        final jobsForStorage = selectedJobs.map((job) {
          if (job.contains('>')) {
            // ">" 기점으로 오른쪽 값만 추출
            return job.split('>').last.trim();
          }
          return job; // ">"가 없으면 그대로 저장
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
      // period (재직기간)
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

        // 저장 성공 후 원본 데이터 업데이트
        if (res.statusCode == 200) {
          _originalJobs = List<String>.from(selectedJobs);
          _originalWorkPositions = List<String>.from(selectedWorkPositions);
          _originalCareer = _selectedCareer;
          _originalWorkPeriod = _selectedWorkPeriod;
          _originalWorkDate = _selectedWorkDate;
          _originalWorkPay = _selectedWorkPay;
        }
      }
    } catch (e) {}
  }

  // 이전 스텝으로 이동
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
        // 수정 모드면 프로필로 이동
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
    final buttonText = isLastStep ? "저장" : "다음";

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
              child: SizedBox(
                height: 52.h,
                child: ElevatedButton(
                  onPressed: _isSaving || !_isNextButtonEnabled
                      ? null
                      : (isLastStep ? _goToNextPage : _nextStep),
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
                            "구인 조건을 입력해주세요!",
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
              currentStep: 6,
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
  Route _createCardRoute({Widget Function(BuildContext)? builder}) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) => builder != null
          ? builder(context)
          : const CorpCareerInputKeyWord3(), // 이동할 다음 페이지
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

// 년도/월 선택 팝업 위젯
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
                      '확인',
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
