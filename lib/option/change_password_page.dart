import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../components/top_navigation_bar_nomal_form.dart';
import '../services/find_account_page.dart'; // ✅ FindAccountPage import 추가
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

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
  bool _isButtonEnabled = false; // ✅ 버튼 활성화 상태

  @override
  void initState() {
    super.initState();
    _prepareAndFetch();
    // ✅ 입력 필드 변경 감지
    _currentPwCtrl.addListener(_checkButtonState);
    _newPwCtrl.addListener(_checkButtonState);
    _confirmCtrl.addListener(_checkButtonState);
  }

  @override
  void dispose() {
    _currentPwCtrl.dispose();
    _newPwCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // ✅ 버튼 활성화 상태 체크
  void _checkButtonState() {
    setState(() {
      _isButtonEnabled = _currentPwCtrl.text.isNotEmpty &&
          _newPwCtrl.text.isNotEmpty &&
          _confirmCtrl.text.isNotEmpty;
    });
  }

  Future<void> _prepareAndFetch() async {
    final prefs = await SharedPreferences.getInstance();

    // ✅ 기업 회원인지 확인
    final corpId = prefs.getString('corpId') ?? '';
    if (corpId.isNotEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('업체 회원의 경우 itlab@itlab.io.kr로 문의 주세요'),
            duration: Duration(seconds: 3),
          ),
        );
        Navigator.pop(context);
      }
      return;
    }

    /* 1️⃣ userId 확보 (파라미터 → SharedPreferences) */
    if (widget.userId != null && widget.userId!.isNotEmpty) {
      _userId = widget.userId!;
    } else {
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
        Uri.parse('${AppConfig.apiBaseUrl}/alluser?id=$_userId'),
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('새 비밀번호가 일치하지 않습니다'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // ✅ 비밀번호 형식 검증 (8-16자, 영문/숫자/특수문자 중 2종류 이상)
    final newPw = _newPwCtrl.text;
    if (newPw.length < 8 || newPw.length > 16) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('비밀번호는 8~16자리로 설정해주세요'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/change_password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userId': _userId,
          'oldPassword': _currentPwCtrl.text,
          'newPassword': _newPwCtrl.text,
        }),
      );

      if (res.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('비밀번호가 변경되었습니다'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } else if (res.statusCode == 401) {
        // ✅ 401: 현재 비밀번호가 틀림
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('현재 비밀번호가 일치하지 않습니다'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        // ✅ 기타 에러
        final errorData = jsonDecode(res.body);
        final errorMsg = errorData['message'] ?? '알 수 없는 오류가 발생했습니다';
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('변경 실패: $errorMsg'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('네트워크 오류: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: SizedBox(
            width: 60,
            height: 60,
            child: Lottie.asset(
              'assets/lottie/loading_ui.json',
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TopNavigationBarNomalForm(
            title: '비밀번호 변경',
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 20),
                        // 현재 비밀번호
                        TextField(
                          controller: _currentPwCtrl,
                          decoration: InputDecoration(
                            hintText: '현재 비밀번호를 입력해 주세요.',
                            hintStyle: TextStyle(color: Colors.grey[400]),
                            filled: true,
                            fillColor: const Color(0xFFF5F5F5),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                          obscureText: true,
                        ),
                        const SizedBox(height: 32), // ✅ 간격 넓힘 (16 → 32)
                        // 새로운 비밀번호
                        TextField(
                          controller: _newPwCtrl,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'[a-zA-Z0-9!@#\$%^&*(),.?":{}|<>]')),
                            LengthLimitingTextInputFormatter(16),
                          ],
                          decoration: InputDecoration(
                            hintText: '새로운 비밀번호를 입력해 주세요.',
                            hintStyle: TextStyle(color: Colors.grey[400]),
                            filled: true,
                            fillColor: const Color(0xFFF5F5F5),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                          obscureText: true,
                        ),
                        const SizedBox(height: 16),
                        // ✅ 새 비밀번호 확인 필드 추가
                        TextField(
                          controller: _confirmCtrl,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'[a-zA-Z0-9!@#\$%^&*(),.?":{}|<>]')),
                            LengthLimitingTextInputFormatter(16),
                          ],
                          decoration: InputDecoration(
                            hintText: '새로운 비밀번호를 한번 더 입력해 주세요.',
                            hintStyle: TextStyle(color: Colors.grey[400]),
                            filled: true,
                            fillColor: const Color(0xFFF5F5F5),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                          obscureText: true,
                        ),
                        const SizedBox(height: 16),
                        // 안내 문구
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            '영문, 숫자, 특수기호를 포함하여 8~16자리로 설정해주세요.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        // 변경 버튼
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isButtonEnabled
                                ? _changePassword
                                : null, // ✅ 조건부 활성화
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isButtonEnabled
                                  ? Color(0xFFEAB349) // ✅ 활성화: 검정
                                  : const Color(0xFFBDBDBD), // ✅ 비활성화: 회색
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              '변경',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        // 비밀번호 재설정 링크
                        Center(
                          child: GestureDetector(
                            onTap: () {
                              // ✅ 비밀번호 찾기 탭(인덱스 1)으로 이동
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const FindAccountPage(
                                    initialTabIndex: 1, // 비밀번호 찾기 탭
                                  ),
                                ),
                              );
                            },
                            child: RichText(
                              text: TextSpan(
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.black,
                                ),
                                children: [
                                  const TextSpan(text: '비밀번호를 모르겠어요 '),
                                  TextSpan(
                                    text: '비밀번호 재설정',
                                    style: TextStyle(
                                      decoration: TextDecoration.underline,
                                      color: Colors.black,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),
                        // Bottom safe area padding for Android navigation bar
                        SizedBox(
                          height: MediaQuery.of(context).viewPadding.bottom + 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
