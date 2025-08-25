import 'package:flutter/material.dart';

class WorkInputUnified2Wrap extends StatefulWidget {
  final Function({
    required List<String> workPeriods,
    required List<String> startDates,
    required List<String> salaries,
    required List<String> career,
  }) onChanged;

  const WorkInputUnified2Wrap({Key? key, required this.onChanged})
      : super(key: key);

  @override
  State<WorkInputUnified2Wrap> createState() => _WorkInputUnifiedWrap2State();
}

class _WorkInputUnifiedWrap2State extends State<WorkInputUnified2Wrap> {
  List<String> selectedWorkPeriods = [];
  List<String> selectedStartDates = [];
  List<String> selectedSalaries = [];
  List<String> selectedCareer = [];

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
      career: selectedCareer,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildButtonGroup(
          title: '지원자 경력 유무',
          options: ['경력이있어요', '신입이에요', '상관없어요'],
          selectedValues: selectedCareer,
          onTap: (value) {
            setState(() {
              if (selectedCareer.contains(value)) {
                selectedCareer.remove(value);
              } else {
                selectedCareer = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '재직기간',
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
          title: '출근날짜',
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
          title: '급여',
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
