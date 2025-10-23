import 'package:flutter/material.dart';

class WorkInputUnifiedWrap3 extends StatefulWidget {
  final Function({
    required List<String> positions,
    required List<String> locations,
    required List<String> workdays,
    required List<String> worktimes,
    required List<String> holidays,
    required List<String> benefits,
  }) onChanged;

  final List<String>? initialPositions;
  final List<String>? initialLocations;
  final List<String>? initialWorkDays;
  final List<String>? initialWorkTimes;
  final List<String>? initialHolidays;
  final List<String>? initialBenefits;

  const WorkInputUnifiedWrap3({
    Key? key,
    required this.onChanged,
    this.initialPositions,
    this.initialLocations,
    this.initialWorkDays,
    this.initialWorkTimes,
    this.initialHolidays,
    this.initialBenefits,
  }) : super(key: key);

  @override
  State<WorkInputUnifiedWrap3> createState() => _WorkInputUnifiedWrap3State();
}

class _WorkInputUnifiedWrap3State extends State<WorkInputUnifiedWrap3> {
  List<String> selectedPositions = [];
  List<String> selectedLocations = [];
  List<String> selectedWorkDays = [];
  List<String> selectedWorkTimes = [];
  List<String> selectedHolidays = [];
  List<String> selectedBenefits = [];

