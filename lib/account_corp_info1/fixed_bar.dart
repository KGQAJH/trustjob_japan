import 'package:flutter/material.dart';

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      height: 40,
      width: double.infinity,
    );
  }
}
