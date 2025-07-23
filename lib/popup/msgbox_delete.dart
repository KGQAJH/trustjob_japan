import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart'; //  로그아웃용

class MsgBoxDelete extends StatefulWidget {
  final String userId; // 탈퇴하려는 유저 ID
  final Future<void> Function()? onLogout; // 로그아웃 후 추가 행동(선택)

  const MsgBoxDelete({
    super.key,
    required this.userId,
    this.onLogout,
  });

  @override
  State<MsgBoxDelete> createState() => _MsgBoxDeleteState();
}

class _MsgBoxDeleteState extends State<MsgBoxDelete> {
  bool _isProcessing = false; // 중복 클릭 방지 & 로딩 표시

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('회원 탈퇴', style: TextStyle(color: Colors.black)),
      content: Text(
        '회원 탈퇴까지 7일의 유예기간을 가지게 됩니다.\n정말로 탈퇴하시겠습니까?',
        style: const TextStyle(color: Colors.black),
      ),
      actions: [
        TextButton(
          child: const Text('취소', style: TextStyle(color: Colors.black)),
          onPressed: _isProcessing ? null : () => Navigator.pop(context),
        ),
        TextButton(
          child: _isProcessing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('예', style: TextStyle(color: Colors.black)),
          onPressed: _isProcessing
              ? null
              : () async {
                  setState(() => _isProcessing = true);

                  try {
                    // 1️⃣ 탈퇴 요청
                    final res = await http.post(
                      Uri.parse('http://15.165.253.125:3000/user_delete'),
                      headers: {'Content-Type': 'application/json'},
                      body: jsonEncode({'userId': widget.userId}),
                    );
                    final body = jsonDecode(res.body);
                    if (!mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(body['message'] ?? '요청 완료')),
                    );

                    // 2️⃣ 로그아웃 & 로그인 페이지로 이동
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.clear();
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      '/login',
                      (_) => false,
                    );
                    // 3️⃣ 추가 콜백 실행(필요 시)
                    if (widget.onLogout != null) {
                      await widget.onLogout!.call();
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('오류: $e')));
                    }
                  } finally {
                    if (mounted) {
                      setState(() => _isProcessing = false);
                      // pushNamed 이후 자동 pop 되므로 Navigator.pop 생략
                    }
                  }
                },
        ),
      ],
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