  // ✅ 복지 카테고리별 분류
  final Map<String, List<String>> benefitCategories = {
    "💰 급여/성과": [
      "인센티브제",
      "성과급",
      "연봉 인상제",
      "퇴직금",
      "명절 상여금",
      "장기근속 포상",
      "연말 보너스",
      "우수사원 포상",
      "직무능력급",
      "스톡옵션"
    ],
    "🕒 근무환경": [
      "주5일 근무",
      "탄력근무제",
      "재택근무",
      "시차출퇴근제",
      "야근수당 지급",
      "휴게공간/카페테리아",
      "자율복장",
      "사내식당/구내식당",
      "휴게실/수면실",
      "4대 보험"
    ],
    "🌴 휴가/휴일": [
      "연차/월차",
      "반차 제도",
      "리프레시 휴가",
      "생일 휴가",
      "경조사 휴가",
      "출산/육아 휴가",
      "가족돌봄 휴가",
      "공가 제도",
      "장기근속 휴가"
    ],
    "🏠 생활/복지": [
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
    "🎓 교육/성장": [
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
    "💡 문화/행사": [
      "워크샵/MT",
      "체육대회",
      "사내 동호회",
      "생일 파티",
      "명절 선물",
      "가족 초청 행사",
      "사내 행사(송년회, 창립기념일 등)",
      "문화생활 지원",
      "영화 관람 지원"
    ],
    "🎁 복지 포인트": [
      "복지 포인트",
      "자율 복지비",
      "사내몰 포인트",
      "선물카드 제공",
      "복지포인트로 문화/여가 사용",
      "연 1회 포상 포인트 지급"
    ]
  };

  Widget _buildButtonGroup({
    required String title,
    required List<String> options,
    required List<String> selectedValues,
    required Function(String) onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            final isSelected = selectedValues.contains(option);
            return GestureDetector(
              onTap: () => onTap(option),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color:
                      isSelected ? Color.fromARGB(255, 0, 0, 0) : Colors.white,
                  border: Border.all(
                    color:
                        isSelected ? Color.fromARGB(255, 0, 0, 0) : Colors.grey,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  option,
                  style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black,
                      fontWeight: FontWeight.w500,
                      fontSize: 12),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  // ✅ 복지 카테고리별 위젯 빌더 (popup_select_job_2.dart 양식)
  Widget _buildBenefitsByCategory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: benefitCategories.entries.map((entry) {
        final categoryName = entry.key;
        final benefits = entry.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 카테고리 헤더
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Text(
                categoryName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
            // 해당 카테고리의 복지 항목들
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: benefits.map((benefit) {
                final isSelected = selectedBenefits.contains(benefit);

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        selectedBenefits.remove(benefit);
                      } else if (selectedBenefits.length < 10) {
                        selectedBenefits.add(benefit);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('최대 10개까지 선택 가능합니다.')),
                        );
                      }
                      _onChangedAll();
                    });
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Color.fromARGB(255, 0, 0, 0)
                          : Colors.white,
                      border: Border.all(
                        color: isSelected
                            ? Color.fromARGB(255, 0, 0, 0)
                            : Colors.grey,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      benefit,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black,
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      }).toList(),
    );
  }

  void _onChangedAll() {
    widget.onChanged(
      positions: selectedPositions,
      locations: selectedLocations,
      workdays: selectedWorkDays,
      worktimes: selectedWorkTimes,
      holidays: selectedHolidays,
      benefits: selectedBenefits,
    );
  }

  @override
  void initState() {
    super.initState();
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(WorkInputUnifiedWrap3 oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 초기값이 변경되면 업데이트
    if (widget.initialPositions != oldWidget.initialPositions ||
        widget.initialLocations != oldWidget.initialLocations ||
        widget.initialWorkDays != oldWidget.initialWorkDays ||
        widget.initialWorkTimes != oldWidget.initialWorkTimes ||
        widget.initialHolidays != oldWidget.initialHolidays ||
        widget.initialBenefits != oldWidget.initialBenefits) {
      _updateFromInitialValues();
    }
  }

  void _updateFromInitialValues() {
    // 초기값 설정
    if (widget.initialPositions != null) {
      selectedPositions = List.from(widget.initialPositions!);
    }
    if (widget.initialLocations != null) {
      selectedLocations = List.from(widget.initialLocations!);
    }
    if (widget.initialWorkDays != null) {
      selectedWorkDays = List.from(widget.initialWorkDays!);
    }
    if (widget.initialWorkTimes != null) {
      selectedWorkTimes = List.from(widget.initialWorkTimes!);
    }
    if (widget.initialHolidays != null) {
      selectedHolidays = List.from(widget.initialHolidays!);
    }
    if (widget.initialBenefits != null) {
      selectedBenefits = List.from(widget.initialBenefits!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildButtonGroup(
          title: '👔직책',
          options: [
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
            "인턴",
            "계약직",
            "프리랜서",
            "PM",
            "PL",
            "PO",
            "연구원",
            "개발자",
            "디자이너",
            "기획자",
            "현장소장",
            "관리자",
            "교육담당",
            "영업담당"
          ],
          selectedValues: selectedPositions,
          onTap: (value) {
            setState(() {
              if (selectedPositions.contains(value)) {
                selectedPositions.remove(value);
              } else {
                if (selectedPositions.length < 3) {
                  selectedPositions.add(value);
                }
              }

              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '📍근무지',
          options: ['본사', '지방 사업장', '재택 근무', '하이브리드'],
          selectedValues: selectedLocations,
          onTap: (value) {
            setState(() {
              if (selectedLocations.contains(value)) {
                selectedLocations.remove(value);
              } else {
                selectedLocations = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '🗓근무일자 (최대 5개)',
          options: [
            '주 5일 (월~금)',
            '주 6일 (월~토)',
            '격주 토요일 근무',
            '주말 근무 (토/일 포함)',
            '평일 근무 (월~금)',
            '탄력근무제',
            '시차출퇴근제',
            '시간선택제 (파트타임)',
            '교대근무 (2교대/3교대)',
            '야간근무',
            '주간근무',
            '야간/주간 교대근무',
            '재택근무',
            '현장근무 (상주)',
            '외근 (출장/파견)',
            '단기근무 (1개월 이하)',
            '프로젝트 단위 근무',
            '상시근무 (24시간 운영)',
            '자율근무제',
            '기타 (회사 내규에 따름)',
          ],
          selectedValues: selectedWorkDays,
          onTap: (value) {
            setState(() {
              if (selectedWorkDays.contains(value)) {
                selectedWorkDays.remove(value);
              } else {
                if (selectedWorkDays.length < 5) {
                  selectedWorkDays.add(value); // 최대 5개 선택
                }
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '🕒근무시간',
          options: [
            '08:00~17:00',
            '09:00~18:00',
            '10:00~19:00',
            '시차 출퇴근',
            '2교대',
            '3교대'
          ],
          selectedValues: selectedWorkTimes,
          onTap: (value) {
            setState(() {
              if (selectedWorkTimes.contains(value)) {
                selectedWorkTimes.remove(value);
              } else {
                selectedWorkTimes = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '🌴휴무일 (최대 10개)',
          options: [
            "주5일 근무 (토·일 휴무)",
            "격주 토요일 근무",
            "월 2회 토요일 휴무",
            "주6일 근무 (일요일 휴무)",
            "탄력근무/스케줄근무",
            "교대근무 (2교대/3교대)",
            "시차출퇴근제",
            "기타 (회사내규에 따름)"
          ],
          selectedValues: selectedHolidays,
          onTap: (value) {
            setState(() {
              if (selectedHolidays.contains(value)) {
                selectedHolidays.remove(value);
              } else {
                if (selectedHolidays.length < 10) {
                  selectedHolidays.add(value); // 최대 10개 선택
                }
              }

              _onChangedAll();
            });
          },
        ),
        // ✅ 카테고리별 복지 표시 (popup_select_job_2.dart 양식)
        _buildBenefitsByCategory(),
      ],
    );
  }
}
