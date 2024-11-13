import 'package:flutter/material.dart';

class SnsLogin extends StatelessWidget {
  const SnsLogin({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 44),
        const Text(
          '간편 로그인',
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFF364135),
          ),
        ),
        const SizedBox(height: 7),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildSnsButton('images/naver.png', '네이버'),
            const SizedBox(width: 15),
            _buildSnsButton('images/kakao.png', '카카오'),
            const SizedBox(width: 15),
            _buildSnsButton('images/google.png', '구글'),
            const SizedBox(width: 15),
            _buildSnsButton('images/apple.png', '애플'),
          ],
        ),
      ],
    );
  }

  Widget _buildSnsButton(String iconUrl, String text) {
    return Row(
      mainAxisSize: MainAxisSize.max, // Row 위젯이 가로로 확장되도록 설정
      children: [
        Image.asset(iconUrl, width: 28, height: 28),
        const SizedBox(width: 10),
        Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF929292),
          ),
        ),
      ],
    );
  }
}
