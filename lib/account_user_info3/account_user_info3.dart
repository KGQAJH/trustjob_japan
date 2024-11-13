import 'package:flutter/material.dart';
import 'fixed_bar.dart';
import 'header.dart';
import 'progress_bar.dart';
import 'input_data.dart';
import 'footer.dart';
import '../career.dart';

class AccountUserInfo3 extends StatelessWidget {
  final Career career; // Career 객체를 받아올 수 있도록 추가

  const AccountUserInfo3({Key? key, required this.career}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          color: Colors.white,
          child: Column(
            children: [
              const FixedBar(),
              const Header(),
              const ProgressBar(),
              InputData(career: career), // Career 객체를 InputData에 전달
              const Footer(),
            ],
          ),
        ),
      ),
    );
  }
}
