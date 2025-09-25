import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SnsBtn extends StatelessWidget {
  final String mainText; // 메인 텍스트
  final List<Map<String, dynamic>> snsButtons; // SNS 버튼 리스트

  const SnsBtn({
    Key? key,
    required this.mainText,
    required this.snsButtons,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Text(
            mainText,
            style: const TextStyle(
              fontFamily: 'NotoSansKR',
              fontSize: 15,
              color: Color(0xFF364135),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: snsButtons.map((sns) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: GestureDetector(
                onTap: sns['onPressed'], // 각 버튼별 onPressed 동작 연결
                child: Row(
                  children: [
                    SvgPicture.asset(
                      sns['icon'] ?? '',
                      width: 28,
                      height: 28,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      sns['text'] ?? '',
                      style: const TextStyle(
                        fontFamily: 'NotoSansKR',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF929292),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
