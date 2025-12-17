import 'package:flutter/material.dart';

class WorkInputStateWrap extends StatefulWidget {
  final Function({
    required double height,
    required List<String> body,
    required List<String> face,
  }) onChanged;
  final double? initialHeight;
  final List<String>? initialBody;
  final List<String>? initialFace;

  const WorkInputStateWrap({
    Key? key,
    required this.onChanged,
    this.initialHeight,
    this.initialBody,
    this.initialFace,
  }) : super(key: key);

  @override
  State<WorkInputStateWrap> createState() => _WorkInputStateWrapState();
}

class _WorkInputStateWrapState extends State<WorkInputStateWrap> {
  double selectedHeight = 170; // ← 이 줄 추가

  List<String> selectedBody = [];
  List<String> selectedFace = [];

  @override
  void initState() {
    super.initState();
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(WorkInputStateWrap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialHeight != oldWidget.initialHeight ||
        widget.initialBody != oldWidget.initialBody ||
        widget.initialFace != oldWidget.initialFace) {
      _updateFromInitialValues();
    }
  }

  void _updateFromInitialValues() {
    if (widget.initialHeight != null) {
      selectedHeight = widget.initialHeight!;
    }
    if (widget.initialBody != null) {
      selectedBody = List<String>.from(widget.initialBody!);
    }
    if (widget.initialFace != null) {
      selectedFace = List<String>.from(widget.initialFace!);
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
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.black : Colors.grey[200],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  option,
                  style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black),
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
      height: selectedHeight,
      body: selectedBody,
      face: selectedFace,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "키",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: Colors.amber[700],
            inactiveTrackColor: Colors.amber[100],
            thumbColor: Colors.amber,
            overlayColor: Colors.amber.withAlpha(32),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10.0),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 20.0),
          ),
          child: Slider(
            min: 140,
            max: 210,
            divisions: 70,
            value: selectedHeight,
            label: selectedHeight.round().toString(),
            onChanged: (value) {
              setState(() {
                selectedHeight = value;
              });
            },
          ),
        ),
        Center(
          child: Text(
            selectedHeight.round().toString(),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
          ),
        ),
        _buildButtonGroup(
          title: '💪 체형',
          options: [
            '슬림한',
            '슬림탄탄',
            '보통',
            '어꺠넓은',
            '듬직한',
            '근육있는',
            '통통',
          ],
          selectedValues: selectedBody,
          onTap: (value) {
            setState(() {
              if (selectedBody.contains(value)) {
                selectedBody.remove(value);
              } else {
                selectedBody = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '😊 얼굴상',
          options: [
            "청순한",
            "섹시한",
            "귀여운",
            "도도한",
            "우아한",
            "시크한",
            "털털한",
            "지적인",
            "강인한",
            "부드러운",
            "밝은",
            "순수한",
            "도발적인",
            "따뜻한",
            "도회적인",
            "몽환적인",
            "개성 있는",
            "러블리한",
            "청량한",
            "카리스마 있는"
          ],
          selectedValues: selectedFace,
          onTap: (value) {
            setState(() {
              if (selectedFace.contains(value)) {
                selectedFace.remove(value);
              } else {
                selectedFace = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
      ],
    );
  }
}
