import 'package:flutter/material.dart';
import '2_input_career.dart'; // ✅ 추가: 경력 입력 페이지 (뒤로가기용)
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../components/top_navigation_bar_nomal_form.dart';
import '4_select_work_type.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class UserCareerInputJob extends StatefulWidget {
  final bool isEditMode;
  final Map<String, dynamic>? existingData;
  final int? popupType; // ✅ 팝업 타입 (1: 이미지, 2: 소개, 3: 필수)

  const UserCareerInputJob({
    Key? key,
    this.isEditMode = false,
    this.existingData,
    this.popupType, // ✅ 팝업 타입 추가
  }) : super(key: key);

  @override
  UserCareerInputJobState createState() => UserCareerInputJobState();
}

class UserCareerInputJobState extends State<UserCareerInputJob>
    with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex = 0; // 0: 근무위치, 1: 구직직종

  List<String> selectedLocations = []; // 선택된 위치 목록 (대분류 > 소분류 형식)
  List<String> selectedJobs = []; // 선택된 업직종 목록
  bool _isSaving = false;

  // 근무위치 선택 상태
  String? selectedMainLocation; // 선택된 대분류
  String? selectedLocationInitial; // 선택된 초성 필터 (근무위치 대분류)
  String? selectedSubLocationInitial; // 선택된 초성 필터 (근무위치 소분류)

  // 구직직종 선택 상태
  String? selectedMainJob; // 선택된 대분류
  String? selectedJobInitial; // 선택된 초성 필터 (구직직종 대분류)
  String? selectedSubJobInitial; // 선택된 초성 필터 (구직직종 소분류)

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;

  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};

  // 근무위치 데이터 (대분류 > 소분류)
  final Map<String, List<String>> locationData = {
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
    '충청북도': [
      '청주시',
      '충주시',
      '제천시',
      '보은군',
      '옥천군',
      '영동군',
      '증평군',
      '진천군',
      '괴산군',
      '음성군',
      '단양군'
    ],
  };

  // 구직직종 데이터 (대분류 > 소분류)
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

  void setData(Map<String, dynamic> jobPref) {
    setState(() {
      selectedLocations = parseList(jobPref['locations']);
      selectedJobs = parseList(jobPref['jobs']);
    });
  }

  List<String> parseList(dynamic raw) {
    try {
      // JSON 문자열이면 디코드
      if (raw is String) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e.toString().trim()).toList();
          }
        } catch (_) {
          // 쉼표로만 나눈 일반 문자열로 처리
          return raw.split(',').map((e) => e.trim()).toList();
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
            .toList();
      }
    } catch (e) {
      // parseList 오류 처리
    }

    return [];
  }

  Future<void> _saveJobData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    // '>' 표기를 공백으로 변경
    final formattedLocations =
        selectedLocations.map((loc) => loc.replaceAll(' > ', ' ')).toList();
    final formattedJobs =
        selectedJobs.map((job) => job.replaceAll(' > ', ' ')).toList();

    final jobData = {
      'userId': userId,
      'locations': formattedLocations,
      'jobs': formattedJobs,
    };

    try {
      final response = await http.post(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/user_career_input2/saveJobData'), // TODO: 프로덕션 배포 시 변경
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(jobData),
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("근무 정보가 저장되었습니다.")),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("저장에 실패했습니다: ${response.statusCode}")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  Map<String, dynamic> getJobPreferences() {
    return {
      "locations": selectedLocations,
      "jobs": selectedJobs,
    };
  }

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    _loadDataFromDB(); // ✅ DB에서 데이터 복원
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
    // 수정 모드이고 existingData가 있으면 우선 사용
    if (widget.isEditMode && widget.existingData != null) {
      try {
        final data = widget.existingData!;
        setState(() {
          selectedLocations = parseList(data['locations'] ?? []);
          selectedJobs = parseList(data['jobs'] ?? []);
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

    // DB에서 직종/위치 데이터 조회
    try {
      final response = await http.get(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/user_career_input2/getJobData/$userId'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['ok'] == true && json['data'] != null) {
          final data = json['data'];
          if (mounted) {
            setState(() {
              selectedLocations = List<String>.from(data['locations'] ?? []);
              selectedJobs = List<String>.from(data['jobs'] ?? []);
              // stepIndex는 0으로 초기화 (첫 번째 스텝부터 시작)
              stepIndex = 0;
            });
          }
        }
      }
    } catch (e) {
      // DB 조회 오류 처리
    }

    // 진행 상태 복원 (페이지 이동용)
    final progressState = prefs.getString('job_category_progress_$userId');
    if (progressState == 'job_1') {
      setState(() {
        stepIndex = 1; // 구직직종 페이지
      });
    }
  }

  /// 캐시에 데이터 저장

  Future<void> saveJobData() async {
    await _saveJobData();
  }

  // 한글 초성 추출 함수
  String getInitialConsonant(String text) {
    if (text.isEmpty) return '';
    final firstChar = text[0];
    final code = firstChar.codeUnitAt(0);

    // 한글 유니코드 범위: AC00(가) ~ D7A3(힣)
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
    // 실제로 존재하는 초성만 추출
    final Set<String> availableInitials = {};
    for (final item in items) {
      final initial = getInitialConsonant(item);
      if (initial.isNotEmpty) {
        availableInitials.add(initial);
      }
    }

    // 초성을 정렬 (ㄱ, ㄴ, ㄷ, ㄹ, ㅁ, ㅂ, ㅅ, ㅇ, ㅈ, ㅊ, ㅋ, ㅌ, ㅍ, ㅎ 순서)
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
        // 전체 버튼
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
        // 초성 버튼들 (실제로 존재하는 초성만 표시)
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
        return _buildLocationStep();
      case 1:
        return _buildJobStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // 스텝 0: 근무위치 선택
  Widget _buildLocationStep() {
    // 대분류 목록 (ㄱ, ㄴ, ㄷ 순서)
    final sortedMainLocations = locationData.keys.toList()..sort();

    // 초성 필터 적용
    final filteredMainLocations = selectedLocationInitial == null
        ? sortedMainLocations
        : sortedMainLocations.where((location) {
            return getInitialConsonant(location) == selectedLocationInitial;
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '[필수]근무 가능한 지역을 선택해주세요!(최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),

        // 선택된 위치 목록 표시
        if (selectedLocations.isNotEmpty) ...[
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: selectedLocations.map((location) {
              return Chip(
                label: Text(
                  location,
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
                    selectedLocations.remove(location);
                  });
                },
              );
            }).toList(),
          ),
          SizedBox(height: 20.h),
        ],

        // 대분류 선택
        Text(
          selectedMainLocation != null
              ? '$selectedMainLocation > 소분류 선택'
              : '대분류',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            fontFamily: 'NotoSansKR',
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 8.h),

        // 초성 필터 (대분류 선택 중이 아닐 때만 표시)
        if (selectedMainLocation == null) ...[
          _buildInitialFilter(
            items: sortedMainLocations,
            selectedInitial: selectedLocationInitial,
            onInitialSelected: (initial) {
              setState(() {
                selectedLocationInitial = initial;
              });
            },
          ),
          SizedBox(height: 16.h),
        ],

        if (selectedMainLocation == null) ...[
          ...filteredMainLocations.map((mainLocation) {
            return _buildCheckboxItem(
              label: mainLocation,
              isSelected: false,
              onTap: () {
                setState(() {
                  selectedMainLocation = mainLocation;
                });
              },
            );
          }),
        ],

        // 소분류 선택
        if (selectedMainLocation != null) ...[
          SizedBox(height: 8.h),
          // 소분류 초성 필터
          _buildInitialFilter(
            items: locationData[selectedMainLocation!] ?? [],
            selectedInitial: selectedSubLocationInitial,
            onInitialSelected: (initial) {
              setState(() {
                selectedSubLocationInitial = initial;
              });
            },
          ),
          SizedBox(height: 16.h),
          // 초성 필터 적용된 소분류 목록
          ...(locationData[selectedMainLocation!] ?? []).where((subLocation) {
            if (selectedSubLocationInitial == null) return true;
            return getInitialConsonant(subLocation) ==
                selectedSubLocationInitial;
          }).map((subLocation) {
            final locationStr = '$selectedMainLocation > $subLocation';
            final isSelected = selectedLocations.contains(locationStr);
            return _buildCheckboxItem(
              label: subLocation,
              isSelected: isSelected,
              onTap: () {
                setState(() {
                  if (isSelected) {
                    selectedLocations.remove(locationStr);
                  } else {
                    // 최대 3개까지만 선택 가능
                    if (selectedLocations.length < 3) {
                      selectedLocations.add(locationStr);
                    } else {
                      // 최대 개수 초과 시 알림
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('근무 가능한 지역은 최대 3개까지 선택 가능합니다.'),
                          duration: Duration(seconds: 2),
                        ),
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

  // 스텝 1: 구직직종 선택
  Widget _buildJobStep() {
    // 대분류 목록 (ㄱ, ㄴ, ㄷ 순서)
    final sortedMainJobs = jobData.keys.toList()..sort();

    // 초성 필터 적용
    final filteredMainJobs = selectedJobInitial == null
        ? sortedMainJobs
        : sortedMainJobs.where((job) {
            return getInitialConsonant(job) == selectedJobInitial;
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '[필수]희망하는 직종을 선택해주세요!(최대 3개)',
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
              return Chip(
                label: Text(
                  job,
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

        // 대분류 선택
        Text(
          selectedMainJob != null ? '$selectedMainJob > 소분류 선택' : '대분류',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            fontFamily: 'NotoSansKR',
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 8.h),

        // 초성 필터 (대분류 선택 중이 아닐 때만 표시)
        if (selectedMainJob == null) ...[
          _buildInitialFilter(
            items: sortedMainJobs,
            selectedInitial: selectedJobInitial,
            onInitialSelected: (initial) {
              setState(() {
                selectedJobInitial = initial;
              });
            },
          ),
          SizedBox(height: 16.h),
        ],

        if (selectedMainJob == null) ...[
          ...filteredMainJobs.map((mainJob) {
            return _buildCheckboxItem(
              label: mainJob,
              isSelected: false,
              onTap: () {
                setState(() {
                  selectedMainJob = mainJob;
                });
              },
            );
          }),
        ],

        // 소분류 선택
        if (selectedMainJob != null) ...[
          SizedBox(height: 8.h),
          // 소분류 초성 필터
          _buildInitialFilter(
            items: jobData[selectedMainJob!] ?? [],
            selectedInitial: selectedSubJobInitial,
            onInitialSelected: (initial) {
              setState(() {
                selectedSubJobInitial = initial;
              });
            },
          ),
          SizedBox(height: 16.h),
          // 초성 필터 적용된 소분류 목록
          ...(jobData[selectedMainJob!] ?? []).where((subJob) {
            if (selectedSubJobInitial == null) return true;
            return getInitialConsonant(subJob) == selectedSubJobInitial;
          }).map((subJob) {
            final jobStr = '$selectedMainJob > $subJob';
            final isSelected = selectedJobs.contains(jobStr);
            return _buildCheckboxItem(
              label: subJob,
              isSelected: isSelected,
              onTap: () {
                setState(() {
                  if (isSelected) {
                    selectedJobs.remove(jobStr);
                  } else {
                    // 최대 3개까지 선택 가능
                    if (selectedJobs.length < 3) {
                      selectedJobs.add(jobStr);
                    } else {
                      // 최대 개수 초과 시 알림
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('희망하는 직종은 최대 3개까지 선택 가능합니다.'),
                          duration: Duration(seconds: 2),
                        ),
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

  // ✅ 팝업 모드에서 필요한 정보만 입력했는지 체크
  bool get _hasPopupRequiredData {
    if (widget.popupType == 3) {
      // 팝업3: 필수 정보 누락 - jobs, locations 정보 필요
      return selectedLocations.isNotEmpty && selectedJobs.isNotEmpty;
    }
    return false;
  }

  // ✅ 팝업 모드에서 완료 버튼 표시 여부
  bool get _shouldShowCompleteButton {
    return widget.popupType == 3 && stepIndex == 1 && _hasPopupRequiredData;
  }

  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        // 근무위치: 소분류가 선택되어 있으면 활성화
        if (selectedMainLocation != null) {
          final hasSelectedSubLocation =
              (locationData[selectedMainLocation!] ?? []).any((subLocation) =>
                  selectedLocations
                      .contains('$selectedMainLocation > $subLocation'));
          return hasSelectedSubLocation;
        }
        return selectedLocations.isNotEmpty;
      case 1:
        // 구직직종: 소분류가 선택되어 있으면 활성화
        if (selectedMainJob != null) {
          final hasSelectedSubJob = (jobData[selectedMainJob!] ?? []).any(
              (subJob) => selectedJobs.contains('$selectedMainJob > $subJob'));
          return hasSelectedSubJob;
        }
        return selectedJobs.isNotEmpty;
      default:
        return false;
    }
  }

  // 다음 스텝으로 이동
  void _nextStep() {
    if (!_isNextButtonEnabled) return;

    // ✅ 팝업 모드일 때는 stepIndex를 증가시키지 않음 (완료 버튼 유지)
    if (widget.popupType == 3 && stepIndex == 1 && _hasPopupRequiredData) {
      // 팝업 모드에서 필요한 정보가 입력되었으면 완료 버튼이 표시되므로 여기서는 아무것도 하지 않음
      return;
    }

    // 소분류 선택 중이면 대분류 초기화하고 다음 스텝으로
    if (stepIndex == 0 && selectedMainLocation != null) {
      setState(() {
        selectedMainLocation = null;
        selectedSubLocationInitial = null; // 소분류 초성 필터 초기화
      });
    } else if (stepIndex == 1 && selectedMainJob != null) {
      setState(() {
        selectedMainJob = null;
        selectedSubJobInitial = null; // 소분류 초성 필터 초기화
      });
    }

    if (stepIndex < 1) {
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
    // 소분류 선택 중이면 대분류로 이동 (체크 해제)
    if (stepIndex == 0 && selectedMainLocation != null) {
      setState(() {
        selectedMainLocation = null;
        selectedSubLocationInitial = null; // 소분류 초성 필터 초기화
      });
      return;
    }

    // 구직직종 소분류 선택 중이면 대분류로 이동 (체크 해제)
    if (stepIndex == 1 && selectedMainJob != null) {
      setState(() {
        selectedMainJob = null;
        selectedSubJobInitial = null; // 소분류 초성 필터 초기화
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
        await prefs.setString('career_input_progress_$userId', 'career_2');
      }

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => UserCareerInput(
              userId: userId ?? '',
              initialStep: 3, // 경력 확인 페이지로 이동
            ),
          ),
        );
      }
    }
  }

  // 하단 버튼
  Widget _buildBottomButton() {
    final isLastStep = stepIndex == 1;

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

                              await _saveJobData();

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

                              final prefs =
                                  await SharedPreferences.getInstance();
                              final userId = prefs.getString('userId');
                              if (userId != null && userId.isNotEmpty) {
                                await prefs.setString(
                                    'career_input_progress_$userId',
                                    'career_2_3');
                              }

                              setState(() {
                                _isSaving = false;
                              });

                              // ✅ 팝업 모드일 때는 데일리 페이지로 돌아감 (jobs, locations 정보만 필요하므로)
                              if (widget.popupType == 3) {
                                if (mounted) {
                                  // 팝업에서 이동한 경우 데일리 페이지로 돌아감
                                  Navigator.of(context).popUntil((route) => route.isFirst || route.settings.name == '/match_card_all_list');
                                }
                                return;
                              }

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
                                    await _saveJobData();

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
    final double navHeight = dynamicTopPadding +
        40.h; // dynamicTopPadding + title area (match_card_all_list와 동일)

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
                          "채용에 도움이 되는 정보를 입력해주세요!",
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
              isScrolled: false, // 내부 그라데이션 비활성화 (별도 그라데이션 오버레이 사용)
              currentStep: 4,
              totalSteps: 8,
            ),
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
          const UserCareerInputJobType(), // 이동할 다음 페이지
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
