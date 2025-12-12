import 'package:flutter/material.dart';

/// 키·체형·얼굴 선택 전용 위젯 (정렬 팝업에서 사용)
/// -----------------------------------------------------------------------------
/// * 키(신장) : _heightRanges 중 하나만 단일 선택 (예: "170 이상 ~ 175 미만")
/// * 체형·얼굴 : 예시 값으로 단일 선택
/// * 값이 바뀔 때마다 [onChanged] 콜백으로 부모 위젯에 전달
/// -----------------------------------------------------------------------------
class WorkInputStateWrapOnlySort extends StatefulWidget {
  const WorkInputStateWrapOnlySort({
    super.key,
    required this.onChanged,
  });

  /// 선택이 변경되면 호출됩니다.
  final void Function({
    required List<String> heightRanges,
    required List<String> body,
    required List<String> face,
  }) onChanged;

  @override
  State<WorkInputStateWrapOnlySort> createState() =>
      _WorkInputStateWrapOnlySortState();
}

class _WorkInputStateWrapOnlySortState
    extends State<WorkInputStateWrapOnlySort> {
  /*───────────────────────────────────────────────
  │ 상태 변수
  └───────────────────────────────────────────────*/
  /// 키(신장) 범주 – ChoiceChip 단일 선택
  List<String> _selectedHeightRanges = [];

  /// 체형·얼굴 – 단일 선택 예시
  List<String> _selectedBody = [];
  List<String> _selectedFace = [];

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
                  color: isSelected ? Colors.black : Colors.white,
                  border: Border.all(
                    color: isSelected ? Colors.black : Colors.grey,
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
      heightRanges: _selectedHeightRanges,
      body: _selectedBody,
      face: _selectedFace,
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
          title: '키',
          options: [
            '150 미만',
            '150 이상 ~ 160 미만',
            '160 이상 ~ 170 미만',
            '170 이상 ~ 175 미만',
            '175 이상 ~ 180 미만',
            '180 이상',
          ],
          selectedValues: _selectedHeightRanges,
          onTap: (value) {
            setState(() {
              // 단일 선택: 같은 버튼 두 번 누르면 해제
              if (_selectedHeightRanges.contains(value)) {
                _selectedHeightRanges.clear();
              } else {
                _selectedHeightRanges = [value];
              }
            });
            _onChangedAll();
          },
        ),
        const SizedBox(height: 24),

        /* ───────── 체형 선택 ───────── */
        _buildButtonGroup(
          title: '체형',
          options: [
            '슬림한',
            '슬림탄탄',
            '보통',
            '어꺠넓은',
            '듬직한',
            '근육있는',
            '통통',
          ],
          selectedValues: _selectedBody,
          onTap: (value) {
            setState(() {
              if (_selectedBody.contains(value)) {
                _selectedBody.remove(value);
              } else {
                _selectedBody = [value]; // 단일 선택
              }
            });
            _onChangedAll();
          },
        ),

        /* ───────── 얼굴상 선택 ───────── */
        _buildButtonGroup(
          title: '얼굴상',
          options: [
            '청순한',
            '섹시한',
            '귀여운',
            '도도한',
            '우아한',
            '시크한',
            '털털한',
            '지적인',
            '강인한',
            '부드러운',
            '밝은',
            '순수한',
            '도발적인',
            '따뜻한',
            '도회적인',
            '몽환적인',
            '개성있는',
            '러블리한',
            '청량한',
            '카리스마 있는',
          ],
          selectedValues: _selectedFace,
          onTap: (value) {
            setState(() {
              if (_selectedFace.contains(value)) {
                _selectedFace.remove(value);
              } else {
                _selectedFace = [value]; // 단일 선택
              }
            });
            _onChangedAll();
          },
        ),
      ],
    );
  }
}
