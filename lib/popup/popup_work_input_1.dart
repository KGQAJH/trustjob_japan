import 'package:flutter/material.dart';

class WorkInputUnifiedWrap extends StatefulWidget {
  final Function({
    required List<String> workPeriods,
    required List<String> startDates,
    required List<String> salaries,
  }) onChanged;
  final String? initialPeriod;
  final String? initialDate;
  final String? initialPay;

  const WorkInputUnifiedWrap({
    Key? key,
    required this.onChanged,
    this.initialPeriod,
    this.initialDate,
    this.initialPay,
  }) : super(key: key);

  @override
  State<WorkInputUnifiedWrap> createState() => _WorkInputUnifiedWrapState();
}

class _WorkInputUnifiedWrapState extends State<WorkInputUnifiedWrap> {
  List<String> selectedWorkPeriods = [];
  List<String> selectedStartDates = [];
  List<String> selectedSalaries = [];

  @override
  void initState() {
    super.initState();
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(WorkInputUnifiedWrap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPeriod != oldWidget.initialPeriod ||
        widget.initialDate != oldWidget.initialDate ||
        widget.initialPay != oldWidget.initialPay) {
      _updateFromInitialValues();
    }
  }

  void _updateFromInitialValues() {
    if (widget.initialPeriod != null && widget.initialPeriod!.isNotEmpty) {
      selectedWorkPeriods = [widget.initialPeriod!];
    }
    if (widget.initialDate != null && widget.initialDate!.isNotEmpty) {
      selectedStartDates = [widget.initialDate!];
    }
    if (widget.initialPay != null && widget.initialPay!.isNotEmpty) {
      selectedSalaries = [widget.initialPay!];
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
      workPeriods: selectedWorkPeriods,
      startDates: selectedStartDates,
      salaries: selectedSalaries,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildButtonGroup(
          title: '⏳재직기간',
          options: ['1개월', '2개월', '3개월', '4개월', '5개월', '6개월', '1년 이상'],
          selectedValues: selectedWorkPeriods,
          onTap: (value) {
            setState(() {
              if (selectedWorkPeriods.contains(value)) {
                selectedWorkPeriods.remove(value);
              } else {
                selectedWorkPeriods = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '📆출근 가능 날짜',
          options: ['즉시 가능', '일주일 내 가능', '한달 내 가능', '상관없음'],
          selectedValues: selectedStartDates,
          onTap: (value) {
            setState(() {
              if (selectedStartDates.contains(value)) {
                selectedStartDates.remove(value);
              } else {
                selectedStartDates = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '💰급여',
          options: ['협의', '최저시급 이상', '상관없음'],
          selectedValues: selectedSalaries,
          onTap: (value) {
            setState(() {
              if (selectedSalaries.contains(value)) {
                selectedSalaries.remove(value);
              } else {
                selectedSalaries = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
      ],
    );
  }
}
