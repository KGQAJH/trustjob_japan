import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trustjob/input_data/user/7_select_additional_data_etc.dart';
import '../../input_data/corp/8_select_target_additional_data_etc.dart';
import '../../login.dart';
import 'popup_matching_corp.dart';
import 'package:trustjob/maching_card/corp/match_card_all_list_corp.dart';

class CompletePopup_corp extends StatelessWidget {
  final String type; // 'user' 또는 'corp'
  final String corpId; // 사용자 ID

  const CompletePopup_corp({
    Key? key,
    required this.type,
    required this.corpId,
  }) : super(key: key);

  // 메인 메시지 결정
  String _getMainMessage() {
    return type == 'corp'
        ? '회사 등록이 완료되었어요!'
        : '회사 정보가 저장되었어요!\n추가 정보를 기입하시겠어요?';
  }

  // 타이틀 결정
  String _getTitle() {
    return type == 'corp' ? '업체 등록완료!' : '등록완료!';
  }

  // 버튼 텍스트 결정
  String _getPrimaryButtonText() {
    return type == 'corp' ? '추가 정보 기입' : '추가정보 입력하기';
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 360,
        height: 250,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(0),
          border: Border.all(color: const Color(0xffc2c2c2), width: 0.5),
        ),
        child: Column(
          children: [
            // 타이틀 영역
            Container(
              height: 50,
              width: double.infinity,
              color: Color(0xFFEAB349),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                _getTitle(),
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 메인 메시지: 아이콘과 텍스트 중앙 정렬
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.co_present_rounded,
                        size: 50,
                        color: Color.fromARGB(255, 0, 0, 0),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _getMainMessage(),
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 버튼 영역
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildButton(
                          context: context,
                          text: '로그인 하러 가기',
                          color: Colors.white,
                          textColor: Color(0xFFEAB349),
                          borderColor: Color(0xFFEAB349),
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => LoginApp(),
                              ),
                            );
                          }),
                      _buildButton(
                        context: context,
                        text: _getPrimaryButtonText(),
                        color: Color(0xFFEAB349),
                        textColor: Colors.white,
                        borderColor: Color(0xFFEAB349),
                        onPressed: () {
                          Navigator.pop(context); // 팝업 닫기
                          Navigator.of(context, rootNavigator: true)
                              .pushReplacement(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const corpCareerbasicState(), // 풀스크린
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 버튼 위젯
  Widget _buildButton({
    required BuildContext context,
    required String text,
    required Color color,
    required Color textColor,
    required Color borderColor,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 130,
        height: 35,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 14,
            color: textColor,
            fontWeight: FontWeight.bold,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}
