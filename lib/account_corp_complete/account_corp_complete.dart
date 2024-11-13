import 'package:flutter/material.dart';
import 'fixed_bar.dart';
import 'header.dart';
import 'input_data.dart';

class AccountCorpComplete extends StatelessWidget {
  const AccountCorpComplete({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Colors.white,
        child: const Column(
          children: [
            FixedBar(),
            Header(),
            InputData(),
          ],
        ),
      ),
    );
  }
}
