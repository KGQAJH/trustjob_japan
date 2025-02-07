import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class MatchingResultPopup_corp extends StatefulWidget {
  final String corpId; // 유저 ID

  const MatchingResultPopup_corp(
      {Key? key, required this.corpId, required String userId})
      : super(key: key);

  @override
  _MatchingResultPopupState createState() => _MatchingResultPopupState();
}

class _MatchingResultPopupState extends State<MatchingResultPopup_corp> {
  bool isLoading = true;
  List<dynamic> matchingResults = [];

  @override
  void initState() {
    super.initState();

    if (widget.corpId.isEmpty) {
      print("❌ [ERROR] corpId가 비어 있음");
      return;
    }

    _fetchMatchingResults();
  }

  /// ✅ 기업 ID(corpId)를 사용하여 유저 매칭 리스트 불러오기
  Future<void> _fetchMatchingResults() async {
    final corpId = widget.corpId; // ✅ widget.corpId 사용
    print("🔍 매칭 요청 - corpId: $corpId");

    if (corpId.isEmpty) {
      print("❌ corpId 없음 - 요청 중단");
      return;
    }
    print("🔍 매칭 요청 - corpId: $corpId");

    try {
      final url = Uri.parse(
          "http://43.203.226.194:3000/matching_corp_user?corpId=$corpId");
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          matchingResults = data;
          isLoading = false;
        });
      } else {
        print("❌ 매칭 API 오류: ${response.statusCode}, ${response.body}");
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print("❌ 매칭 API 예외 발생: $e");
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
            ? const Center(child: CircularProgressIndicator())
            : matchingResults.isEmpty
                ? const Center(child: Text('매칭 결과가 없습니다.'))
                : ListView.builder(
                    itemCount: matchingResults.length,
                    itemBuilder: (context, index) {
                      final result = matchingResults[index];
                      final userId = result['userId'] ?? 'N/A';
                      final userName = result['userName'] ?? 'N/A';
                      final matchScore = result['matchScore'] ?? 0;
                      return ListTile(
                        leading: const Icon(Icons.business),
                        title: Text('기업ID: $userId, 기업명: $userName'),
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
