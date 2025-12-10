// 📦 팝업 전체 섹션이 하나의 ScrollView로 연결되어 보이도록 구성

import 'package:flutter/material.dart';
import 'package:trustjob/components/popup/popup_keyword_1.dart';
import 'package:trustjob/components/popup/popup_select_city_1.dart';
import 'package:trustjob/components/popup/popup_work_type_1.dart';
import 'package:trustjob/components/popup/popup_work_input_1.dart';
import 'package:trustjob/components/popup/popup_work_input_3.dart';
import 'package:trustjob/components/popup/popup_select_job_1(%EB%AF%B8%EC%82%AC%EC%9A%A9).txt';
import 'package:trustjob/components/popup/popup_state_onlysort.dart';
import 'package:trustjob/components/popup/popup_state_basic.dart';
import 'package:trustjob/components/popup/popup_user_career.dart';
import 'package:trustjob/components/popup/popup_corp_info.dart';
import 'package:trustjob/components/popup/popup_welfare_filter.dart';
import 'package:trustjob/components/popup/popup_scale_filter.dart';

import 'popup_corp_em_info.dart';

class PopupSort extends StatefulWidget {
  // ① 필드 추가 (null 허용하면 사용 여부 선택 가능)
  final void Function(Map<String, dynamic>)? onApply;
  final String? initialSection; // ★ 추가: 'city' 등

  const PopupSort({
    Key? key,
    this.onApply, // ② 선택적 콜백
    this.initialSection,
  }) : super(key: key);

  @override
  State<PopupSort> createState() => _PopupSortState();
}

class _PopupSortState extends State<PopupSort> {
  // ✅ 상태 변수들 정의
  List<String> selectedCities = [];
  List<String> selectedWorkTypes = [];
  String workContent = '';

  List<String> selectedWorkPeriods = [];
  List<String> selectedStartDates = [];
  List<String> selectedSalaries = [];
  List<String> selectedPositions = [];
  List<String> selectedLocations = [];
  List<String> selectedWorkDays = [];
  List<String> selectedWorkTimes = [];
  List<String> selectedHolidays = [];
  List<String> selectedBenefits = [];
  List<String> _jobList = [];
  List<String> selectedBody = [];
  List<String> selectedFace = [];
  List<String> selectedHeightRanges = [];
  List<String> selectedSmoke = [];
  List<String> selectedDrunk = [];
  List<String> selectedReligion = [];
  List<String> selectedSpecialty = [];
  List<String> _selectedGender = [];
  List<String> _selectedNationality = [];
  List<String> _selectedAge = [];
  List<String> _selectedCareer = [];
  List<String> _appealStatus = [];
  List<String> _jobExperience = [];
  List<String> _selectedMbti = [];
  List<String> selectedSales = [];
  List<String> selectedEmployee = [];
  List<String> selectedWelfareBenefits = [];
  List<String> selectedWelfareHolidays = [];
  List<String> selectedScale = [];

  final _scroll = ScrollController();
  final _cityKey = GlobalKey(); // 지역 섹션을 위한 키
  final _jobsKey = GlobalKey(); // 지역 섹션을 위한 키
  final _workinput1Key = GlobalKey(); // 월급/연봉
  final _workinput2Key = GlobalKey(); // 직책, 일하는 날, 복지
  final _worktypeKey = GlobalKey(); // 근무형태(알바, 정규직 등)
  final _workstateKey = GlobalKey(); // 얼굴몸매
  final _workstate2Key = GlobalKey(); // 흡엽종교
  final _workcorpeminfoKey = GlobalKey(); // 성별국적나이경력
  final _careerKey = GlobalKey(); // 성별국적나이경력
  final _corpInfo = GlobalKey(); // 성별국적나이경력
  final _welfareKey = GlobalKey(); // 복지 필터
  final _scaleKey = GlobalKey(); // 규모 필터

  final _keywordKey = GlobalKey(); // ★ 키워드 전용

