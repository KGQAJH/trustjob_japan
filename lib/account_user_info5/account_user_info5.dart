import 'package:flutter/material.dart';
import 'progress_bar.dart';
import 'keyword_input.dart';
import 'footer.dart';

class AccountUserInfo5 extends StatelessWidget {
  const AccountUserInfo5({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Container(
            color: Colors.white,
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 40,
                  color: Colors.white,
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 35, left: 10),
                  child: Row(
                    children: [
                      Image.asset(
                        'images/back.png',
                        width: 24,
                        height: 24,
                      ),
                      const SizedBox(width: 16),
                      const Text(
                        '정보입력',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF7851A9),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(
                  color: Color(0xFF7851A9),
                  thickness: 1,
                  height: 16,
                ),
                const ProgressBar(),
                const Padding(
                  padding: EdgeInsets.all(30.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      KeywordInput(label: '업종 관련 경험'),
                      SizedBox(height: 28),
                      KeywordInput(
                        label: '업종 관련 내 강점',
                        hasInfoIcon: true,
                      ),
                      SizedBox(height: 36),
                      KeywordInput(
                        label: '업직종 관련 어필',
                        hasInfoIcon: true,
                      ),
                      SizedBox(height: 36),
                      Text(
                        '자기소개',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      TextField(
                        decoration: InputDecoration(
                          hintText: '본인에 대한 내용을 자유롭게 적어주세요.',
                          hintStyle: TextStyle(
                            fontSize: 14,
                            color: Color(0xFFC2C2C2),
                          ),
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 5,
                      ),
                    ],
                  ),
                ),
                const NavigationButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
