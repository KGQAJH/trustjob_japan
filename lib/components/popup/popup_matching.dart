import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:lottie/lottie.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class MatchingResultPopup extends StatefulWidget {
  final String userId; // 유저 ID

  const MatchingResultPopup({Key? key, required this.userId}) : super(key: key);

  @override
  _MatchingResultPopupState createState() => _MatchingResultPopupState();
}

class _MatchingResultPopupState extends State<MatchingResultPopup> {
  bool isLoading = true;
  List<dynamic> matchingResults = [];

  @override
  void initState() {
    super.initState();
    _fetchMatchingResults();
  }

  Future<void> _fetchMatchingResults() async {
    final String userId = widget.userId;
    try {
      final url = Uri.parse(
          "${AppConfig.apiBaseUrl}/matching_user_corp?userId=$userId");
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
                      final corpId = result['corpId'] ?? 'N/A';
                      final corpName = result['corpName'] ?? 'N/A';
                      final matchScore = result['matchScore'] ?? 0;
                      return ListTile(
                        leading: const Icon(Icons.business),
                        title: Text('기업ID: $corpId, 기업명: $corpName'),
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
