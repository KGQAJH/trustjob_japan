import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:trustjob/home_data_corp.dart';
import 'package:http/http.dart' as http;
import 'package:trustjob/user_career_input_add.dart';
import 'popup_matching.dart';
import 'package:trustjob/home_data_user.dart';
import 'package:trustjob/match_card_all_list.dart';
import 'package:trustjob/user_career_input_add_2.dart';

class CompletePopup extends StatelessWidget {
  final String type; // 'user' 또는 'corp'
  final String userId; // 사용자 ID

  const CompletePopup({
    Key? key,
    required this.type,
    required this.userId,
  }) : super(key: key);

  // 메인 메시지 결정
  String _getMainMessage() {
    return type == 'corp' ? '업체 등록이 완료되었어요!' : '이력서가 저장되었어요!\n추가 정보를 기입하시겠어요?';
  }

  // 타이틀 결정
  String _getTitle() {
    return type == 'corp' ? '업체 티켓 등록완료!' : '개인 정보 등록완료!';
  }

  // 버튼 텍스트 결정
  String _getPrimaryButtonText() {
    return type == 'corp' ? '매칭 결과' : '추가 정보 기입';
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
              color: const Color(0xff7851a9),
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
                        color: const Color(0xff7851a9),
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
                          text: '홈으로 이동',
                          color: Colors.white,
                          textColor: Colors.black,
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MatchCardAllList(
                                  userId: userId,
                                  title: '',
                                ),
                              ),
                            );
                          }),
                      _buildButton(
                        context: context,
                        text: _getPrimaryButtonText(),
                        color: const Color(0xff7851a9),
                        textColor: Colors.white,
                        onPressed: () {
                          Navigator.pop(context); // 팝업 닫기
                          Navigator.of(context, rootNavigator: true)
                              .pushReplacement(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const UserCareerbasicState(), // 풀스크린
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
          border: Border.all(color: const Color(0xffc2c2c2), width: 0.5),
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
