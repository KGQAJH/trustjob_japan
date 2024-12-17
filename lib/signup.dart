import 'package:flutter/material.dart';
import 'account.dart'; // AccountForm 파일 import

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TrustJob',
      initialRoute: '/',
      routes: {
        '/': (context) => const AccountForm(), // 기본 화면
        '/signup': (context) => const SignUpScreen(), // 가입 완료 화면 등록
      },
    );
  }
}

class SignUpScreen extends StatelessWidget {
  const SignUpScreen({Key? key}) : super(key: key);
  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('가입 완료'),
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '가입이 완료되었습니다!',
              style: TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildButton(
                  context: context,
                  text: '홈으로 이동',
                  color: Colors.white,
                  textColor: Colors.black,
                  onPressed: () {
                    //if (type == 'corp') { 회사인지? 유저인지? 확인하는 소스 필요
                      //Navigator.pushNamed(context, '/home_data_corp');
                    //} else {
                      Navigator.pushNamed(context, '/home_belogin');
                    }
                  //},
                ),
                _buildButton(
                  context: context,
                  text: '정보 등록하기',
                  color: const Color(0xff7851a9),
                  textColor: Colors.white,
                  onPressed: () {
                    //if (type == 'corp') { 회사인지? 유저인지? 확인하는 소스 필요
                      //Navigator.pushNamed(context, '/home_data_corp');
                    //} else {
                      Navigator.pushNamed(context, '/career_user_input_1');
                    }
                  //},
                ),
              ]
            )
          ]
        )
      )
    );
  }
  // 버튼 위젯
  Widget _buildButton({
    required BuildContext context,
    required String text,
    required Color color,
    required Color textColor,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 130,
        height: 35,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: const Color(0xffc2c2c2), width: 0.5),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 14,
            color: textColor,
            fontWeight: FontWeight.bold,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}



