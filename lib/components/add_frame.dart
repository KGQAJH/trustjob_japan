import 'package:flutter/material.dart';

class AddFrame extends StatelessWidget {
  final String text; // 버튼에 표시할 텍스트
  final int limit; // 최대 추가 가능 갯수
  final int currentCount; // 현재 추가된 갯수
  final VoidCallback onAddFrame; // 그룹 복사 동작

  const AddFrame({
    Key? key,
    required this.text,
    required this.limit,
    required this.currentCount,
    required this.onAddFrame,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 제한 초과 시 버튼 숨기기
    if (currentCount >= limit) {
      return const SizedBox.shrink(); // 빈 공간을 반환하여 버튼 숨김
    }
    return SizedBox(
      width: 360,
      height: 60,
      child: Stack(
        children: [
          Positioned(
            left: 30,
            width: 300,
            top: 12,
            height: 35,
            child: GestureDetector(
              onTap: currentCount < limit ? onAddFrame : null, // 초과 시 null
              child: Container(
                decoration: BoxDecoration(
                  color: currentCount < limit
                      ? Colors.white
                      : Colors.grey[300], // 초과 시 회색
                  border: Border.all(
                    color: const Color(0xffc2c2c2),
                    width: 1,
                  ),
                ),
                child: Center(
                  child: Text(
                    text,
                    style: TextStyle(
                      decoration: TextDecoration.none,
                      fontSize: 15,
                      color: currentCount < limit
                          ? const Color(0xffc2c2c2)
                          : Colors.grey,
                      fontFamily: 'NotoSansKR',
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
