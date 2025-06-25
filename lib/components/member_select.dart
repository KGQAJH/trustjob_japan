import 'package:flutter/material.dart';

class MemberTypeSelector extends StatefulWidget {
  final String personalText;
  final String businessText;
  final Function(bool isPersonal)? onSelectionChanged;
  final double horizontalPadding; // 외부에서 패딩 조절 가능
  final double buttonMargin; // 밑줄 선의 좌우 마진
  final double verticalPadding;

  const MemberTypeSelector({
    Key? key,
    required this.personalText,
    required this.businessText,
    this.onSelectionChanged,
    this.horizontalPadding = 25.0, // ✅ 기본값 20
    this.buttonMargin = 0.0,
    this.verticalPadding = 10.0,
  }) : super(key: key);

  @override
  _MemberTypeSelectorState createState() => _MemberTypeSelectorState();
}

class _MemberTypeSelectorState extends State<MemberTypeSelector> {
  bool _isPersonalSelected = true;

  void _toggleMemberType(bool isPersonal) {
    setState(() {
      _isPersonalSelected = isPersonal;
      widget.onSelectionChanged?.call(isPersonal);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: widget.horizontalPadding,
        vertical: widget.verticalPadding,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: _buildMemberTypeButton(widget.personalText, _isPersonalSelected),
          ),
          Expanded(
            child: _buildMemberTypeButton(widget.businessText, !_isPersonalSelected),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberTypeButton(String text, bool isSelected) {
    return InkWell(
      onTap: () => _toggleMemberType(text == widget.personalText),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 5),
          Text(
            text,
            style: TextStyle(
              fontFamily: 'NotoSans',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isSelected ? const Color(0xFF7851A9) : const Color(0xFF9E9E9E),
            ),
          ),
          const SizedBox(height: 10),
          if (isSelected)
            Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: widget.buttonMargin),
              color: const Color(0xFF7851A9),
            ),
        ],
      ),
    );
  }
}
