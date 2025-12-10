import 'package:flutter/material.dart';
import '../../input_data/user/5_select_personality.dart' as input_data;

class WorkInputKeyWordWrap extends StatefulWidget {
  final Function({
    required List<String> job_experience,
    required List<String> mbti,
    required List<String> appeal_status,
  }) onChanged;
  final List<String>? initialJobExperience;
  final List<String>? initialMbti;
  final List<String>? initialAppealStatus;

  const WorkInputKeyWordWrap({
    Key? key,
    required this.onChanged,
    this.initialJobExperience,
    this.initialMbti,
    this.initialAppealStatus,
  }) : super(key: key);

  @override
  State<WorkInputKeyWordWrap> createState() => _WorkInputKeyWordWrapState();
}

class _WorkInputKeyWordWrapState extends State<WorkInputKeyWordWrap> {
  List<String> selectedexperience = [];
  List<String> selectedmbti = [];
  List<String> selectedStatuses = [];

  @override
  void initState() {
    super.initState();
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(WorkInputKeyWordWrap oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 초기값이 변경되면 업데이트
    if (widget.initialJobExperience != oldWidget.initialJobExperience ||
        widget.initialMbti != oldWidget.initialMbti ||
        widget.initialAppealStatus != oldWidget.initialAppealStatus) {
      _updateFromInitialValues();
    }
  }

  void _updateFromInitialValues() {
    // 초기값 설정
    selectedexperience = List<String>.from(widget.initialJobExperience ?? []);
    selectedmbti = List<String>.from(widget.initialMbti ?? []);
    selectedStatuses = List<String>.from(widget.initialAppealStatus ?? []);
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
      job_experience: selectedexperience,
      mbti: selectedmbti,
      appeal_status: selectedStatuses,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildButtonGroup(
          title: '💼 업직종 관련 경험',
          options: input_data.UserCareerInputKeyWordState.experienceOptions,
          selectedValues: selectedexperience,
          onTap: (value) {
            setState(() {
              if (selectedexperience.contains(value)) {
                selectedexperience.remove(value);
              } else {
                if (selectedexperience.length < 3) {
                  selectedexperience.add(value);
                }
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '🧠 MBTI',
          options: [
            'E: 외향',
            'S: 감각',
            'T: 사고',
            'J: 판단',
            'I: 내향',
            'N: 직관',
            'F: 감정',
            'P: 인식'
          ],
          selectedValues: selectedmbti,
          onTap: (value) {
            setState(() {
              if (selectedmbti.contains(value)) {
                selectedmbti.remove(value);
              } else {
                if (selectedmbti.length < 4) {
                  selectedmbti.add(value);
                }
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '😊 성격',
          options: input_data.UserCareerInputKeyWordState.appealOptions,
          selectedValues: selectedStatuses,
          onTap: (value) {
            setState(() {
              if (selectedStatuses.contains(value)) {
                selectedStatuses.remove(value);
              } else {
                if (selectedStatuses.length < 3) {
                  selectedStatuses.add(value);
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
