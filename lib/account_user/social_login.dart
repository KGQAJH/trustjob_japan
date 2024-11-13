import 'package:flutter/material.dart';

class SocialLogin extends StatelessWidget {
  const SocialLogin({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.only(top: 15),
      child: Column(
        children: [
          const Text(
            '간편 가입',
            style: TextStyle(
              color: Color(0xFF364135),
              fontSize: 14,
              fontWeight: FontWeight.bold,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'images/naver.png',
                width: 33,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 4),
              const Text(
                '네이버',
                style: TextStyle(
                  color: Color(0xFF929292),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Inter',
                ),
              ),
              const SizedBox(width: 9),
              Image.asset(
                'images/kakao.png',
                width: 33,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 4),
              const Text(
                '카카오',
                style: TextStyle(
                  color: Color(0xFF929292),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Inter',
                ),
              ),
              const SizedBox(width: 9),
              Image.asset(
                'images/google.png',
                width: 28,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 9),
              const Text(
                '구글',
                style: TextStyle(
                  color: Color(0xFF929292),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Inter',
                ),
              ),
              const SizedBox(width: 10),
              Image.asset(
                'images/apple.png',
                width: 27,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 10),
              const Text(
                '애플',
                style: TextStyle(
                  color: Color(0xFF929292),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Container(
            height: 4,
            color: const Color(0xFFF5F5F5),
          ),
        ],
      ),
    );
  }
}
