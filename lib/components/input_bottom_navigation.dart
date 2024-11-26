import 'package:flutter/material.dart';

class InputBottomNavigationBar extends StatelessWidget {
  final String? previous;
  final String? next;

  const InputBottomNavigationBar({
    Key? key,
    this.previous,
    this.next,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 80,
      decoration: BoxDecoration(
        color: const Color(0xffffffff),
        border: Border.all(color: const Color(0xff9d9d9d), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // 이전 버튼
          GestureDetector(
            onTap: () {
              if (previous != null) {
                Navigator.pushNamed(context, previous!);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("첫 페이지 입니다"),
                  ),
                );
              }
            },
            child: Container(
              width: 150,
              height: 35,
              decoration: BoxDecoration(
                color: const Color(0xffffffff),
                border: Border.all(color: const Color(0xff9d9d9d), width: 0.5),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Center(
                child: Text(
                  '이전',
                  style: TextStyle(
                    fontSize: 15,
                    color: previous == null
                        ? const Color(0xff9d9d9d)
                        : const Color(0xff000000),
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
          ),
          // 다음 버튼
          GestureDetector(
            onTap: () {
              if (next != null) {
                Navigator.pushNamed(context, next!);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("마지막 페이지 입니다"),
                  ),
                );
              }
            },
            child: Container(
              width: 150,
              height: 35,
              decoration: BoxDecoration(
                color: const Color(0xff7851a9),
                border: Border.all(color: const Color(0xff9d9d9d), width: 0.5),
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Center(
                child: Text(
                  '다음',
                  style: TextStyle(
                    fontSize: 15,
                    color: Color(0xffffffff),
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.none,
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
