import 'package:flutter/material.dart';
import 'fixed_bar.dart';
import 'header.dart';
import 'progress_bar.dart';
import 'input_data.dart';
import 'footer.dart';

class AccountUserInfo4 extends StatelessWidget {
  const AccountUserInfo4({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Container(
          color: Colors.white,
          constraints: const BoxConstraints(maxWidth: 360),
          child: const Column(
            children: [
              FixedBar(),
              Header(),
              ProgressBar(),
              InputData(),
              Footer(),
            ],
          ),
        ),
      ),
    );
  }
}
