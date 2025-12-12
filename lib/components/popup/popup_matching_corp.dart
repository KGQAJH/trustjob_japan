import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:lottie/lottie.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class MatchingResultPopup_corp extends StatefulWidget {
  final String corpId; // 기업 ID

  const MatchingResultPopup_corp({Key? key, required this.corpId})
      : super(key: key);

  @override
  _MatchingCorpResultPopupState createState() =>
      _MatchingCorpResultPopupState();
}

class _MatchingCorpResultPopupState extends State<MatchingResultPopup_corp> {
  bool isLoading = true;
  List<dynamic> matchingResults = [];

  @override
  void initState() {
    super.initState();
    _fetchMatchingResults();
  }

  Future<void> _fetchMatchingResults() async {
    final String corpId = widget.corpId;
    try {
      // 엔드포인트: 기업 → 유저 매칭 결과를 반환 (라우터가 /matching_corp_user 아래에 마운트되어 있다고 가정)
      final url = Uri.parse(
          "${AppConfig.apiBaseUrl}/matching_corp_user/company?corpId=${Uri.encodeComponent(corpId)}");

      print("DEBUG: 호출 URL = $url");
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          matchingResults = data;
          isLoading = false;
        });
      } else {
        print("매칭 API 오류: ${response.statusCode}, ${response.body}");
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print("매칭 API 예외: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('매칭 결과'),
      content: SizedBox(
        width: 300,
        height: 400,
        child: isLoading
            ? Center(
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child: Lottie.asset(
                    'assets/lottie/loading_ui.json',
                    fit: BoxFit.contain,
                  ),
                ),
              )
            : matchingResults.isEmpty
                ? const Center(child: Text('매칭 결과가 없습니다.'))
                : ListView.builder(
                    itemCount: matchingResults.length,
                    itemBuilder: (context, index) {
                      final result = matchingResults[index];
                      // 서버 응답 예시: { userId, birthdate, matchScore }
                      final userId = result['userId'] ?? 'N/A';
                      final birthdate = result['birthdate'] ?? 'N/A';
                      final matchScore = result['matchScore'] ?? 0;
                      return ListTile(
                        leading: const Icon(Icons.person),
                        title: Text('유저ID: $userId, 생년월일: $birthdate'),
                        subtitle: Text('매칭점수: $matchScore'),
                      );
                    },
                  ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('확인'),
        ),
      ],
    );
  }
}
