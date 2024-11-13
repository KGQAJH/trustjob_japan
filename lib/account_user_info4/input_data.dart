import 'package:flutter/material.dart';
import '../career_popup2/career_popup2.dart';

class InputData extends StatefulWidget {
  const InputData({Key? key}) : super(key: key);

  @override
  InputDataState createState() => InputDataState();
}

class InputDataState extends State<InputData> {
  Set<String> selectedWorkTypes = {}; // 선택된 근무형태들을 저장
  bool isRemoteWorkPreferred = false; // 재택근무 희망 여부

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F5F5),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(30, 44, 30, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '근무위치',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () {
              // 위치 추가하기 버튼 클릭 시 동작 추가
              print('위치 추가하기 버튼 클릭됨');
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFC2C2C2)),
              ),
              child: const Center(
                child: Text(
                  '+ 위치 추가하기',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                    color: Color(0xFFC2C2C2),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () {
              setState(() {
                isRemoteWorkPreferred = !isRemoteWorkPreferred;
              });
            },
            child: Row(
              children: [
                Image.asset(
                  isRemoteWorkPreferred
                      ? 'images/check_selected.png' // 선택된 상태의 이미지
                      : 'images/check.png', // 기본 상태의 이미지
                  width: 20,
                  height: 20,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 4),
                Text(
                  '재택근무 희망',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.normal,
                    color: isRemoteWorkPreferred
                        ? Colors.black // 선택 시 텍스트 색상을 진하게 변경
                        : const Color(0xFF9E9E9E), // 기본 상태의 텍스트 색상
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            '업직종',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () {
              // 업직종 추가하기 버튼 클릭 시 동작 추가
              print('업직종 추가하기 버튼 클릭됨');
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFC2C2C2)),
              ),
              child: const Center(
                child: Text(
                  '+ 업직종 추가하기',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                    color: Color(0xFFC2C2C2),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 36),
          const Text(
            '근무형태',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 10,
            children: [
              _buildChip('알바'),
              _buildChip('정규직'),
              _buildChip('계약직'),
              _buildChip('파견직'),
              _buildChip('인턴'),
            ],
          ),
          const SizedBox(height: 46),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '근무조건',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              GestureDetector(
                onTap: () {
                  print("다음 버튼 클릭됨");
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CareerPopup2(),
                    ),
                  );
                },
                child: Image.asset(
                  'images/edit.png',
                  width: 15,
                  height: 15,
                  fit: BoxFit.contain,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              Text(
                '근무기간',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.normal,
                  color: Color(0xFF9E9E9E),
                ),
              ),
              SizedBox(width: 19),
              Text(
                '무관',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.normal,
                  color: Colors.black,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '근무일시',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.normal,
                      color: Color(0xFF9E9E9E),
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    '급여',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.normal,
                      color: Color(0xFF9E9E9E),
                    ),
                  ),
                ],
              ),
              SizedBox(width: 20),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '요일무관 / 시간무관',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.normal,
                      color: Colors.black,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    '무관',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.normal,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label) {
    final bool isSelected = selectedWorkTypes.contains(label);
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      backgroundColor: const Color(0xFFC2C2C2),
      selectedColor: const Color(0xFF7851A9),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : const Color(0xFF9E9E9E),
      ),
      onSelected: (selected) {
        setState(() {
          if (selected) {
            selectedWorkTypes.add(label);
          } else {
            selectedWorkTypes.remove(label);
          }
        });
      },
    );
  }
}
