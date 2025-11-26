import 'dart:async';
import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '3_select_target_info.dart'; // 이전 페이지
import '5_select_target_personality.dart'; // 다음 페이지
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:table_calendar/table_calendar.dart';
import '../user/99_check_point.dart'; // 체크포인트 팝업

class CorpCareerInputTarget2 extends StatefulWidget {
  const CorpCareerInputTarget2({Key? key}) : super(key: key);

  @override
  CorpCareerInputTarget2State createState() => CorpCareerInputTarget2State();
}

class CorpCareerInputTarget2State extends State<CorpCareerInputTarget2> with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex = 0; // 0: 구인 직종, 1: 직책, 2: 경력 유무, 3: 근무 형태, 4: 희망 재직 기간, 5: 출근 가능 날짜, 6: 급여

  /// 선택된 값들
  List<String> selectedJobs = []; // 선택된 업직종 목록 (최대 3개)
  List<String> selectedWorkPositions = []; // 선택된 직책 목록 (최대 3개)
  String _selectedCareer = ""; // 경력 유무
  Set<String> selectedWorkTypes = {}; // 선택된 근무 형태 저장 (최대 4개)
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
      '放射선사/임상병리',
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
    "대표이사", "임원", "이사", "부장", "차장", "과장", "팀장", "파트장",
    "매니저", "리더", "대리", "주임", "사원", "신입", "인턴", "계약직",
    "프리랜서", "PM", "PL", "PO", "연구원", "개발자", "디자이너", "기획자",
    "현장소장", "관리자", "교육담당", "영업담당"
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
  
  // 근무 형태 옵션
  final List<String> _workTypeOptions = [
    '정규직',
    '계약직',
    '아르바이트',
    '프리랜서',
    '인턴',
    '재택근무',
    '교대근무',
    '야간근무',
    '탄력근무',
    '외근',
    '상주근무',
    '단기근무',
    '시간선택제',
    '자율근무제',
  ];

  // 희망 재직 기간 옵션
  final List<String> _workPeriodOptions = [
    '1개월',
    '2개월',
    '3개월',
    '4개월',
    '5개월',
    '6개월',
    '1년 이상',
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
  
  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
    _loadCachedData(); // ✅ 캐시에서 데이터 복원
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

    final cacheKey = 'corp_career_input_cache_${corpId}_page3_2';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          selectedJobs = List<String>.from(data['selectedJobs'] ?? []);
          selectedWorkPositions = List<String>.from(data['selectedWorkPositions'] ?? []);
          _selectedCareer = data['career'] ?? "";
          selectedWorkTypes = Set<String>.from(data['selectedWorkTypes'] ?? []);
          _selectedWorkPeriod = data['workPeriod'] ?? "";
          if (data['workDate'] != null && data['workDate'].toString().isNotEmpty) {
            try {
              _selectedWorkDate = DateTime.parse(data['workDate'].toString());
            } catch (e) {
              _selectedWorkDate = null;
            }
          }
          _selectedWorkPay = data['workPay'] ?? "";
          stepIndex = data['stepIndex'] ?? 0;
          selectedCategoryInitial = data['selectedCategoryInitial'];
        });
        debugPrint('📥 캐시 복원 완료 (corp_page3_2): $cacheKey');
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

    final cacheKey = 'corp_career_input_cache_${corpId}_page3_2';
    final data = {
      'selectedJobs': selectedJobs,
      'selectedWorkPositions': selectedWorkPositions,
      'career': _selectedCareer,
      'selectedWorkTypes': selectedWorkTypes.toList(),
      'workPeriod': _selectedWorkPeriod,
      'workDate': _selectedWorkDate?.toIso8601String() ?? "",
      'workPay': _selectedWorkPay,
      'stepIndex': stepIndex,
      'selectedCategoryInitial': selectedCategoryInitial,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (corp_page3_2): $cacheKey');
  }

  void setData(Map<String, dynamic> jobPref) {
    setState(() {
      selectedJobs = parseList(jobPref['jobs']);
      selectedWorkPositions = parseList(jobPref['work_positions']);
      _selectedCareer = jobPref['career']?.toString() ?? "";
      selectedWorkTypes = Set<String>.from(parseList(jobPref['work_types']));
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
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("로그인이 필요합니다.")),
      );
      print("유저 ID 없음 - 데이터 저장 중단");
      return;
    }

    final Map<String, dynamic> jobData = {
      'corpId': corpId,
      'jobs': selectedJobs,
      'work_positions': selectedWorkPositions,
      'career': _selectedCareer,
      'work_types': selectedWorkTypes.toList(),
      'period': _selectedWorkPeriod,
      'date': _selectedWorkDate != null 
          ? "${_selectedWorkDate!.year}-${_selectedWorkDate!.month.toString().padLeft(2, '0')}-${_selectedWorkDate!.day.toString().padLeft(2, '0')}"
          : "",
      'pay': _selectedWorkPay,
    };

    try {
      final response = await http.post(
        Uri.parse('https://api.itlab.io.kr/corp_career_input3/saveWorkConditions'),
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
      const initials = ['ㄱ', 'ㄲ', 'ㄴ', 'ㄷ', 'ㄸ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅃ', 'ㅅ', 'ㅆ', 'ㅇ', 'ㅈ', 'ㅉ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ'];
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
    
    const initialOrder = ['ㄱ', 'ㄲ', 'ㄴ', 'ㄷ', 'ㄸ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅃ', 'ㅅ', 'ㅆ', 'ㅇ', 'ㅈ', 'ㅉ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ'];
    final sortedInitials = availableInitials.toList()..sort((a, b) {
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
                  color: isSelected 
                      ? const Color(0xFFEAB349) 
                      : Colors.grey,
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
        return _buildJobCategoryStep();
      case 1:
        return _buildWorkPositionStep();
      case 2:
        return _buildCareerStep();
      case 3:
        return _buildWorkTypeStep();
      case 4:
        return _buildWorkPeriodStep();
      case 5:
        return _buildWorkDateStep();
      case 6:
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
          '구인 직종을 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        
        if (selectedMainCategory == null) ...[
          _buildInitialFilter(
            items: jobData.keys.toList(),
            selectedInitial: selectedCategoryInitial,
            onInitialSelected: (initial) {
              setState(() {
                selectedCategoryInitial = initial;
              });
              _saveCachedData();
            },
          ),
          SizedBox(height: 16.h),
          ...jobData.keys
              .where((category) {
                if (selectedCategoryInitial == null) return true;
                return getInitialConsonant(category) == selectedCategoryInitial;
              })
              .map((category) {
                return _buildCheckboxItem(
                  label: category,
                  isSelected: false,
                  onTap: () {
                    setState(() {
                      selectedMainCategory = category;
                      selectedCategoryInitial = null;
                    });
                    _saveCachedData();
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
              _saveCachedData();
            },
          ),
          SizedBox(height: 16.h),
          ...(jobData[selectedMainCategory!] ?? [])
              .where((job) {
                if (selectedCategoryInitial == null) return true;
                return getInitialConsonant(job) == selectedCategoryInitial;
              })
              .map((job) {
                final isSelected = selectedJobs.contains(job);
                return _buildCheckboxItem(
                  label: job,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        selectedJobs.remove(job);
                      } else {
                        // 최대 3개까지 선택 가능
                        // 최대 3개까지 선택 가능
                        if (selectedJobs.length < 3) {
                          selectedJobs.add(job);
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
      ],
    );
  }

  // 스텝 1: 직책 선택
  Widget _buildWorkPositionStep() {
    return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
        Text(
          '직책을 선택해주세요! (최대 3개)',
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
              _saveCachedData();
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
          '경력 유무를 선택해주세요!',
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
              _saveCachedData();
            },
          );
        }),
      ],
    );
  }
  
  // 스텝 3: 근무 형태 선택
  Widget _buildWorkTypeStep() {
    return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
        Text(
          '근무 형태를 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._workTypeOptions.map((workType) {
          final isSelected = selectedWorkTypes.contains(workType);
          return _buildCheckboxItem(
            label: workType,
            isSelected: isSelected,
            onTap: () {
                  setState(() {
                if (isSelected) {
                  selectedWorkTypes.remove(workType);
                } else {
                  if (selectedWorkTypes.length < 4) {
                    selectedWorkTypes.add(workType);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('최대 4개까지 선택 가능합니다.')),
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

  // 스텝 4: 희망 재직 기간 선택
  Widget _buildWorkPeriodStep() {
    return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
        Text(
          '희망 재직 기간을 선택해주세요!',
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
              _saveCachedData();
            },
          );
        }),
      ],
    );
  }

  // 스텝 5: 출근 가능 날짜 선택 (캘린더)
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
                  final prevMonth = DateTime(currentDate.year, currentDate.month - 1);
                  if (prevMonth.isAfter(firstDay) || isSameDay(prevMonth, firstDay)) {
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
                  final nextMonth = DateTime(currentDate.year, currentDate.month + 1);
                  if (nextMonth.isBefore(lastDay) || isSameDay(nextMonth, lastDay)) {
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
            return !day.isBefore(DateTime.now().subtract(const Duration(days: 1)));
          },
          onDaySelected: (selected, focused) {
            // 과거 날짜는 선택 불가
            if (selected.isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
              return;
            }
            setState(() {
              _selectedWorkDate = selected;
            });
            _saveCachedData();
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

  // 스텝 6: 급여 선택
  Widget _buildPayStep() {
    return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
        Text(
          '급여를 선택해주세요!',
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
              _saveCachedData();
            },
          );
        }),
      ],
    );
  }

  // 년도 선택 팝업
  Future<void> _showYearPicker() async {
    final currentYear = (_selectedWorkDate ?? DateTime.now()).year;
    final firstDay = DateTime.now();
    final lastDay = DateTime.now().add(const Duration(days: 365));
    final years = List.generate(
      lastDay.year - firstDay.year + 1,
      (i) => lastDay.year - i,
    );
    
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _YearMonthPicker(
        title: '년도 선택',
        items: years.map((y) => '$y년').toList(),
        selectedIndex: years.contains(currentYear) ? years.indexOf(currentYear) : 0,
        values: years,
        onSelected: (index) => years[index],
      ),
    );

    if (selected != null && mounted) {
      final currentDate = _selectedWorkDate ?? DateTime.now();
      final newDate = DateTime(selected, currentDate.month, currentDate.day);
      final safeDate = newDate.isBefore(firstDay)
          ? DateTime(selected, 1, 1)
          : (newDate.isAfter(lastDay) ? lastDay : newDate);
      
                        setState(() {
        _selectedWorkDate = safeDate;
      });
      _saveCachedData();
    }
  }

  // 월 선택 팝업
  Future<void> _showMonthPicker() async {
    final currentMonth = (_selectedWorkDate ?? DateTime.now()).month;
    final months = List.generate(12, (i) => i + 1);
    
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _YearMonthPicker(
        title: '월 선택',
        items: months.map((m) => '$m월').toList(),
        selectedIndex: currentMonth - 1,
        values: months,
        onSelected: (index) => months[index],
      ),
    );

    if (selected != null && mounted) {
      final currentDate = _selectedWorkDate ?? DateTime.now();
      setState(() {
        _selectedWorkDate = DateTime(currentDate.year, selected, currentDate.day);
      });
      _saveCachedData();
    }
  }

  // 업직종 관련 경험 팝업 표시
  void _showJobExperiencePopup() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId') ?? '';
    
    showCheckPointPopupWithButtons(
      context,
      userId: corpId, // corpId를 userId 파라미터로 전달 (팝업에서 사용하지 않을 수도 있음)
      onNoTap: () async {
        // 아니오: jobExperience를 빈 배열로 저장하고 5_select_target_personality.dart로 이동
        final prefs = await SharedPreferences.getInstance();
        final corpId = prefs.getString('corpId');
        if (corpId != null && corpId.isNotEmpty) {
          final cacheKey = 'corp_career_input_cache_${corpId}_page4';
          final data = {
            'jobExperience': <String>[], // 빈 배열
            'mbtiEnergy': 0,
            'mbtiPerception': 0,
            'mbtiJudgment': 0,
            'mbtiPlanning': 0,
            'appealList': <String>[],
            'stepIndex': 0, // MBTI 스텝으로 시작
          };
          await prefs.setString(cacheKey, jsonEncode(data));
          debugPrint('💾 업직종 관련 경험 팝업 - 아니오 선택, 캐시 저장 완료');
        }
        
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => const CorpCareerInputKeyWord(),
            ),
          );
        }
      },
      onYesTap: () async {
        // 예: jobExperience를 빈 배열로 저장하고 5_select_target_personality.dart로 이동
        final prefs = await SharedPreferences.getInstance();
        final corpId = prefs.getString('corpId');
        if (corpId != null && corpId.isNotEmpty) {
          final cacheKey = 'corp_career_input_cache_${corpId}_page4';
          final data = {
            'jobExperience': <String>[], // 빈 배열 (나중에 입력받을 수 있음)
            'mbtiEnergy': 0,
            'mbtiPerception': 0,
            'mbtiJudgment': 0,
            'mbtiPlanning': 0,
            'appealList': <String>[],
            'stepIndex': 0, // MBTI 스텝으로 시작
          };
          await prefs.setString(cacheKey, jsonEncode(data));
          debugPrint('💾 업직종 관련 경험 팝업 - 예 선택, 캐시 저장 완료');
        }
        
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => const CorpCareerInputKeyWord(),
            ),
          );
        }
      },
      yesButtonText: '네!',
      title: '지원자가 선택한 직종에 대한 경험이 있는걸 선호하시나요?',
    );
  }

  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        return selectedJobs.isNotEmpty;
      case 1:
        return selectedWorkPositions.isNotEmpty;
      case 2:
        return _selectedCareer.isNotEmpty;
      case 3:
        return selectedWorkTypes.isNotEmpty;
      case 4:
        return _selectedWorkPeriod.isNotEmpty;
      case 5:
        return _selectedWorkDate != null;
      case 6:
        return _selectedWorkPay.isNotEmpty;
      default:
        return false;
    }
  }

  // 다음 스텝으로 이동
  void _nextStep() {
    if (!_isNextButtonEnabled) return;
    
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
      _saveCachedData();
      return;
    }
    
    if (stepIndex < 6) {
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
      _saveCachedData();
    }
  }

  // 이전 스텝으로 이동
  void _previousStep() async {
    if (stepIndex == 0 && selectedMainCategory != null) {
      setState(() {
        selectedMainCategory = null;
        selectedCategoryInitial = null;
      });
      _saveCachedData();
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
      _saveCachedData();
    } else {
      await _saveCachedData();
      final prefs = await SharedPreferences.getInstance();
                              final corpId = prefs.getString('corpId');
                              if (corpId != null && corpId.isNotEmpty) {
                                await prefs.setString(
            'corp_career_input_progress_$corpId', 'corp_3');
                                debugPrint('📍 진행 상태 되돌림: corp_3');
                              }

                              if (mounted) {
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => CorpCareerInputTarget(),
                                  ),
                                );
                              }
    }
  }

  Widget _buildBottomButton() {
    final isLastStep = stepIndex == 6;
    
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
                              
                              await _saveJobData();

                              final prefs = await SharedPreferences.getInstance();
                              final corpId = prefs.getString('corpId');
                              if (corpId != null && corpId.isNotEmpty) {
                                await prefs.setString(
                                    'corp_career_input_progress_$corpId', 'corp_4');
                                debugPrint('📍 진행 상태 저장: corp_4');
                              }

                              setState(() {
                                _isSaving = false;
                              });

                              if (mounted) {
                                // 체크포인트 팝업 표시
                                _showJobExperiencePopup();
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

class _YearMonthPickerState extends State<_YearMonthPicker> with TickerProviderStateMixin {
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
          border: isSelected ? Border.all(
            color: Colors.grey.shade300,
            width: 1,
          ) : null,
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
