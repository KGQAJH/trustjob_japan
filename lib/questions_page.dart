import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class QuestionsPage extends StatefulWidget {
  final String userId;
  const QuestionsPage({Key? key, required this.userId}) : super(key: key);

  @override
  _InquiryPageState createState() => _InquiryPageState();
}

class _InquiryPageState extends State<QuestionsPage> {
  final _controller = TextEditingController();
  bool _isSending = false;

  static const int _maxLen = 200;
  static const String _endpoint = String.fromEnvironment('API_BASE_URL',
          defaultValue: 'http://15.165.253.125:3000') +
      '/questions';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // ⬜ 배경색
      appBar: AppBar(
        title: const Text('문의하기', style: TextStyle(color: Colors.black)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              maxLines: null,
              maxLength: _maxLen,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: '문의 내용을 입력하세요 (최대 200자)',
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isSending ? null : _submit,
              child: const Text('문의하기'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final msg = _controller.text.trim();
    if (msg.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('내용을 입력해주세요')),
      );
      return;
    }
    setState(() => _isSending = true);

    // 🔹 추가: 요청 URL·Payload 출력
    debugPrint('[INQUIRY] userId=${widget.userId}');
    debugPrint('[INQUIRY] endpoint=$_endpoint');
    debugPrint('[INQUIRY] payload=${jsonEncode({
          'userId': widget.userId,
          'message': msg
        })}');
    try {
      final res = await http.post(
        Uri.parse('http://15.165.253.125:3000/questions'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'userId': widget.userId, 'message': msg}),
      );
      debugPrint('[INQUIRY] status=${res.statusCode}');
      debugPrint('[INQUIRY] body=${res.body}');
      if (res.statusCode == 200) {
        Navigator.pop(context); // 이전 페이지로
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('문의가 접수되었습니다')),
        );
      } else {
        throw Exception('status ${res.statusCode}');
      }
    } catch (e) {
      debugPrint('[INQUIRY] EXCEPTION=$e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('전송 실패: $e')),
      );
    } finally {
      setState(() => _isSending = false);
    }
  }
}
