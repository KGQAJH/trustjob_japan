import 'package:flutter/material.dart';

/// 규모 필터 전용 위젯 (유저 검색용)
/// 인원수 기반으로 규모 분류
class ScaleFilterWrap extends StatefulWidget {
  final Function({
    required List<String> scale,
  }) onChanged;
  final List<String>? initialScale;

  const ScaleFilterWrap({
    Key? key,
    required this.onChanged,
    this.initialScale,
  }) : super(key: key);

  @override
  State<ScaleFilterWrap> createState() => _ScaleFilterWrapState();
}

class _ScaleFilterWrapState extends State<ScaleFilterWrap> {
  List<String> selectedScale = [];

  // 규모 옵션
  final List<String> _scaleOptions = [
    '대기업',
    '중견기업',
    '중소기업',
    '스타트업',
    '업체',
  ];

  @override
  void initState() {
    super.initState();
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(ScaleFilterWrap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialScale != oldWidget.initialScale) {
      _updateFromInitialValues();
    }
  }

  void _updateFromInitialValues() {
    if (widget.initialScale != null) {
      selectedScale = List<String>.from(widget.initialScale!);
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
      scale: selectedScale,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildButtonGroup(
          title: '규모',
          options: _scaleOptions,
          selectedValues: selectedScale,
          onTap: (value) {
            setState(() {
              if (selectedScale.contains(value)) {
                selectedScale.remove(value);
              } else {
                selectedScale = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
      ],
    );
  }
}

