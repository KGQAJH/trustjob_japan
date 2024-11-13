import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Keyword Job'),
        ),
        body: const KeywordJob(),
      ),
    );
  }
}

class KeywordJob extends StatelessWidget {
  const KeywordJob({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 33, 72, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildKeywordItem('1', 'DB에서 추출'),
          const SizedBox(height: 20),
          _buildKeywordItem('2', 'DB에서 추출'),
          const SizedBox(height: 20),
          _buildKeywordItem('3', 'DB에서 추출'),
          const SizedBox(height: 20),
          _buildKeywordItem('4', 'DB에서 추출'),
        ],
      ),
    );
  }

  Widget _buildKeywordItem(String number, String text) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 1),
          decoration: BoxDecoration(
            color: const Color(0xFF7851A9),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            number,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 17),
        Text(
          text,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
