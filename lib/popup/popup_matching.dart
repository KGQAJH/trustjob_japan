import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class MatchingResultPopup extends StatefulWidget {
  final String userId; // 유저 ID를 받아와 서버에 전달

  const MatchingResultPopup({Key? key, required this.userId}) : super(key: key);

  @override
  _MatchingResultPopupState createState() => _MatchingResultPopupState();
}

class _MatchingResultPopupState extends State<MatchingResultPopup> {
  bool isLoading = true;
  List<dynamic> matchingResults = []; // 서버에서 받는 매칭 결과 리스트

  @override
  void initState() {
    super.initState();
    _fetchMatchingResults();
  }

  // 매칭 결과를 서버에서 가져오는 메서드
  Future<void> _fetchMatchingResults() async {
    final String userId = widget.userId;

    try {
      // 본인이 운영하는 서버 주소/엔드포인트로 변경
      final url = Uri.parse(
          "http://43.203.226.194:3000/matching_user_corp?userId=$userId");
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          matchingResults = data;
          isLoading = false;
        });
      } else {
        // 에러 처리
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
        // 팝업 내에서 스크롤 가능하도록 크기를 지정
        width: 300,
        height: 400,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : matchingResults.isEmpty
                ? const Center(child: Text('매칭 결과가 없습니다.'))
                : ListView.builder(
                    itemCount: matchingResults.length,
                    itemBuilder: (context, index) {
                      final corp = matchingResults[index];
                      final corpId = corp['corpId'] ?? 'N/A';
                      final matchScore = corp['matchScore'] ?? 0;
                      // 필요 시 corpName, logo 등 다른 필드도 표시 가능
                      return ListTile(
                        leading: const Icon(Icons.business),
                        title: Text('기업ID: $corpId'),
                        subtitle: Text('매칭점수: $matchScore'),
                      );
                    },
                  ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context), // 팝업 닫기
          child: const Text('확인'),
        ),
      ],
    );
  }
}
