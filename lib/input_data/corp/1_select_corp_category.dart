// corp_career_input1.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '0_upload_shape.dart'; // 이전 페이지
import '2_input_self_introduce.dart'; // 다음 페이지
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CorpCareerInput extends StatefulWidget {
  final String corpId; // ✅ corpId 필드 추가
  const CorpCareerInput({Key? key, required this.corpId}) : super(key: key);

  @override
  // State 클래스 이름을 public으로 변경
  CorpCareerInputState createState() => CorpCareerInputState();
}

class CorpCareerInputState extends State<CorpCareerInput> with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex = 0; // 0: 업종, 1: 직원수, 2: 매출, 3: 사내복지, 4: 정기 휴무일
  
  List<String> selectedJobs = []; // 선택된 업직종 목록
  String selectedemployee = "";
  String selectedsales = "";
  List<String> selectedWorkBenefits = []; // 사내복지 (모든 카테고리 통합)
  List<String> selectedWorkHolidays = []; // 정기 휴무일

  bool _isSaving = false;
  final int groupLimit = 2;

  List<Map<String, String?>> CorpData = [];
  
  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;
  
  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};
  
  // 업종 카테고리 데이터 (99_job_category_data.dart에서 가져옴)
  Map<String, List<String>> _jobCategories = {};
  
  // 업종 선택 관련
  String? _selectedMainCategory; // 선택된 메인 카테고리
  String? _selectedCategoryInitial; // 선택된 카테고리 초성 필터
  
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
  
  // 휴무일 옵션 (6_select_target_type.dart에서 가져옴)
  final List<String> _holidayOptions = [
    "주5일 근무 (토·일 휴무)", "격주 토요일 근무", "월 2회 토요일 휴무",
    "주6일 근무 (일요일 휴무)", "탄력근무/스케줄근무", "교대근무 (2교대/3교대)",
    "시차출퇴근제", "기타 (회사내규에 따름)"
  ];
  
  // 복지 카테고리별 옵션 (6_select_target_type.dart에서 가져옴, 모든 카테고리 통합)
  final Map<String, List<String>> _benefitCategories = {
    "급여, 성과": [
      "인센티브제", "성과급", "연봉 인상제", "퇴직금", "명절 상여금",
      "장기근속 포상", "연말 보너스", "우수사원 포상", "직무능력급", "스톡옵션"
    ],
    "근무 환경": [
      "주5일 근무", "탄력근무제", "재택근무", "시차출퇴근제", "야근수당 지급",
      "휴게공간/카페테리아", "자율복장", "사내식당/구내식당", "휴게실/수면실", "4대 보험"
    ],
    "휴가, 정기 휴일": [
      "연차/월차", "반차 제도", "리프레시 휴가", "생일 휴가", "경조사 휴가",
      "출산/육아 휴가", "가족돌봄 휴가", "공가 제도", "장기근속 휴가"
    ],
    "생활, 복지": [
      "기숙사 제공", "사택 지원", "주거 보조금", "교통비 지원", "자녀 학자금 지원",
      "통신비 지원", "식대·간식", "차량유지비 지원", "건강검진", "의료비 지원"
    ],
    "교육, 성장": [
      "직무 교육비 지원", "도서비 지원", "자격증 취득 지원", "외국어 교육", "멘토링 제도",
      "사내 세미나", "컨퍼런스 참가비 지원", "교육휴가", "리더십 교육", "교육·도서비"
    ],
    "문화, 행사": [
      "워크샵/MT", "체육대회", "사내 동호회", "생일 파티", "명절 선물",
      "가족 초청 행사", "사내 행사(송년회, 창립기념일 등)", "문화생활 지원", "영화 관람 지원"
    ],
    "복지 포인트": [
      "복지 포인트", "자율 복지비", "사내몰 포인트", "선물카드 제공",
      "복지포인트로 문화/여가 사용", "연 1회 포상 포인트 지급"
    ]
  };
  
  // 모든 복지 옵션을 하나의 리스트로 통합
  List<String> get _allBenefitOptions {
    return _benefitCategories.values.expand((list) => list).toList();
  }

  void setData(Map<String, dynamic> jobPref) {
    setState(() {
      selectedJobs = parseList(jobPref['category']);
      String rawDate = jobPref['employee']?.toString() ?? "";
      selectedemployee =
          rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
      selectedsales = jobPref['sales']?.toString() ?? "";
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

    /* 🎯 값이 있는 항목만 Map에 담기 */
    final jobData = {
      'corpId': corpId,
      'category': selectedJobs.join(','), // 업종 → 문자열
      'employee': selectedemployee, // ex) "10명 이상"
      'sales': selectedsales, // ex) "30억 이상"
    };

    debugPrint("📤 전송할 데이터 (corp_information): $jobData");

    try {
      // 1. corp_information 저장
      final response1 = await http.post(
        Uri.parse(
            'https://api.itlab.io.kr/corp_career_input1/saveCorpInformation'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(jobData),
      );

      if (response1.statusCode == 200) {
        print("기업 정보 저장 성공!");
      } else {
        print("기업 정보 저장 실패: ${response1.body}");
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
        debugPrint("📤 전송할 데이터 (corp_target): $workConditionsData");
        
        final response2 = await http.post(
          Uri.parse('https://api.itlab.io.kr/corp_career_input3/saveWorkConditions'),
          headers: {
            'Content-Type': 'application/json',
          },
          body: jsonEncode(workConditionsData),
        );

        if (response2.statusCode == 200) {
          print("근무 조건 저장 성공!");
        } else {
          print("근무 조건 저장 실패: ${response2.body}");
        }
      }

      if (response1.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("기업 정보가 저장되었습니다.")),
        );
      } else {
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

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
    _loadJobCategories(); // 업종 카테고리 데이터 로드
    _loadCachedData(); // ✅ 캐시에서 데이터 복원
  }
  
  // 업종 카테고리 데이터 로드 (99_job_category_data.dart에서 가져옴)
  void _loadJobCategories() {
    _jobCategories = {
      "농업/임업/어업": [
        "농산물 재배", "축산업", "낙농업", "양계업", "임업", "벌목", "어업", "양식업", "수산물 가공", "농업 서비스업", "수렵/야생자원 관리"
      ],
      "광업": [
        "석탄 채굴", "금속 광물 채굴", "비금속 광물 채굴", "석유/천연가스 채굴", "광물 탐사", "광산 개발"
      ],
      "제조업": [
        "식품 제조", "음료 제조", "섬유/의류 제조", "목재/가구 제조", "화학제품 제조", "의약품 제조", "고무/플라스틱 제품", "비금속 광물제품", "금속가공/판금/용접", "반도체 제조", "기계/전자부품 제조", "중공업/플랜트 제조", "자동차/운송장비 제조", "정밀기기 제조", "인쇄/출판 제조"
      ],
      "전기/가스/에너지": [
        "전력 공급", "가스 공급", "증기/냉난방 공급", "에너지 개발", "신재생에너지 사업", "발전소 운영", "송배전 관리"
      ],
      "수도/폐기물/재활용": [
        "상하수도 관리", "폐기물 수거/처리", "재활용 처리", "환경 정화", "원료 재생", "환경 측정/수질 관리"
      ],
      "건설업": [
        "주거용 건축", "비주거용 건축", "토목공사", "전기공사업", "설비공사업", "통신공사업", "소방시설 공사", "인테리어 시공", "조경/정원", "도로/교량 공사", "건축 설계", "기술 감리", "전문건설업"
      ],
      "도매/소매업": [
        "유통업", "도매업(B2B)", "소매점", "마트/편의점", "온라인 쇼핑몰", "전통시장", "자동차 판매", "생활용품 판매", "의류/패션 소매", "가전제품 판매", "프랜차이즈 본사", "중고거래/리셀"
      ],
      "운수/창고": [
        "택배/운송", "물류창고", "버스/택시 운송", "화물운송", "항공운송", "해운업", "물류 대행", "창고 보관", "배송 서비스", "퀵서비스/라스트마일"
      ],
      "숙박/음식점업": [
        "호텔/리조트", "모텔/게스트하우스", "식당/음식점", "카페/커피숍", "패스트푸드", "한식/중식/양식", "배달전문점", "푸드트럭", "제과점/베이커리"
      ],
      "정보통신업": [
        "소프트웨어 개발", "웹서비스/플랫폼", "모바일 앱 개발", "게임 개발", "통신서비스", "데이터센터 운영", "IT 컨설팅", "정보보안 서비스", "AI/데이터 분석", "클라우드/인프라", "시스템통합(SI)"
      ],
      "출판/영상/방송통신": [
        "출판/인쇄", "신문/잡지", "방송국/케이블방송", "영상 제작", "OTT/온라인 콘텐츠", "라디오/팟캐스트 제작", "미디어 편집/제작"
      ],
      "금융/보험업": [
        "은행", "증권", "보험", "카드/캐피탈", "대출/리스", "핀테크", "자산운용", "투자 자문", "신용조회", "여신/대부업"
      ],
      "부동산업": [
        "부동산 매매", "임대업", "중개업", "분양대행", "건물 관리", "부동산 컨설팅", "상가/오피스 임대", "토지 개발", "임대관리 대행", "공유오피스 운영"
      ],
      "전문/과학/기술서비스": [
        "엔지니어링", "건축설계", "연구개발(R&D)", "디자인", "법률/회계 서비스", "광고/마케팅", "컨설팅", "특허/지식재산", "기술검사/시험", "시장조사/리서치"
      ],
      "사업지원/임대서비스": [
        "인력파견", "청소/시설관리", "보안경비", "콜센터 운영", "렌털/임대 서비스", "사업대행", "사무지원", "기계장비 임대", "아웃소싱 대행"
      ],
      "교육서비스업": [
        "유아교육", "학교교육", "학원", "직업훈련", "온라인교육", "예체능 교육", "자격증 교육", "교육 컨설팅", "방과후 교육", "기업 e러닝"
      ],
      "보건/사회복지": [
        "병원/의원", "치과/한의원", "약국", "간호/요양", "요양병원", "사회복지시설", "재활센터", "심리상담", "응급의료", "방문간호"
      ],
      "예술/스포츠/여가": [
        "공연예술", "영화/방송", "체육시설", "스포츠 강습", "여행업", "이벤트/행사", "레저/캠핑", "문화센터", "콘텐츠 제작", "크리에이터/유튜브"
      ],
      "공공행정/국방/사회보장": [
        "정부기관", "지자체", "경찰/소방", "공공행정서비스", "군부대/국방", "공기업/공공기관", "사회보장 행정"
      ],
      "협회/단체/종교": [
        "비영리단체(NGO)", "사회단체", "직능단체/협회", "노동조합", "종교단체(교회/성당/사찰)", "시민단체"
      ],
      "개인/기타서비스": [
        "미용/헤어", "세탁/수선", "수리/A/S", "방문수리", "사진관", "웨딩/행사", "장례서비스", "반려동물 서비스", "청소/가사 서비스", "렌탈 관리", "자동차 세차/광택"
      ],
    };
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

    final cacheKey = 'corp_career_input_cache_${corpId}_page1';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          selectedJobs = List<String>.from(data['selectedJobs'] ?? []);
          selectedemployee = data['selectedemployee'] ?? "";
          selectedsales = data['selectedsales'] ?? "";
          selectedWorkBenefits = List<String>.from(data['selectedWorkBenefits'] ?? []);
          selectedWorkHolidays = List<String>.from(data['selectedWorkHolidays'] ?? []);
          stepIndex = data['stepIndex'] ?? 0;
          _selectedMainCategory = data['selectedMainCategory'];
          _selectedCategoryInitial = data['selectedCategoryInitial'];
        });
        debugPrint('📥 캐시 복원 완료 (corp_page1): $cacheKey');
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

    final cacheKey = 'corp_career_input_cache_${corpId}_page1';
    final data = {
      'selectedJobs': selectedJobs,
      'selectedemployee': selectedemployee,
      'selectedsales': selectedsales,
      'selectedWorkBenefits': selectedWorkBenefits,
      'selectedWorkHolidays': selectedWorkHolidays,
      'stepIndex': stepIndex,
      'selectedMainCategory': _selectedMainCategory,
      'selectedCategoryInitial': _selectedCategoryInitial,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (corp_page1): $cacheKey');
  }
  
  // 한글 초성 추출 함수
  String getInitialConsonant(String text) {
    if (text.isEmpty) return '';
    final firstChar = text[0];
    final code = firstChar.codeUnitAt(0);
    
    // 한글 유니코드 범위: AC00(가) ~ D7A3(힣)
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
    // 실제로 존재하는 초성만 추출
    final Set<String> availableInitials = {};
    for (final item in items) {
      final initial = getInitialConsonant(item);
      if (initial.isNotEmpty) {
        availableInitials.add(initial);
      }
    }
    
    // 초성을 정렬 (ㄱ, ㄴ, ㄷ, ㄹ, ㅁ, ㅂ, ㅅ, ㅇ, ㅈ, ㅊ, ㅋ, ㅌ, ㅍ, ㅎ 순서)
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

  Future<void> saveJobData() async {
    await _saveJobData();
  }

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildCategoryStep();
      case 1:
        return _buildEmployeeStep();
      case 2:
        return _buildSalesStep();
      case 3:
        return _buildWorkBenefitsStep();
      case 4:
        return _buildWorkHolidaysStep();
      default:
        return const SizedBox.shrink();
    }
  }
  
  // 스텝 0: 업종 선택 (메인 카테고리 → 서브 아이템)
  Widget _buildCategoryStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '현재 기업의 업종을 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        
        // 메인 카테고리 선택
        if (_selectedMainCategory == null) ...[
          // 메인 카테고리 초성 필터
          _buildInitialFilter(
            items: _jobCategories.keys.toList(),
            selectedInitial: _selectedCategoryInitial,
            onInitialSelected: (initial) {
              setState(() {
                _selectedCategoryInitial = initial;
              });
              _saveCachedData();
            },
          ),
          SizedBox(height: 16.h),
          // 초성 필터 적용된 메인 카테고리 목록
          ..._jobCategories.keys
              .where((category) {
                if (_selectedCategoryInitial == null) return true;
                return getInitialConsonant(category) == _selectedCategoryInitial;
              })
              .map((category) {
                return _buildCheckboxItem(
                  label: category,
                  isSelected: false,
                  onTap: () {
                    setState(() {
                      _selectedMainCategory = category;
                      _selectedCategoryInitial = null; // 서브 화면에서는 초성 필터 초기화
                    });
                    _saveCachedData();
                  },
                );
              }),
        ] else ...[
          // 서브 아이템 선택 (직종)
          Text(
            _selectedMainCategory!,
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
              color: Colors.black,
            ),
          ),
          SizedBox(height: 8.h),
          // 서브 아이템 초성 필터
          _buildInitialFilter(
            items: _jobCategories[_selectedMainCategory!] ?? [],
            selectedInitial: _selectedCategoryInitial,
            onInitialSelected: (initial) {
                  setState(() {
                _selectedCategoryInitial = initial;
              });
              _saveCachedData();
            },
          ),
          SizedBox(height: 16.h),
          // 초성 필터 적용된 서브 아이템 목록
          ...(_jobCategories[_selectedMainCategory!] ?? [])
              .where((job) {
                if (_selectedCategoryInitial == null) return true;
                return getInitialConsonant(job) == _selectedCategoryInitial;
              })
              .map((job) {
                final isSelected = selectedJobs.contains(job);
                return _buildCheckboxItem(
                  label: job,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        // 이미 선택된 것이면 선택 해제
                        selectedJobs.remove(job);
                      } else {
                        // 1개만 선택 가능하므로 이전 선택을 모두 제거하고 새로 선택
                        selectedJobs.clear();
                        selectedJobs.add(job);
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
  
  // 스텝 1: 직원 수 선택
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
              _saveCachedData();
            },
          );
        }),
      ],
    );
  }
  
  // 스텝 2: 매출액 선택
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
              _saveCachedData();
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
          '사내복지를 선택해주세요!',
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
              _saveCachedData();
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
        // 업종은 선택사항이지만, 최소 1개는 선택하도록 권장
        return true; // 선택사항이므로 항상 활성화
      case 1:
        return selectedemployee.isNotEmpty;
      case 2:
        return selectedsales.isNotEmpty;
      case 3:
        return true; // 사내복지는 선택사항
      case 4:
        return true; // 정기 휴무일은 선택사항
      default:
        return false;
    }
  }
  
  // 다음 스텝으로 이동
  void _nextStep() {
    if (stepIndex == 0 && _selectedMainCategory != null) {
      // 서브 화면에서 다음 버튼을 누르면 메인 카테고리로 돌아가고 다음 스텝으로 이동
      setState(() {
        _selectedMainCategory = null;
        _selectedCategoryInitial = null;
        stepIndex++; // 다음 스텝(직원 수)으로 이동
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
      _saveCachedData();
    }
  }
  
  // 이전 스텝으로 이동
  void _previousStep() async {
    if (stepIndex == 0 && _selectedMainCategory != null) {
      // 업종 선택 중이면 메인 카테고리로 돌아가기
      setState(() {
        _selectedMainCategory = null;
        _selectedCategoryInitial = null;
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
      // 첫 번째 스텝에서 뒤로 버튼을 누르면 이전 페이지로 이동
      await _saveCachedData();
                        final prefs = await SharedPreferences.getInstance();
                        final corpId = prefs.getString('corpId');
                        if (corpId != null && corpId.isNotEmpty) {
                          await prefs.setString(
                              'corp_career_input_progress_$corpId', 'corp_0');
                          debugPrint('📍 진행 상태 되돌림: corp_0');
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
              child: SizedBox(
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

                        // ✅ 경력 입력 진행 상태 저장
                        final prefs = await SharedPreferences.getInstance();
                        final corpId = prefs.getString('corpId');
                        if (corpId != null && corpId.isNotEmpty) {
                          await prefs.setString(
                              'corp_career_input_progress_$corpId', 'corp_2');
                          debugPrint('📍 진행 상태 저장: corp_2');
                        }

                        if (mounted) {
                          Navigator.of(context)
                                    .push(_createCardRoute());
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
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          stepIndex == 4 ? "저장" : "다음",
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
                    "기업 정보를 입력해주세요!",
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

  /// 카드 회전 애니메이션이 포함된 라우트
  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 700),
      pageBuilder: (context, animation, secondaryAnimation) =>
          CorpCareerInputData(corpId: widget.corpId), // 이동할 다음 페이지 (corp_2)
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
