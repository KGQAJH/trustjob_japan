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
          title: '직책',
          options: [
            '사원',
            '대리',
            '과장',
            '차장',
            '부장',
            '팀 리더',
            '본부장',
            '주니어 엔지니어',
            '시니어 엔지니어'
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
          title: '근무지',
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
          title: '근무일자',
          options: ['월–금 주 5일', '월–토 격주', '프로젝트 계약 6개월', '인턴 3개월'],
          selectedValues: selectedWorkDays,
          onTap: (value) {
            setState(() {
              if (selectedWorkDays.contains(value)) {
                selectedWorkDays.remove(value);
              } else {
                selectedWorkDays = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '근무시간',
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
          title: '휴무일 (최대 10개)',
          options: ['주말·공휴일', '연차 15일', '창립기념일', '하계 휴가', '출산·육아휴직'],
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
        _buildButtonGroup(
          title: '복지 (최대 10개)',
          options: [
            '4대 보험',
            '식대·간식',
            '통신비 지원',
            '건강검진',
            '교육·도서비',
            '복지 포인트',
            '사내 동호회',
            '리프레시 휴가'
          ],
          selectedValues: selectedBenefits,
          onTap: (value) {
            setState(() {
              if (selectedBenefits.contains(value)) {
                selectedBenefits.remove(value);
              } else {
                if (selectedBenefits.length < 10) {
                  selectedBenefits.add(value); // 최대 10개 선택
                }
              }
              _onChangedAll();
            });
          },
        ),
      ],
    );
  }
}