  // 한글-키 + 단일 값으로 변환
  Map<String, dynamic> _buildFilterMap() {
    final Map<String, dynamic> result = {};
    
    if (selectedCities.isNotEmpty) {
      result['city'] = selectedCities.map((c) => c.substring(0, 2)).toList();
    }
    if (_jobList.isNotEmpty) result['job'] = _jobList;
    if (_selectedGender.isNotEmpty) result['gender'] = _selectedGender;
    if (_selectedCareer.isNotEmpty) result['career'] = _selectedCareer;
    if (_selectedNationality.isNotEmpty) result['nationality'] = _selectedNationality;
    if (selectedWorkTypes.isNotEmpty) result['workType'] = selectedWorkTypes;
    if (selectedWorkPeriods.isNotEmpty) result['minwork'] = selectedWorkPeriods;
    if (selectedStartDates.isNotEmpty) result['startDate'] = selectedStartDates;
    if (_selectedAge.isNotEmpty) result['age'] = _selectedAge;
    if (_appealStatus.isNotEmpty) result['appealStatus'] = _appealStatus;
    if (_jobExperience.isNotEmpty) result['jobExperience'] = _jobExperience;
    if (_selectedMbti.isNotEmpty) result['mbti'] = _selectedMbti;
    if (selectedSalaries.isNotEmpty) result['salary'] = selectedSalaries;
    if (selectedHeightRanges.isNotEmpty) result['height'] = selectedHeightRanges;
    if (selectedBody.isNotEmpty) result['body'] = selectedBody;
    if (selectedFace.isNotEmpty) result['face'] = selectedFace;
    if (selectedSmoke.isNotEmpty) result['smoke'] = selectedSmoke;
    if (selectedDrunk.isNotEmpty) result['drunk'] = selectedDrunk;
    if (selectedReligion.isNotEmpty) result['religion'] = selectedReligion;
    if (selectedSpecialty.isNotEmpty) result['specialty'] = selectedSpecialty;
    if (selectedPositions.isNotEmpty) result['positions'] = selectedPositions;
    if (selectedLocations.isNotEmpty) result['locations'] = selectedLocations;
    if (selectedWorkDays.isNotEmpty) result['workday'] = selectedWorkDays;
    if (selectedWorkTimes.isNotEmpty) result['worktime'] = selectedWorkTimes;
    if (selectedHolidays.isNotEmpty) result['holiday'] = selectedHolidays;
    if (selectedBenefits.isNotEmpty) result['benefits'] = selectedBenefits;
    
    // 복지 필터 (유저 검색용) - 기존 benefits/holiday보다 우선
    if (selectedWelfareBenefits.isNotEmpty || selectedWelfareHolidays.isNotEmpty) {
      // 휴무일이 있으면 "정기휴무일 있음"을 자동으로 benefits에 추가
      final List<String> welfareBenefits = List.from(selectedWelfareBenefits);
      if (selectedWelfareHolidays.isNotEmpty) {
        welfareBenefits.add('정기휴무일 있음');
      }
      result['benefits'] = welfareBenefits;
      if (selectedWelfareHolidays.isNotEmpty) {
        result['holiday'] = selectedWelfareHolidays;
      }
    }
    
    if (selectedSales.isNotEmpty) result['sales'] = selectedSales;
    
    // 규모 필터 (유저 검색용) - 기존 employee보다 우선
    if (selectedScale.isNotEmpty) {
      result['employee'] = _convertScaleToEmployee(selectedScale);
    } else if (selectedEmployee.isNotEmpty) {
      result['employee'] = selectedEmployee;
    }
    
    return result;
  }

