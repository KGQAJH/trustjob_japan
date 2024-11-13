import 'package:flutter/material.dart';
import '../career_popup/career_popup.dart'; // CareerPopup 페이지 import
import '../account_user_info4/account_user_info4.dart';
import '../account_user_info1/account_user_info1.dart';
import '../career.dart'; // Career 클래스 import

class InputData extends StatelessWidget {
  const InputData({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F5F5),
      width: double.infinity,
      child: Column(
        children: [
          const SizedBox(height: 53),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CareerPopup(),
                ),
              );
            },
            child: Container(
              width: 300,
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFC2C2C2)),
              ),
              child: const Center(
                child: Text(
                  '+ 경력 추가하기',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFFC2C2C2),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 391),
          Container(
            padding: const EdgeInsets.fromLTRB(19, 15, 19, 75),
            decoration: const BoxDecoration(
              color: Colors.white,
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
                          builder: (context) => const AccountUserInfo1(),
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
                          builder: (context) => const AccountUserInfo4(),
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
          ),
        ],
      ),
    );
  }
}
