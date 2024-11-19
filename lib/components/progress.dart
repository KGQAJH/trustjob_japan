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
      height: 80,
      color: Colors.white,
      child: Stack(
        children: [
          Positioned(
            left: 10,
            width: 340,
            top: 10,
            height: 60,
            child: Container(
              width: 340,
              height: 60,
              decoration: BoxDecoration(
                color: const Color(0xffffffff),
              ),
              child: Stack(
                children: [
                  // 메인 텍스트 (색상 적용)
                  Positioned(
                    left: 20,
                    top: 5,
                    child: RichText(
                      text: TextSpan(
                        text: maintext,
                        style: TextStyle(
                          decoration: TextDecoration.none,
                          fontSize: 15,
                          color: color, // maintext 색상
                          fontFamily: 'NotoSans',
                          fontWeight: FontWeight.bold,
                        ),
                        children: [
                          TextSpan(
                            text: subtext,
                            style: const TextStyle(
                              decoration: TextDecoration.none,
                              fontSize: 15,
                              color: Color(0xFF000000), // subtext는 검은색
                              fontFamily: 'NotoSans',
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // 단계 표시
                  Positioned(
                    left: 298,
                    top: 5,
                    child: Text(
                      '$current/$total',
                      textAlign: TextAlign.left,
                      style: const TextStyle(
                        decoration: TextDecoration.none,
                        fontSize: 13,
                        color: Color(0xff000000),
                        fontFamily: 'NotoSans',
                        fontWeight: FontWeight.normal,
                      ),
                      maxLines: 9999,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // 진행 바
                  Positioned(
                    left: 20,
                    width: 300,
                    top: 29,
                    height: 25,
                    child: Container(
                      width: 300,
                      height: 25,
                      decoration: BoxDecoration(
                        color: const Color(0xffffffff),
                        border: Border.all(
                          color: const Color(0xffc2c2c2),
                          width: 0.5,
                        ),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Stack(
                        children: [
                          // 진행된 부분
                          Positioned(
                            left: 0,
                            top: 0,
                            height: 25,
                            width: progressWidth,
                            child: Container(
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Center(
                                child: 
                                Text(
                                  '${progressPercent.toInt()}%',
                                  style: const TextStyle(
                                    decoration: TextDecoration.none,
                                    fontSize: 14,
                                    color: Colors.white,
                                    fontFamily: 'NotoSans',
                                    fontWeight: FontWeight.normal,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
