import 'package:flutter/material.dart';
import '/function/back_act_btn.dart'; // BackActButton import

class TopNavigationBarNomalForm extends StatelessWidget {
  final String title;

  const TopNavigationBarNomalForm({
    Key? key,
    required this.title, // 동적으로 텍스트를 받는 매개변수
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 10, top: 30),
          child: Row(
            children: [
              const BackActButton(), // 공통 BackActButton 사용
              const SizedBox(width: 0),
              Text(
                title, // 동적으로 텍스트 설정
                style: const TextStyle(
                  fontFamily: 'NotoSans',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF7851A9),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        Container(
          height: 1,
          color: const Color(0xFF7851A9),
        ),
      ],
    );
  }
}
