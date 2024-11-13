import 'package:flutter/material.dart';
import '../career.dart'; // Career 클래스를 불러옵니다.
import '../career_popup1_1/career_popup1.dart'; // career_popup 페이지 불러오기

class InputData extends StatefulWidget {
  final Career career; // 초기 경력 정보를 저장할 Career 객체를 추가

  const InputData({Key? key, required this.career}) : super(key: key);

  @override
  InputDataState createState() => InputDataState();
}

class InputDataState extends State<InputData> {
  List<Career> careers = []; // 경력 리스트를 저장할 변수

  @override
  void initState() {
    super.initState();
    careers.add(widget.career); // 초기 경력을 리스트에 추가
  }

  void _addNewCareer(Career career) {
    setState(() {
      careers.add(career); // 새로운 경력 추가
    });
  }

  void _deleteCareer(Career career) {
    setState(() {
      careers.remove(career);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F5F5),
      padding: const EdgeInsets.only(top: 53),
      child: Column(
        children: [
          SizedBox(
            width: 300,
            child: OutlinedButton(
              onPressed: () async {
                // CareerPopup 페이지에서 경력 정보를 입력받음
                final newCareer = await Navigator.push<Career>(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const CareerPopup1(), // CareerPopup 페이지 열기
                  ),
                );

                // 새 경력 정보가 입력된 경우 리스트에 추가
                if (newCareer != null) {
                  _addNewCareer(newCareer);
                }
              },
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFC2C2C2)),
                padding: const EdgeInsets.symmetric(vertical: 9),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
              ),
              child: const Text(
                '+ 경력 추가하기',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFFC2C2C2),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Column(
            children: careers
                .map((career) => _buildCareerTicket(context, career))
                .toList(),
          ), // 경력 티켓 리스트 표시
        ],
      ),
    );
  }

  Widget _buildCareerTicket(BuildContext context, Career career) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  career.companyName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '${career.joinDate} ~ ${career.leaveDate} (${_calculateDuration()})',
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00BFFF), // 재직중 색상
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        '재직중',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '담당 업무: ${career.task}',
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.grey),
                onPressed: () async {
                  final updatedCareer = await Navigator.push<Career>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CareerPopup1(career: career),
                    ),
                  );

                  if (updatedCareer != null) {
                    setState(() {
                      // 수정된 경력을 기존 경력 리스트에 반영
                      int index = careers.indexOf(career);
                      if (index != -1) {
                        careers[index] = updatedCareer;
                      }
                    });
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.grey),
                onPressed: () => _deleteCareer(career),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _calculateDuration() {
    // 예시로 9년 5개월을 반환하는 로직을 추가해야 합니다.
    return "9년 5개월"; // 임시로 설정
  }
}
