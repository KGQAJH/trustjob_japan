import 'package:flutter/material.dart';

class AddFrame extends StatelessWidget {
  final String text; // 버튼에 표시할 텍스트
  final VoidCallback onAddFrame; // 그룹 복사 동작

  const AddFrame({
    Key? key,
    required this.text,
    required this.onAddFrame,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      child: SizedBox(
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
                onTap: onAddFrame, // 버튼 클릭 시 그룹 추가
                child: Container(
                  width: 300,
                  height: 35,
                  decoration: BoxDecoration(
                    color: const Color(0xffffffff),
                    border: Border.all(color: const Color(0xffc2c2c2), width: 1),
                  ),
                  child: Center(
                    child: Text(
                      text,
                      style: const TextStyle(
                        decoration: TextDecoration.none,
                        fontSize: 15,
                        color: Color(0xffc2c2c2),
                        fontFamily: 'NotoSans',
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
