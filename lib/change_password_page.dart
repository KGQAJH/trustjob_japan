import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ChangePasswordPage extends StatefulWidget {
  final String? userId; // null 허용
  const ChangePasswordPage({super.key, this.userId});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  bool isLoading = true;
  String username = '';
  late String _userId; // ← fetch / POST 둘 다 공용
  final _currentPwCtrl = TextEditingController();
  final _newPwCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _prepareAndFetch();
  }

  Future<void> _prepareAndFetch() async {
    /* 1️⃣ userId 확보 (파라미터 → SharedPreferences) */
    if (widget.userId != null && widget.userId!.isNotEmpty) {
      _userId = widget.userId!;
    } else {
      final prefs = await SharedPreferences.getInstance();
      _userId = prefs.getString('userId') ?? '';
    }
    if (_userId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('로그인 정보를 확인할 수 없습니다.')),
        );
        Navigator.pop(context);
      }
      return;
    }
    _fetchCredentials();
  }

  Future<void> _fetchCredentials() async {
    try {
      final res = await http.get(
        Uri.parse('http://15.165.253.125:3000/alluser?id=$_userId'),
      );
      final data = jsonDecode(res.body);
      final user = (data['data'] as List).first;
      setState(() {
        username = user['username'] ?? '';
        isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('계정 정보를 불러오지 못했습니다: $e')),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _changePassword() async {
    if (_newPwCtrl.text != _confirmCtrl.text) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('새 비밀번호가 일치하지 않습니다')));
      return;
    }
    try {
      final res = await http.post(
        Uri.parse('http://15.165.253.125:3000/change_password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userId': _userId,
          'oldPassword': _currentPwCtrl.text, // ⭐ 사용자가 입력
          'newPassword': _newPwCtrl.text,
        }),
      );
      if (res.statusCode == 200) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('비밀번호가 변경되었습니다')));
        Navigator.pop(context);
      } else {
        throw 'status ${res.statusCode}';
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('변경 실패: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white, // ⬜ 로딩 화면도 흰색
        body: Center(
          child: CircularProgressIndicator(color: Colors.black),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white, // ⬜ 배경색
      appBar: AppBar(
        title: const Text('비밀번호 변경', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black, // ⬛ 아이콘·뒤로가기 색
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextFormField(
              // 아이디만 표시
              initialValue: username,
              readOnly: true,
            ),
            const SizedBox(height: 12),
            TextField(
              // ⭐ 실제 현재 비밀번호 입력
              controller: _currentPwCtrl,
              decoration: const InputDecoration(labelText: '현재 비밀번호 입력'),
              obscureText: true,
            ),
            const Divider(height: 32),
            TextField(
              controller: _newPwCtrl,
              decoration: const InputDecoration(labelText: '새 비밀번호'),
              obscureText: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmCtrl,
              decoration: const InputDecoration(labelText: '새 비밀번호 확인'),
              obscureText: true,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white, // ⬜ 버튼 배경
                foregroundColor: Colors.black, // ⬛ 버튼 글씨
                side: const BorderSide(color: Colors.black),
              ),
              onPressed: _changePassword,
              child: const Text('비밀번호 변경하기'),
            ),
          ],
        ),
      ),
    );
  }
}
