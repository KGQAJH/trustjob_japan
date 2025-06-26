import 'package:flutter/material.dart';
import '/function/back_act_btn.dart';

class TopNavigationAccount extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final int highlightedStep; // 0 ~ 5

  const TopNavigationAccount({
    Key? key,
    required this.title,
    this.onBack,
    this.highlightedStep = 0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 🔹 상단 네비게이션
        Padding(
          padding: const EdgeInsets.only(left: 10, top: 30),
          child: Row(
            children: [
              BackActButton(onPressed: onBack),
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

        // 🔹 진행도 바 (전체폭, 여백 없음)
        SizedBox(
          height: 3,
          width: double.infinity,
          child: Stack(
            children: [
              // 회색 전체 배경
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              // 보라색 진행된 부분
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: highlightedStep / 5,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF7851A9),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
