import 'package:flutter/material.dart';
import '../login/login_screen.dart';

class InputData extends StatelessWidget {
  const InputData({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(30, 123, 30, 255),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 76, horizontal: 1),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  RichText(
                    textAlign: TextAlign.center,
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                      children: [
                        TextSpan(text: '업체 등록이 '),
                        TextSpan(
                          text: '완료',
                          style: TextStyle(color: Color(0xFF7851A9)),
                        ),
                        TextSpan(text: ' 되었어요!\n\n'),
                        TextSpan(
                          text: '[소개소]',
                          style: TextStyle(fontSize: 13),
                        ),
                        TextSpan(
                          text: ' 업소의 등급은 ',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF9E9E9E),
                          ),
                        ),
                        TextSpan(
                          text: '[새내기]',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF7851A9),
                          ),
                        ),
                        TextSpan(
                          text: ' 으로 측정되었습니다!',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF9E9E9E),
                          ),
                        ),
                        TextSpan(
                          text: '\n\n(AI 매칭까지는 티켓 등록일 기준 최소 1일부터 7일이 소요됩니다.)',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF9E9E9E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 43),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LoginScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.black,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFC2C2C2)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 31,
                            vertical: 9,
                          ),
                        ),
                        child: const Text('홈으로 이동'),
                      ),
                      const SizedBox(width: 20),
                      ElevatedButton(
                        onPressed: () {},
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: const Color(0xFF7851A9),
                          side: const BorderSide(color: Color(0xFFC2C2C2)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 37,
                            vertical: 9,
                          ),
                        ),
                        child: const Text('매칭 결과'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
