import 'package:flutter/material.dart';

class InputData extends StatelessWidget {
  const InputData({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F5F5),
      padding: const EdgeInsets.fromLTRB(30, 36, 30, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '업종 관련 경험',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              foregroundColor: const Color(0xFFC2C2C2),
              backgroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 70),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.normal,
              ),
              side: const BorderSide(color: Color(0xFFC2C2C2)),
            ),
            child: const Text('+ 키워드 추가하기'),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              const Text(
                '지원자의 강점',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(width: 5),
              Image.asset(
                'images/bang.png',
                width: 18,
                height: 18,
                fit: BoxFit.contain,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              foregroundColor: const Color(0xFFC2C2C2),
              backgroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 70),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.normal,
              ),
              side: const BorderSide(color: Color(0xFFC2C2C2)),
            ),
            child: const Text('+ 키워드 추가하기'),
          ),
          const SizedBox(height: 36),
          Row(
            children: [
              const Text(
                '지원자의 업무 특징',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(width: 5),
              Image.asset(
                'images/bang.png',
                width: 18,
                height: 18,
                fit: BoxFit.contain,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              foregroundColor: const Color(0xFFC2C2C2),
              backgroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 70),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.normal,
              ),
              side: const BorderSide(color: Color(0xFFC2C2C2)),
            ),
            child: const Text('+ 키워드 추가하기'),
          ),
          const SizedBox(height: 36),
          const Text(
            '지원자에게 Q&A',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            maxLines: 5,
            decoration: InputDecoration(
              hintText: '지원자에게 궁금한 내용이 있으면 적어주세요!\n(해당 부분은 지원자에게 메세지로 전달됩니다.)',
              hintStyle: const TextStyle(
                fontSize: 14,
                color: Color(0xFFC2C2C2),
                fontWeight: FontWeight.normal,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(5),
                borderSide: const BorderSide(color: Color(0xFFC2C2C2)),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
