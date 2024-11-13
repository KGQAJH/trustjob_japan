import 'package:flutter/material.dart';

class ChooseSection extends StatefulWidget {
  const ChooseSection({Key? key}) : super(key: key);

  @override
  ChooseSectionState createState() => ChooseSectionState();
}

class ChooseSectionState extends State<ChooseSection> {
  String selectedOption = '개인';

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.only(top: 9),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          GestureDetector(
            onTap: () {
              setState(() {
                selectedOption = '개인';
              });
            },
            child: Column(
              children: [
                Text(
                  '개인',
                  style: TextStyle(
                    color: selectedOption == '개인'
                        ? const Color(0xFF7851A9)
                        : const Color(0xFF9E9E9E),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 7),
                Container(
                  height: 2,
                  width: 40,
                  color: selectedOption == '개인'
                      ? const Color(0xFF7851A9)
                      : Colors.transparent,
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() {
                selectedOption = '업체';
              });
            },
            child: Column(
              children: [
                Text(
                  '업체',
                  style: TextStyle(
                    color: selectedOption == '업체'
                        ? const Color(0xFF7851A9)
                        : const Color(0xFF9E9E9E),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 7),
                Container(
                  height: 2,
                  width: 40,
                  color: selectedOption == '업체'
                      ? const Color(0xFF7851A9)
                      : Colors.transparent,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
