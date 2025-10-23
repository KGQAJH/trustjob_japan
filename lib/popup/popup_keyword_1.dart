import 'package:flutter/material.dart';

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
          options: [
            "개발",
            "데이터 분석",
            "디자인",
            "기획/PM",
            "마케팅/광고",
            "영업/CS",
            "금융/회계",
            "법률/정책",
            "의료/보건",
            "교육/강사",
            "제조/엔지니어",
            "건축/설계",
            "부동산",
            "물류/운송",
            "예술/미디어",
            "스포츠/트레이너",
            "요식업/푸드",
            "패션/뷰티",
            "서비스업",
            "관광/항공"
          ],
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
          options: [
            '차분한',
            '쿨한',
            '현실적인',
            '신중한',
            '상냥한',
            '자상한',
            '꼼꼼한',
            '센스있는',
            '창의적인',
            '도도한',
            '열정적인',
            '낙천적인',
            '리더형',
            '유머있는',
            '귀여운',
            '조용한',
            '신뢰적인',
            '사교적인',
            '성실한',
            '느긋한',
            '논리적인',
            '센치한',
            '사고적인'
          ],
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
