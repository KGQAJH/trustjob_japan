import 'package:flutter/material.dart';
import 'keyword_job.dart';
import 'footer.dart';

class PopupCareer3 extends StatelessWidget {
  const PopupCareer3({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Material(
      // Material 위젯으로 감싸기
      color: Colors.transparent,
      child: Center(
        // Center로 화면 중앙에 표시되도록 설정
        child: Container(
          width: 360,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            color: Colors.white,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min, // Column의 높이를 내용에 맞게 설정
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 30, top: 32),
                child: Text(
                  '선택 업직종 추천 키워드',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.only(top: 32),
                padding:
                    const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                color: const Color(0xFFF5F5F5),
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                    children: [
                      TextSpan(text: '해당 키워드는 동종 업종에서 가장 많이 사용된\n키워드 입니다!\n\n'),
                      TextSpan(
                        text: '해당하는 키워드를 선택하여 채용률을 높혀보세요!',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFFC2C2C2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
                child: Row(
                  children: [
                    const Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: '직접입력',
                          hintStyle: TextStyle(
                            color: Color(0xFFC2C2C2),
                            fontSize: 14,
                          ),
                          border: OutlineInputBorder(),
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 15, vertical: 9),
                        ),
                      ),
                    ),
                    const SizedBox(width: 19),
                    ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7851A9),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 27, vertical: 9),
                      ),
                      child: const Text('추가'),
                    ),
                  ],
                ),
              ),
              const KeywordJob(),
              const Footer(),
            ],
          ),
        ),
      ),
    );
  }
}
