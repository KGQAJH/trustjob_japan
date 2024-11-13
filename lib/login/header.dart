import 'package:flutter/material.dart';

class Header extends StatelessWidget {
  const Header({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 10, top: 35),
          child: Row(
            children: [
              Image.asset(
                'images/back.png',
                width: 24,
                height: 24,
              ),
              const SizedBox(width: 16),
              const Text(
                '로그인',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF7851A9),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          height: 1,
          color: const Color(0xFF7851A9),
        ),
      ],
    );
  }
}
