import 'package:flutter/material.dart';
import '../login.dart'; // 로그인 페이지 import

class LoginButton extends StatelessWidget {
  const LoginButton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // 로그인 페이지로 이동
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => LoginScreen()),
        );
      },
      child: Text(
        '로그인',
        style: TextStyle(
          color: Color.fromARGB(255, 0, 0, 0),
          fontSize: 13,
          fontFamily: 'NotoSansKR-Bold',
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
