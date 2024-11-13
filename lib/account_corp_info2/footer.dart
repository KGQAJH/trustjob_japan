import 'package:flutter/material.dart';
import '../login/login_screen.dart';
import '../account_corp_info3/account_corp_info3.dart';

class Footer extends StatelessWidget {
  const Footer({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(19, 15, 19, 75),
      margin: const EdgeInsets.only(top: 117),
      decoration: const BoxDecoration(
        color: Colors.white, // color를 decoration 내에 지정
        border: Border(
          top: BorderSide(color: Color(0xFF9E9E9E)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton(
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
                side: const BorderSide(color: Color(0xFF9E9E9E)),
                padding: const EdgeInsets.symmetric(vertical: 9),
              ),
              child: const Text('이전'),
            ),
          ),
          const SizedBox(width: 22),
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AccountCorpInfo3(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: const Color(0xFF7851A9),
                padding: const EdgeInsets.symmetric(vertical: 9),
              ),
              child: const Text('다음'),
            ),
          ),
        ],
      ),
    );
  }
}
