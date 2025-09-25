import 'package:flutter/material.dart';
import 'package:trustjob/account/account_type.dart';
import '../none_used/account(리뉴얼전).dart'; // 회원가입 페이지 import

class AccountActBtn extends StatelessWidget {
  const AccountActBtn({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // 회원 가입 페이지로 이동
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => AccountType()),
        );
      },
      child: Text(
        '회원가입',
        style: TextStyle(
          fontFamily: 'NotoSansKR',
          color: Color(0xFF929292),
        ),
      ),
    );
  }
}


