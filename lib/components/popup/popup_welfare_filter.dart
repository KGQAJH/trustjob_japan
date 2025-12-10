import 'package:flutter/material.dart';

/// 복지 필터 전용 위젯 (유저 검색용)
/// 생활/복지 항목 + 휴무일 포함
class WelfareFilterWrap extends StatefulWidget {
  final Function({
    required List<String> benefits,
    required List<String> holidays,
  }) onChanged;
  final List<String>? initialBenefits;
  final List<String>? initialHolidays;

  const WelfareFilterWrap({
    Key? key,
    required this.onChanged,
    this.initialBenefits,
    this.initialHolidays,
  }) : super(key: key);

  @override
  State<WelfareFilterWrap> createState() => _WelfareFilterWrapState();
}

class _WelfareFilterWrapState extends State<WelfareFilterWrap> {
  List<String> selectedBenefits = [];
  List<String> selectedHolidays = [];

  // 복지 필터 항목 (생활/복지 카테고리만)
  final List<String> _welfareOptions = [
    "기숙사 제공",
    "사택 지원",
    "주거 보조금",
    "교통비 지원",
    "자녀 학자금 지원",
    "통신비 지원",
    "식대·간식",
    "차량유지비 지원",
    "건강검진",
    "의료비 지원",
  ];

  // 휴무일 옵션
  final List<String> _holidayOptions = [
    "주5일 근무 (토·일 휴무)",
    "격주 토요일 근무",
    "월 2회 토요일 휴무",
    "주6일 근무 (일요일 휴무)",
    "탄력근무/스케줄근무",
    "교대근무 (2교대/3교대)",
    "시차출퇴근제",
    "기타 (회사내규에 따름)"
  ];

  @override
  void initState() {
    super.initState();
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(WelfareFilterWrap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialBenefits != oldWidget.initialBenefits ||
        widget.initialHolidays != oldWidget.initialHolidays) {
      _updateFromInitialValues();
    }
  }

  void _updateFromInitialValues() {
    if (widget.initialBenefits != null) {
      selectedBenefits = List<String>.from(widget.initialBenefits!);
    }
    if (widget.initialHolidays != null) {
      selectedHolidays = List<String>.from(widget.initialHolidays!);
    }
  }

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
      benefits: selectedBenefits,
      holidays: selectedHolidays,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildButtonGroup(
          title: '🏠 생활/복지',
          options: _welfareOptions,
          selectedValues: selectedBenefits,
          onTap: (value) {
            setState(() {
              if (selectedBenefits.contains(value)) {
                selectedBenefits.remove(value);
              } else {
                selectedBenefits.add(value);
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '🌴 정기 휴무일',
          options: _holidayOptions,
          selectedValues: selectedHolidays,
          onTap: (value) {
            setState(() {
              if (selectedHolidays.contains(value)) {
                selectedHolidays.remove(value);
              } else {
                selectedHolidays.add(value);
              }
              _onChangedAll();
            });
          },
        ),
      ],
    );
  }
}

