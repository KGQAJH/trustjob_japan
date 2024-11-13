import 'package:flutter/material.dart';
import 'fixed_bar.dart';
import 'header.dart';
import 'progress_bar.dart';
import 'input_data.dart';
import 'footer.dart';

class AccountCorpInfo1 extends StatelessWidget {
  const AccountCorpInfo1({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          color: Colors.white,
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
