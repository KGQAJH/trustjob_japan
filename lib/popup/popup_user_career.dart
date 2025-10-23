import 'package:flutter/material.dart';

class UserCareerOnlySort extends StatefulWidget {
  const UserCareerOnlySort({
    super.key,
    required this.onChanged,
  });

  /// 선택이 변경되면 호출됩니다.
  final void Function({
    required List<String> career,
  }) onChanged;

  @override
  State<UserCareerOnlySort> createState() => _WorkInputStateWrapOnlySortState();
}

class _WorkInputStateWrapOnlySortState extends State<UserCareerOnlySort> {
  /*───────────────────────────────────────────────
  │ 상태 변수
  └───────────────────────────────────────────────*/
  /// 키(신장) 범주 – ChoiceChip 단일 선택
  List<String> _selectedCareer = [];

  /*───────────────────────────────────────────────
  │ 공통: 작은 선택 버튼 그룹 빌더
  └───────────────────────────────────────────────*/
  Widget _buildButtonGroup({
    required String title,
    required List<String> options,
    required List<String> selectedValues,
    required void Function(String) onTap,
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
            final bool isSelected = selectedValues.contains(option);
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

  /*───────────────────────────────────────────────
  │ 내부 헬퍼: 콜백 한번에 호출
  └───────────────────────────────────────────────*/
  void _onChangedAll() {
    widget.onChanged(
      career: _selectedCareer,
    );
  }

  /*───────────────────────────────────────────────
  │ UI 빌드
  └───────────────────────────────────────────────*/
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /* ───────── 키(신장) 선택 ───────── */
        _buildButtonGroup(
          title: '💼경력',
          options: [
            '신입 입니다.',
            '처음 이직해요!',
            '2번째 이직이에요!',
            '여러번 이직했어요!',
          ],
          selectedValues: _selectedCareer,
          onTap: (value) {
            setState(() {
              // 단일 선택: 같은 버튼 두 번 누르면 해제
              if (_selectedCareer.contains(value)) {
                _selectedCareer.clear();
              } else {
                _selectedCareer = [value];
              }
            });
            _onChangedAll();
          },
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