  // 규모를 인원수 범위로 변환 (중복 제거)
  List<String> _convertScaleToEmployee(List<String> scales) {
    Set<String> employeeRanges = {};
    for (final scale in scales) {
      switch (scale) {
        case '대기업':
          employeeRanges.add('500명 이상');
          break;
        case '중견기업':
          employeeRanges.add('300명 이상');
          break;
        case '중소기업':
          employeeRanges.addAll(['10명 이상', '30명 이상', '50명 이상', '100명 이상']);
          break;
        case '스타트업':
          employeeRanges.addAll(['10명 미만', '10명 이상', '30명 이상']);
          break;
        case '업체':
          employeeRanges.add('10명 미만');
          break;
      }
    }
    return employeeRanges.toList();
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialSection == 'city') {
        _scrollToKey(_cityKey);
      } else if (widget.initialSection == 'job') {
        // + 근무형태
        _scrollToKey(_jobsKey);
      } else if (widget.initialSection == 'workinput1') {
        // + 근무형태
        _scrollToKey(_workinput1Key);
      } else if (widget.initialSection == 'workinput2') {
        // + 근무형태
        _scrollToKey(_workinput2Key);
      } else if (widget.initialSection == 'workType') {
        // + 근무형태
        _scrollToKey(_worktypeKey);
      } else if (widget.initialSection == 'workstate1' ||
          widget.initialSection == 'workstateKey') {
        // 키·얼굴·몸매
        _scrollToKey(_workstateKey);
      } else if (widget.initialSection == 'workstate2') {
        // + 근무형태
        _scrollToKey(_workstate2Key);
      } else if (widget.initialSection == 'workcorpeminfo') {
        // + 얼굴,몸매,키
        _scrollToKey(_workcorpeminfoKey);
      } else if (widget.initialSection == 'workkeyword') {
        // + 흡연,음주,특기
        _scrollToKey(_keywordKey);
      } else if (widget.initialSection == 'usercareer') {
        // + 경력
        _scrollToKey(_careerKey);
      } else if (widget.initialSection == 'corpinfo') {
        // + 규모
        _scrollToKey(_scaleKey);
      } else if (widget.initialSection == 'workinput2') {
        // + 복지
        _scrollToKey(_welfareKey);
      }
    });
  }

  void _scrollToKey(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;

    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 400), // 애니메이션 길이
      curve: Curves.easeInOut, // 부드러운 곡선
      alignment: 0.5, // 0.0=top, 0.5=center
    );
  }

  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: FractionallySizedBox(
        heightFactor: 0.9, // 화면 높이 50 %
        widthFactor: 0.9, // 화면 폭 90 %
        child: Material(
          type: MaterialType.transparency,
          color: const Color.fromARGB(255, 233, 233, 233), // 👈 배경색 흰색으로
          child: Column(
            mainAxisSize: MainAxisSize.min, // 내용 높이에 맞춰 Column 압축
            children: [
              // ────────── ① 콘텐츠 영역 ──────────
              Expanded(
                // ①-1. 남는 공간만 차지
                child: AlertDialog(
                  backgroundColor: Colors.white, // ← 다이얼로그 본체 배경
                  surfaceTintColor:
                      Colors.white, // ← Material 3 (surfaceTint) 함께 무력화
                  elevation: 4, // (옵션) 그림자 유지
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  insetPadding: EdgeInsets.zero,
                  title: const Text('필터 설정', style: TextStyle(fontFamily: 'NotoSansKR')),
                  contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),

                  // 이미 SingleChildScrollView 로 감싼 메서드
                  content: _buildFilterContent(),
                ),
              ),

              // ──────────────────────────────── Divider ────────────────────────────────
              const Divider(height: 1, thickness: 1),

              // ─────────────────────────── 하단 버튼 영역 ───────────────────────────
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _applyFilters,
                        child: const Text('저장하기', style: TextStyle(fontFamily: 'NotoSansKR')),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  //────────────────────────────  필터 내용  ────────────────────────────
  Widget _buildFilterContent() {
    return SingleChildScrollView(
      controller: _scroll, // ★ 스크롤컨트롤러 지정

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ───── 키워드
          const Text('키워드', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
          const SizedBox(height: 8),
          // ───── 키워드 (매력·경력·MBTI)
          Container(
            key: _keywordKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('키워드',
                    style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
                const SizedBox(height: 8),
                WorkInputKeyWordWrap(
                  onChanged: ({
                    required List<String> appeal_status,
                    required List<String> job_experience,
                    required List<String> mbti,
                  }) {
                    debugPrint(
                        '[✔️ 키워드 선택됨] appeal=$appeal_status job=$job_experience mbti=$mbti');

                    setState(() {
                      _appealStatus = appeal_status;
                      _jobExperience = job_experience;
                      _selectedMbti = mbti;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ───── 지역
          Container(
            // ★ key 부착
            key: _cityKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('지역', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
                const SizedBox(height: 8),
                CitySelectWrap(
                  selectedCities: selectedCities,
                  onChanged: (updatedList) =>
                      setState(() => selectedCities = updatedList),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ───── 구직 직종
          Container(
            // ★ key 부착
            key: _jobsKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('구직하는 직종',
                    style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
                const SizedBox(height: 8),
                JobSelectWrap(
                  selectedJobs: _jobList,
                  onChanged: (updatedList) =>
                      setState(() => _jobList = updatedList),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ───── 업무 내용 1
          Container(
            // ★ key 부착
            key: _workinput1Key,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('업무 내용',
                    style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
                const SizedBox(height: 8),
                WorkInputUnifiedWrap(
                  onChanged: ({
                    required List<String> workPeriods,
                    required List<String> startDates,
                    required List<String> salaries,
                  }) {
                    setState(() {
                      selectedWorkPeriods = workPeriods;
                      selectedStartDates = startDates;
                      selectedSalaries = salaries;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ───── 업무 내용 2
          Container(
            // ★ key 부착
            key: _workinput2Key,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('업무 내용2',
                    style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
                const SizedBox(height: 8),
                WorkInputUnifiedWrap3(
                  onChanged: ({
                    required List<String> positions,
                    required List<String> locations,
                    required List<String> workdays,
                    required List<String> worktimes,
                    required List<String> holidays,
                    required List<String> benefits,
                  }) {
                    setState(() {
                      selectedPositions = positions;
                      selectedLocations = locations;
                      selectedWorkDays = workdays;
                      selectedWorkTimes = worktimes;
                      selectedHolidays = holidays;
                      selectedBenefits = benefits;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ───── 근무 형태
          Container(
            // ★ key 부착
            key: _worktypeKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('근무형태',
                    style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
                const SizedBox(height: 8),
                WorkInputtypedWrap(
                  onChanged: ({required List<String> workType}) =>
                      setState(() => selectedWorkTypes = workType),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ───── 키·얼굴·몸매
          Container(
            // ★ key 부착
            key: _workstateKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('키.얼굴.몸매',
                    style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
                const SizedBox(height: 8),
                WorkInputStateWrapOnlySort(
                  onChanged: ({
                    required List<String> heightRanges, // ★ 시그니처와 동일하게
                    required List<String> body,
                    required List<String> face,
                  }) {
                    setState(() {
                      selectedHeightRanges =
                          heightRanges; // ★ List<String> 로 보관
                      selectedBody = body;
                      selectedFace = face;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ───── 흡연·음주·종교·특기
          Container(
            // ★ key 부착
            key: _workstate2Key,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('흡연.음주.종교.특기',
                    style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
                const SizedBox(height: 8),
                WorkInputStateWrap2(
                  onChanged: ({
                    required List<String> smoke,
                    required List<String> drunk,
                    required List<String> religion,
                    required List<String> specialty,
                  }) {
                    setState(() {
                      selectedSmoke = smoke;
                      selectedDrunk = drunk;
                      selectedReligion = religion;
                      selectedSpecialty = specialty;
                    });
                  },
                ),
              ],
            ),
          ),
          Container(
            // ★ key 부착
            key: _workcorpeminfoKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('성별.국적.나이',
                    style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
                const SizedBox(height: 8),
                PopupEmCorpInfo(
                  onChanged: ({
                    required List<String> gender,
                    required List<String> nationality,
                    required List<String> age,
                    required List<String> career,
                  }) {
                    setState(() {
                      _selectedGender = gender;
                      _selectedNationality = nationality;
                      _selectedAge = age;
                      _selectedCareer = career;
                    });
                  },
                ),
              ],
            ),
          ),

          Container(
            // ★ key 부착
            key: _corpInfo,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('회사 규모',
                    style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
                const SizedBox(height: 8),
                PopupCorpInfo(
                  onChanged: ({
                    required List<String> employee,
                    required List<String> sales,
                  }) {
                    debugPrint('[✔️ 키워드 선택됨] appeal=$employee job=$sales');
                    setState(() {
                      selectedSales = sales;
                      selectedEmployee = employee;
                    });
                  },
                ),
              ],
            ),
          ),

          Container(
            // ★ key 부착
            key: _careerKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('경력 유무',
                    style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
                const SizedBox(height: 8),
                UserCareerOnlySort(
                  onChanged: ({
                    required List<String> career,
                  }) {
                    setState(() {
                      _selectedCareer = career;
                    });
                  },
                ),
              ],
            ),
          ),

          // ───── 복지 필터 (유저 검색용)
          Container(
            key: _welfareKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('복지',
                    style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
                const SizedBox(height: 8),
                WelfareFilterWrap(
                  onChanged: ({
                    required List<String> benefits,
                    required List<String> holidays,
                  }) {
                    setState(() {
                      selectedWelfareBenefits = benefits;
                      selectedWelfareHolidays = holidays;
                    });
                  },
                  initialBenefits: selectedWelfareBenefits,
                  initialHolidays: selectedWelfareHolidays,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ───── 규모 필터 (유저 검색용)
          Container(
            key: _scaleKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('규모',
                    style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR')),
                const SizedBox(height: 8),
                ScaleFilterWrap(
                  onChanged: ({
                    required List<String> scale,
                  }) {
                    setState(() {
                      selectedScale = scale;
                    });
                  },
                  initialScale: selectedScale,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  //────────────────────────────  적용하기  ────────────────────────────
  void _applyFilters() {
    // ① 화면이 요구하는 키‧값 형태로 변환
    final filters = _buildFilterMap();
    // ② 결과 전달
    widget.onApply?.call(filters); // 팝업 밖에서 받음

    // ③ 팝업은 여기서 단 한 번만 닫는다
    Navigator.pop(context, filters);
  }
}
