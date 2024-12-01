import 'package:flutter/material.dart';

class Progress extends StatelessWidget {
  final String maintext; // 상단 메인 텍스트
  final String subtext; // 상단 서브 텍스트
  final int total; // 전체 단계
  final int current; // 현재 단계
  final Color color; // 진행 바 색상

  const Progress({
    Key? key,
    required this.maintext,
    required this.subtext,
    required this.total,
    required this.current,
    required this.color,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 진행률 계산
    double progressPercent = (current / total).clamp(0, 1) * 100;
    double progressWidth = (300 * current / total).clamp(0, 300); // 진행 바 너비 계산

    return Container(
      width: 360,
      height: 100,
      color: Colors.white,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              RichText(
                text: TextSpan(
                  text: maintext,
                  style: TextStyle(
                    fontSize: 15,
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'NotoSans',
                  ),
                  children: [
                    TextSpan(
                      text: subtext,
                      style: const TextStyle(
                        color: Color(0xFF000000),
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$current/$total',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xff000000),
                  fontFamily: 'NotoSans',
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 15),
          Stack(
            children: [
              Container(
                height: 35,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xffc2c2c2), width: 0.5),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              Container(
                height: 35,
                width: progressWidth,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(5),
                ),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 10),
                child: Text(
                  '${progressPercent.toInt()}%',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white,
                    fontFamily: 'NotoSans',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
