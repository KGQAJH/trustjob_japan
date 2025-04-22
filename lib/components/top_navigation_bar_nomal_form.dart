import 'package:flutter/material.dart';
import '/function/back_act_btn.dart'; // BackActButton import

class TopNavigationBarNomalForm extends StatelessWidget {
  final String title;
  final VoidCallback? onBack; // ✅ 추가

  const TopNavigationBarNomalForm({
    Key? key,
    required this.title,
    this.onBack, // ✅ 선택적 콜백
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 10, top: 30),
          child: Row(
            children: [
              BackActButton(onPressed: onBack), // ✅ 수정된 BackActButton
              const SizedBox(width: 0),
              Text(
                title,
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
        Container(height: 1, color: const Color(0xFF7851A9)),
      ],
    );
  }
}

