import 'package:flutter/material.dart';

class WorkInputStateWrap2 extends StatefulWidget {
  final Function({
    required List<String> smoke,
    required List<String> drunk,
    required List<String> religion,
    required List<String> specialty,
  }) onChanged;
  final List<String>? initialSmoke;
  final List<String>? initialDrunk;
  final List<String>? initialReligion;
  final List<String>? initialSpecialty;

  const WorkInputStateWrap2({
    Key? key,
    required this.onChanged,
    this.initialSmoke,
    this.initialDrunk,
    this.initialReligion,
    this.initialSpecialty,
  }) : super(key: key);

  @override
  State<WorkInputStateWrap2> createState() => _WorkInputStateWrap2State();
}

class _WorkInputStateWrap2State extends State<WorkInputStateWrap2> {
  List<String> selectedSmoke = [];
  List<String> selectedDrunk = [];
  List<String> selectedReligion = [];
  List<String> selectedSpecialty = [];

  @override
  void initState() {
    super.initState();
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(WorkInputStateWrap2 oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSmoke != oldWidget.initialSmoke ||
        widget.initialDrunk != oldWidget.initialDrunk ||
        widget.initialReligion != oldWidget.initialReligion ||
        widget.initialSpecialty != oldWidget.initialSpecialty) {
      _updateFromInitialValues();
    }
  }

  void _updateFromInitialValues() {
    if (widget.initialSmoke != null) {
      selectedSmoke = List<String>.from(widget.initialSmoke!);
    }
    if (widget.initialDrunk != null) {
      selectedDrunk = List<String>.from(widget.initialDrunk!);
    }
    if (widget.initialReligion != null) {
      selectedReligion = List<String>.from(widget.initialReligion!);
    }
    if (widget.initialSpecialty != null) {
      selectedSpecialty = List<String>.from(widget.initialSpecialty!);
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
      ],
    );
  }

  void _onChangedAll() {
    widget.onChanged(
        smoke: selectedSmoke,
        drunk: selectedDrunk,
        religion: selectedReligion,
        specialty: selectedSpecialty);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildButtonGroup(
          title: '🚬 흡연 여부',
          options: [
            "비흡연",
            "금연중",
            "전자담배",
            "흡연중",
          ],
          selectedValues: selectedSmoke,
          onTap: (value) {
            setState(() {
              if (selectedSmoke.contains(value)) {
                selectedSmoke.remove(value);
              } else {
                selectedSmoke = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
        const SizedBox(height: 30),
        _buildButtonGroup(
          title: '🍺 음주 여부',
          options: [
            '안 마셔요',
            '가끔 마셔요',
            '즐기는 편',
          ],
          selectedValues: selectedDrunk,
          onTap: (value) {
            setState(() {
              if (selectedDrunk.contains(value)) {
                selectedDrunk.remove(value);
              } else {
                selectedDrunk = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
        const SizedBox(height: 30),
        _buildButtonGroup(
          title: '✝️ 종교',
          options: [
            "무교",
            "기독교",
            "천주교",
            "불교",
            "원불교",
            "기타",
            "선택안함",
          ],
          selectedValues: selectedReligion,
          onTap: (value) {
            setState(() {
              if (selectedReligion.contains(value)) {
                selectedReligion.remove(value);
              } else {
                selectedReligion = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
        const SizedBox(height: 30),
        _buildButtonGroup(
          title: '⭐ 특기',
          options: [
            "커뮤니케이션",
            "문제 해결 능력",
            "팀워크/협업",
            "빠른 학습 능력",
            "리더십",
            "시간 관리",
            "멀티태스킹",
            "문서 작성",
            "프레젠테이션/발표",
            "서비스 마인드",
            "외국어 능력",
            "데이터 분석",
            "디자인 툴 활용",
            "SNS·콘텐츠 제작",
            "마케팅 감각",
            "협상·세일즈 스킬",
            "창의적인 아이디어",
            "분석적 사고",
            "통계 해석",
            "스트레스 관리",
            "긍정 마인드",
            "글로벌 이해",
          ],
          selectedValues: selectedSpecialty,
          onTap: (value) {
            setState(() {
              if (selectedSpecialty.contains(value)) {
                selectedSpecialty.remove(value);
              } else {
                if (selectedSpecialty.length < 3) {
                  selectedSpecialty.add(value);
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
