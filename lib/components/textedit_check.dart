import 'package:flutter/material.dart';

class TextEditCheck extends StatefulWidget {
  final String mainText; // 레이블 텍스트
  final String domesticText; // 국내 버튼 텍스트
  final String overseasText; // 국외 버튼 텍스트
  final bool isDomesticSelected; // 초기 선택값

  const TextEditCheck({
    Key? key,
    required this.mainText, // 메인 텍스트 필수
    required this.domesticText, // 국내 버튼 텍스트 필수
    required this.overseasText, // 국외 버튼 텍스트 필수
    this.isDomesticSelected = true, // 기본값: 국내 선택
  }) : super(key: key);

  @override
  _TextEditCheckState createState() => _TextEditCheckState();
}

class _TextEditCheckState extends State<TextEditCheck> {
  late bool _isDomesticSelected;

  @override
  void initState() {
    super.initState();
    _isDomesticSelected = widget.isDomesticSelected; // 초기 선택값 설정
  }

  void _toggleSelection(bool isDomestic) {
    setState(() {
      _isDomesticSelected = isDomestic;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 40), // 좌우 여백 추가
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          color: Colors.white, // 내부 흰색 배경
          child: Row(
            children: [
              Text(
                widget.mainText, // 외부에서 전달받은 레이블 텍스트
                style: const TextStyle(
                  color: Color(0xFF9E9E9E),
                  fontSize: 15,
                  fontFamily: 'NotoSansKR',
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(width: 48),
              Row(
                children: [
                  _ToggleButton(
                    text: widget.domesticText,
                    isSelected: _isDomesticSelected,
                    onTap: () => _toggleSelection(true),
                  ),
                  _ToggleButton(
                    text: widget.overseasText,
                    isSelected: !_isDomesticSelected,
                    onTap: () => _toggleSelection(false),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Divider로 구분선 추가
        const Divider(
          height: 1,
          color: Color(0xFFF3F3F3), // 선 색상
          thickness: 1,
          indent: 40, // 좌측 여백
          endIndent: 40, // 우측 여백
        ),
      ],
    );
  }
}

class _ToggleButton extends StatelessWidget {
  final String text;
  final bool isSelected;
  final VoidCallback onTap;

  const _ToggleButton({
    Key? key,
    required this.text,
    required this.isSelected,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap, // 버튼 클릭 시 호출
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF3F3F3) : Colors.white,
          border: Border.all(color: const Color(0xFFD9D9D9)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Text(
          text,
          style: const TextStyle(
            color: Color(0xFF9E9E9E),
            fontFamily: 'NotoSansKR',
            fontSize: 12,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
