import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:trustjob/home_data_corp.dart';
import 'package:http/http.dart' as http;
import 'popup_matching_corp.dart';
import 'package:trustjob/home_data_user.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CompletePopup_corp extends StatelessWidget {
  final String type; // 'user' 또는 'corp'
  final String corpId;
  final String userId; // ✅ userId 추가

  final Future<String> gradeFuture; // 📌 Future<String>으로 변경

  const CompletePopup_corp({
    Key? key,
    required this.type,
    required this.corpId,
    required this.userId,
    required this.gradeFuture,
  }) : super(key: key);

  void _showMatchingResults(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    String? corpId = prefs.getString('corpId'); // ✅ corpId 가져오기

    print("🔍 불러온 corpId: $corpId");

    if (corpId == null || corpId.isEmpty) {
      print("❌ corpId 없음 - 요청 중단");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("기업 ID가 없습니다. 다시 시도해주세요.")),
      );
      return;
    }

    Navigator.pop(context); // 기존 팝업 닫기

    showDialog(
      context: context,
      builder: (_) {
        return MatchingResultPopup_corp(
          corpId: corpId,
          userId: '',
        ); // ✅ corpId 전달
      },
    );
  }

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
                    builder: (context, snapshot) {
                      return Column(
                        children: [
                          RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              children: [
                                const TextSpan(
                                  text: '이제 ',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.black,
                                  ),
                                ),
                                TextSpan(
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xff7851a9), // 보라색
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const TextSpan(
                                  text: '추천 인재를 볼 수 있어요!',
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
                    future: null,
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
                              HomeScreenDataCorp(corpId: corpId),
                        ),
                      );
                    } else {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              HomeScreenDataCorp(corpId: corpId),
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
                        return MatchingResultPopup_corp(
                          corpId: corpId, // ✅ 반드시 전달해야 합니다
                          userId: userId, // ✅ 누락된 경우 추가
                        );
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
