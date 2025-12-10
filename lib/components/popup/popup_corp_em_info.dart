import 'package:flutter/material.dart';
import '../../input_data/corp/4_select_target_info.dart' as input_data;

class PopupEmCorpInfo extends StatefulWidget {
  final Function({
    required List<String> gender,
    required List<String> nationality,
    required List<String> age,
    required List<String> career,
  }) onChanged;

  final List<String>? initialGender;
  final List<String>? initialNationality;
  final List<String>? initialAge;
  final List<String>? initialCareer;

  const PopupEmCorpInfo({
    Key? key,
    required this.onChanged,
    this.initialGender,
    this.initialNationality,
    this.initialAge,
    this.initialCareer,
  }) : super(key: key);

  @override
  State<PopupEmCorpInfo> createState() => _CorpEmInfoWrapState();
}

class _CorpEmInfoWrapState extends State<PopupEmCorpInfo> {
  List<String> _selectedGender = [];
  List<String> _selectedNationality = [];
  List<String> _selectedAge = [];
  List<String> _selectedCareer = [];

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
        gender: _selectedGender,
        nationality: _selectedNationality,
        age: _selectedAge,
        career: _selectedCareer);
  }

  @override
  void initState() {
    super.initState();
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(PopupEmCorpInfo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialGender != oldWidget.initialGender ||
        widget.initialNationality != oldWidget.initialNationality ||
        widget.initialAge != oldWidget.initialAge ||
        widget.initialCareer != oldWidget.initialCareer) {
      _updateFromInitialValues();
    }
  }

  void _updateFromInitialValues() {
    // 초기값 설정
    if (widget.initialGender != null) {
      _selectedGender = List.from(widget.initialGender!);
    }
    if (widget.initialNationality != null) {
      _selectedNationality = List.from(widget.initialNationality!);
    }
    if (widget.initialAge != null) {
      _selectedAge = List.from(widget.initialAge!);
    }
    if (widget.initialCareer != null) {
      _selectedCareer = List.from(widget.initialCareer!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildButtonGroup(
          title: '지원자 성별',
          options: input_data.CorpCareerInputTargetState.genderOptions,
          selectedValues: _selectedGender,
          onTap: (value) {
            setState(() {
              if (_selectedGender.contains(value)) {
                _selectedGender.remove(value);
              } else {
                _selectedGender = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '지원자 국적 (최대 3개)',
          options: input_data.CorpCareerInputTargetState.nationalityOptions,
          selectedValues: _selectedNationality,
          onTap: (value) {
            setState(() {
              if (_selectedNationality.contains(value)) {
                _selectedNationality.remove(value);
              } else {
                if (_selectedNationality.length < 3) {
                  _selectedNationality.add(value); // 최대 3개 선택
                }
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '지원자 나이대',
          options: input_data.CorpCareerInputTargetState.ageOptions,
          selectedValues: _selectedAge,
          onTap: (value) {
            setState(() {
              if (_selectedAge.contains(value)) {
                _selectedAge.remove(value);
              } else {
                if (_selectedAge.length < 4) {
                  _selectedAge.add(value);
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
