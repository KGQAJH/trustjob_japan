import 'package:flutter/material.dart';
import '../career_popup3/career_popup3.dart'; // 정확한 경로로 수정

class KeywordInput extends StatelessWidget {
  final String label;
  final bool hasInfoIcon;

  const KeywordInput({
    Key? key,
    required this.label,
    this.hasInfoIcon = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (hasInfoIcon) ...[
              const SizedBox(width: 8),
              Image.asset(
                'images/bang.png',
                width: 18,
                height: 18,
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    const PopupCareer3(), // CareerPopup3 위젯이 정의되어 있다고 가정
              ),
            );
          },
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 70),
            side: const BorderSide(color: Color(0xFFC2C2C2)),
          ),
          child: const Text(
            '+ 키워드 추가하기',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFFC2C2C2),
            ),
          ),
        ),
      ],
    );
  }
}
