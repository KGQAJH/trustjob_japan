import 'package:flutter/material.dart';

class WorkInputtypedWrap extends StatefulWidget {
  final Function({
    required List<String> workType,
  }) onChanged;
  final List<String>? initialWorkTypes;

  const WorkInputtypedWrap({
    Key? key,
    required this.onChanged,
    this.initialWorkTypes,
  }) : super(key: key);

  @override
  State<WorkInputtypedWrap> createState() => _WorkInputUnifiedWraptypeState();
}

class _WorkInputUnifiedWraptypeState extends State<WorkInputtypedWrap> {
  List<String> selectedWorkType = [];

  @override
  void initState() {
    super.initState();
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(WorkInputtypedWrap oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 초기값이 변경되면 업데이트
    if (widget.initialWorkTypes != oldWidget.initialWorkTypes) {
      _updateFromInitialValues();
    }
  }

  void _updateFromInitialValues() {
    if (widget.initialWorkTypes != null) {
      selectedWorkType = List<String>.from(widget.initialWorkTypes!);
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
                    fontSize: 12,
                    color: isSelected
                        ? Colors.white
                        : Color.fromARGB(255, 0, 0, 0),
                  ),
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
      workType: selectedWorkType,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildButtonGroup(
          title: '🧭근무형태 (최대 4개)',
          options: [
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
          ],
          selectedValues: selectedWorkType,
          onTap: (value) {
            setState(() {
              if (selectedWorkType.contains(value)) {
                selectedWorkType.remove(value);
              } else {
                if (selectedWorkType.length < 4) {
                  selectedWorkType.add(value); // 최대 4개 선택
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
