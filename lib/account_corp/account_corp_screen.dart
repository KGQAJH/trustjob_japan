import 'package:flutter/material.dart';
import 'fixed_bar.dart';
import 'header.dart';
import 'choose_section.dart';
import 'social_login.dart';
import 'account_form.dart';

class AccountCorpScreen extends StatelessWidget {
  const AccountCorpScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Container(
          color: Colors.white,
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.symmetric(horizontal: 16), // 필요시 패딩 추가
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FixedBar(),
              Header(),
              ChooseSection(),
              SocialLogin(),
              AccountForm(),
            ],
          ),
        ),
      ),
    );
  }
}
