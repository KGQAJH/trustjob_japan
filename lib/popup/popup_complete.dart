import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:trustjob/home_data_corp.dart';
import 'package:http/http.dart' as http;
import 'popup_matching.dart';
import 'package:trustjob/home_data_user.dart';

class CompletePopup extends StatelessWidget {
  final String type; // 'user' 또는 'corp'
  final String userId; // 사용자 ID
  final Future<String> gradeFuture; // 📌 Future<String>으로 변경

  const CompletePopup({
    Key? key,
    required this.type,
    required this.userId,
    required this.gradeFuture,
  }) : super(key: key);

  // 메인 메시지 결정
  String _getMainMessage() {
    return type == 'corp' ? '업체 등록이 완료되었어요!' : '이력서가 저장되었어요!';
  }

  // 안내문 결정
  String _getInfoMessage() {
    return type == 'corp'
        ? '(AI 매칭까지는 티켓 등록일 기준 최소 1일부터 7일이 소요됩니다.)'
        : '(AI 매칭까지는 최대 1일부터 7일이 소요됩니다.)';
  }

  // 타이틀 결정
  String _getTitle() {
    return type == 'corp' ? '업체 티켓 등록완료!' : '티켓 등록완료!';
  }

  // 버튼 텍스트 결정
  String _getPrimaryButtonText() {
    return type == 'corp' ? '매칭 결과' : '프로필 확인';
  }

// DB에서 최신 `career_score` 가져오기
  Future<String> fetchUserGrade() async {
    try {
      final response = await http.get(
        Uri.parse(
            "http://43.203.226.194:3000/getUserGrade?userId=$userId&type=$type"),
      );

      print("API 응답 상태 코드: ${response.statusCode}");
      print("API 응답 데이터: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        int score = data['career_score'];

        if (score == null) score = 0; // 🚀 `null`을 방지하여 기본값 설정

        if (score == 0) return "Lv.0";
        if (score == 1) return "Lv.30";
        if (score == 2) return "Lv.50";
        if (score == 3) return "Lv.70";
        return "Lv.90"; // 📌 `career_score 3` + `portfolio_score 1`인 경우 최종 등급 추가
      } else {
        return "등급 불러오기 실패";
      }
    } catch (e) {
      print("등급 가져오기 오류: $e");
      return "오류 발생";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 360,
        height: 295,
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

                  // 등급 텍스트 + 안내문
                  FutureBuilder<String>(
                    future: fetchUserGrade(),
                    builder: (context, snapshot) {
                      String grade = '새내기'; // 기본값
                      if (snapshot.connectionState == ConnectionState.done &&
                          snapshot.hasData) {
                        grade = snapshot.data!;
                      }

                      return Column(
                        children: [
                          RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              children: [
                                const TextSpan(
                                  text: '프로필 등급이 ',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.black,
                                  ),
                                ),
                                TextSpan(
                                  text: '[$grade]', // DB에서 가져온 등급
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xff7851a9), // 보라색
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const TextSpan(
                                  text: ' 으로 측정되었습니다!',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _getInfoMessage(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xff9d9d9d), // 회색
                              fontWeight: FontWeight.normal,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const Spacer(),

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
                    if (type == 'corp') {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              HomeScreenDataUser(userId: userId),
                        ),
                      );
                    } else {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              HomeScreenDataUser(userId: userId),
                        ),
                      );
                    }
                  },
                ),
                _buildButton(
                  context: context,
                  text: _getPrimaryButtonText(),
                  color: const Color(0xff7851a9),
                  textColor: Colors.white,
                  onPressed: () {
                    Navigator.pop(context);
                    showDialog(
                      context: context,
                      builder: (_) {
                        // userId는 CompletePopup의 파라미터로 이미 받아온 값
                        return MatchingResultPopup(userId: userId);
                      },
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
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
