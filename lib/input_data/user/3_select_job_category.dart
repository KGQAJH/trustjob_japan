import 'package:flutter/material.dart';
import '2_input_career.dart'; // ✅ 추가: 경력 입력 페이지 (뒤로가기용)
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../components/top_navigation_bar_nomal_form.dart';
import '4_select_work_type.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class UserCareerInputJob extends StatefulWidget {
  const UserCareerInputJob({Key? key}) : super(key: key);

  @override
  UserCareerInputJobState createState() => UserCareerInputJobState();
}

class UserCareerInputJobState extends State<UserCareerInputJob> with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex = 0; // 0: 근무위치, 1: 구직직종
  
  List<String> selectedLocations = []; // 선택된 위치 목록 (대분류 > 소분류 형식)
  List<String> selectedJobs = []; // 선택된 업직종 목록
  bool _isSaving = false;
  
  // 근무위치 선택 상태
  String? selectedMainLocation; // 선택된 대분류
  String? selectedLocationInitial; // 선택된 초성 필터 (근무위치)
  
  // 구직직종 선택 상태
  String? selectedMainJob; // 선택된 대분류
  String? selectedJobInitial; // 선택된 초성 필터 (구직직종)
  
  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;
  
  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};
  
  // 근무위치 데이터 (대분류 > 소분류)
  final Map<String, List<String>> locationData = {
    '강원도': ['강릉시', '원주시', '춘천시'],
    '경기도': ['고양시', '남양주시', '부천시', '성남시 (분당/판교)', '수원시', '시흥시', '안산시', '안양시', '용인시', '의정부시', '평택시', '하남시', '화성시'],
    '경상남도': ['김해시', '양산시', '진주시', '창원시'],
    '경상북도': ['경산시', '구미시', '포항시'],
    '광주광역시': ['광주 동구', '광주 북구', '광주 서구'],
    '대구광역시': ['대구 남구', '대구 달서구', '대구 수성구', '대구 중구'],
    '대전광역시': ['대전 서구', '대전 유성구', '대전 중구'],
    '부산광역시': ['남구', '북구', '서면시', '해운대구'],
    '서울특별시': ['강남구', '강동구', '강북구', '강서구', '관악구', '광진구', '구로구', '금천구', '노원구', '도봉구', '동대문구', '동작구', '마포구', '서대문구', '서초구', '성동구', '성북구', '송파구', '양천구', '영등포구', '용산구', '은평구', '종로구', '중구', '중량구'],
    '세종특별자치시': ['고운동', '새롬동', '종촌동'],
    '울산광역시': ['울산 남구', '울산 중구'],
    '인천광역시': ['남동구', '부평구', '송도시', '연수구'],
    '전라남도': ['목포시', '순천시', '여수시'],
    '전라북도': ['군산시', '익산시', '전주시'],
    '제주특별자치도': ['서귀포시', '제주시'],
    '충청남도': ['공주시', '서산시', '아산시'],
    '충청북도': ['제천시', '천안시', '청주시', '충주시'],
  };
  
  // 구직직종 데이터 (대분류 > 소분류)
  final Map<String, List<String>> jobData = {
    '서비스직': ['매장관리/판매', '유통/물류', '고객서비스/상담', '미용/뷰티', '음식/조리', '숙박/여행', '레저/스포츠', '이벤트/프로모션'],
    '사무직': ['경영/기획/전략', '인사/총무/교육', '회계/재무/세무', '마케팅/광고/홍보', '법무/특허'],
    '생산/기술직': ['제조/생산/조립', '품질관리/검사', '설비/보전/정비', '안전관리'],
    'IT/개발': ['웹개발', '앱개발', '게임개발', 'DB/네트워크/보안', 'HW/임베디드', 'IT운영/지원'],
    '디자인': ['그래픽디자인', '웹/모바일디자인', '제품/산업디자인', '영상/편집', '패션디자인', '인테리어디자인'],
    '영업/판매': ['영업관리/지원', '기술영업', '영업기획/전략', '텔레마케팅'],
    '건설/건축': ['건축설계/감리', '토목설계/감리', '현장관리/시공', '건설기술/안전관리'],
    '의료/보건': ['의료/간호', '보건/위생', '제약/식품', '의료기기'],
    '교육': ['유치원/초등교육', '중등교육', '고등교육', '학원강사', '기업교육/강사'],
    '미디어': ['방송/연예', '출판/편집', '광고/카피', '언론/신문'],
    '전문직': ['금융/보험', '법률/법무', '회계/세무', '번역/통역', '상담/리서치'],
    '기타': ['운전/배송', '경비/청소', '단순노무', '농림어업', '기타'],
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
      print("parseList 오류: $e");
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
      print("유저 ID 없음 - 데이터 저장 중단");
      return;
    }

    final jobData = {
      'userId': userId,
      'locations': selectedLocations,
      'jobs': selectedJobs,
    };

    print("전송할 데이터: $jobData");

    try {
      final response = await http.post(
        Uri.parse(
            'https://api.itlab.io.kr/user_career_input2/saveJobData'), // 실제 서버 주소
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
    _loadCachedData(); // ✅ 캐시에서 데이터 복원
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
    final userId = prefs.getString('userId');
    if (userId == null || userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page2_2';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          selectedJobs = List<String>.from(data['selectedJobs'] ?? []);
          selectedLocations = List<String>.from(data['selectedLocations'] ?? []);
          stepIndex = data['stepIndex'] ?? 0;
          selectedLocationInitial = data['selectedLocationInitial'];
          selectedJobInitial = data['selectedJobInitial'];
        });
        debugPrint('📥 캐시 복원 완료 (page2_2): $cacheKey');
      } catch (e) {
        debugPrint('⚠️ 캐시 복원 실패: $e');
      }
    }
  }

  /// 캐시에 데이터 저장
  Future<void> _saveCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null || userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page2_2';
    final data = {
      'selectedJobs': selectedJobs,
      'selectedLocations': selectedLocations,
      'stepIndex': stepIndex,
      'selectedLocationInitial': selectedLocationInitial,
      'selectedJobInitial': selectedJobInitial,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (page2_2): $cacheKey');
  }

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
    // 모든 한글 초성 목록 (ㄱ~ㅎ, 쌍자음 제외)
    const allInitials = ['ㄱ', 'ㄴ', 'ㄷ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅅ', 'ㅇ', 'ㅈ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ'];
    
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
        // 초성 버튼들 (모든 초성 표시)
        ...allInitials.map((initial) {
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
          '근무 가능한 지역을 선택해주세요!',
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
                deleteIcon: Icon(Icons.close, size: 18.sp, color: const Color(0xFFEAB349)),
                onDeleted: () {
                  setState(() {
                    selectedLocations.remove(location);
                  });
                  _saveCachedData();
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
          ...(locationData[selectedMainLocation!] ?? []).map((subLocation) {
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
                    selectedLocations.add(locationStr);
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
          '희망하는 직종을 선택해주세요!',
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
                deleteIcon: Icon(Icons.close, size: 18.sp, color: const Color(0xFFEAB349)),
                onDeleted: () {
                  setState(() {
                    selectedJobs.remove(job);
                  });
                  _saveCachedData();
                },
              );
            }).toList(),
          ),
          SizedBox(height: 20.h),
        ],
        
        // 대분류 선택
        Text(
          selectedMainJob != null
              ? '$selectedMainJob > 소분류 선택'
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
          ...(jobData[selectedMainJob!] ?? []).map((subJob) {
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
                    selectedJobs.add(jobStr);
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
  
  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        // 근무위치: 소분류가 선택되어 있으면 활성화
        if (selectedMainLocation != null) {
          final hasSelectedSubLocation = (locationData[selectedMainLocation!] ?? []).any(
            (subLocation) => selectedLocations.contains('$selectedMainLocation > $subLocation')
          );
          return hasSelectedSubLocation;
        }
        return selectedLocations.isNotEmpty;
      case 1:
        // 구직직종: 소분류가 선택되어 있으면 활성화
        if (selectedMainJob != null) {
          final hasSelectedSubJob = (jobData[selectedMainJob!] ?? []).any(
            (subJob) => selectedJobs.contains('$selectedMainJob > $subJob')
          );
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
    
    // 소분류 선택 중이면 대분류 초기화하고 다음 스텝으로
    if (stepIndex == 0 && selectedMainLocation != null) {
      setState(() {
        selectedMainLocation = null;
      });
    } else if (stepIndex == 1 && selectedMainJob != null) {
      setState(() {
        selectedMainJob = null;
      });
    }
    
    _saveCachedData();
    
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
      });
      _saveCachedData();
      return;
    }
    
    // 구직직종 소분류 선택 중이면 대분류로 이동 (체크 해제)
    if (stepIndex == 1 && selectedMainJob != null) {
      setState(() {
        selectedMainJob = null;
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
    } else {
      await _saveCachedData();
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      if (userId != null && userId.isNotEmpty) {
        await prefs.setString('career_input_progress_$userId', 'career_2');
        debugPrint('📍 진행 상태 되돌림: career_2 (경력 입력)');
      }
      
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const UserCareerInput(userId: ''),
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
                              
                              final prefs = await SharedPreferences.getInstance();
                              final userId = prefs.getString('userId');
                              if (userId != null && userId.isNotEmpty) {
                                await prefs.setString(
                                    'career_input_progress_$userId', 'career_2_3');
                                debugPrint('📍 진행 상태 저장: career_2_3');
                              }
                              
                              setState(() {
                                _isSaving = false;
                              });
                              
                              if (mounted) {
                                Navigator.of(context).push(_createCardRoute());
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
          title: '프로필 정보',
          isScrolled: _isScrolled,
          bottomPadding: navBottomPadding,
        ),
      ),
      body: Stack(
        children: [
          Column(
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
        ],
      ),
    );
  }

  /// 카드 회전 애니메이션이 포함된 라우트
  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 700),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const UserCareerInputJobType(), // 이동할 다음 페이지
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


