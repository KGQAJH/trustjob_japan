import 'package:flutter/material.dart';

class PopupCorpInfo extends StatefulWidget {
  final Function({
    required List<String> employee,
    required List<String> sales,
  }) onChanged;
  final List<String>? initialEmployee;
  final List<String>? initialSales;

  const PopupCorpInfo({
    Key? key,
    required this.onChanged,
    this.initialEmployee,
    this.initialSales,
  }) : super(key: key);

  @override
  State<PopupCorpInfo> createState() => _CorpInfoWrapState();
}

class _CorpInfoWrapState extends State<PopupCorpInfo> {
  List<String> selectedemployee = [];
  List<String> selectedsales = [];

  @override
  void initState() {
    super.initState();
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(PopupCorpInfo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialEmployee != oldWidget.initialEmployee ||
        widget.initialSales != oldWidget.initialSales) {
      _updateFromInitialValues();
    }
  }

  void _updateFromInitialValues() {
    if (widget.initialEmployee != null) {
      selectedemployee = List<String>.from(widget.initialEmployee!);
    }
    if (widget.initialSales != null) {
      selectedsales = List<String>.from(widget.initialSales!);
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
      employee: selectedemployee,
      sales: selectedsales,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildButtonGroup(
          title: '직원 수',
          options: [
            '10명 미만',
            '10명 이상',
            '30명 이상',
            '50명 이상',
            '100명 이상',
            '300명 이상',
            '500명 이상'
          ],
          selectedValues: selectedemployee,
          onTap: (value) {
            setState(() {
              if (selectedemployee.contains(value)) {
                selectedemployee.remove(value);
              } else {
                selectedemployee = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
        _buildButtonGroup(
          title: '연매출',
          options: ['10억 미만', '10억 이상', '30억 이상', '50억 이상'],
          selectedValues: selectedsales,
          onTap: (value) {
            setState(() {
              if (selectedsales.contains(value)) {
                selectedsales.remove(value);
              } else {
                selectedsales = [value]; // 단일 선택
              }
              _onChangedAll();
            });
          },
        ),
      ],
    );
  }
}
