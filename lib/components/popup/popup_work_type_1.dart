import 'package:flutter/material.dart';
import '../../input_data/user/4_select_work_type.dart' as input_data;

class WorkInputtypedWrap extends StatefulWidget {
  final Function({
    required List<String> workType,
  }) onChanged;

  const WorkInputtypedWrap({Key? key, required this.onChanged})
      : super(key: key);

  @override
  State<WorkInputtypedWrap> createState() => _WorkInputUnifiedWraptypeState();
}

class _WorkInputUnifiedWraptypeState extends State<WorkInputtypedWrap> {
  List<String> selectedWorkType = [];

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
          options: input_data.UserCareerInputJobTypeState.workTypeOptions,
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
