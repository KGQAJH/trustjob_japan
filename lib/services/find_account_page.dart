import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import '../components/top_navigation_bar_nomal_form.dart';
import '../components/popup/msgbox.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

String get baseUrl => AppConfig.apiBaseUrl;

class FindAccountPage extends StatefulWidget {
  final int initialTabIndex; // ✅ 초기 탭 인덱스 추가 (0: 아이디 찾기, 1: 비밀번호 찾기)

  const FindAccountPage({Key? key, this.initialTabIndex = 0}) : super(key: key);

  @override
  _FindAccountPageState createState() => _FindAccountPageState();
}

class _FindAccountPageState extends State<FindAccountPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // 아이디 찾기 컨트롤러
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _phoneFocusNode = FocusNode();

  // 비밀번호 찾기 컨트롤러
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _phoneController2 = TextEditingController();
  final FocusNode _idFocusNode = FocusNode();
  final FocusNode _phoneFocusNode2 = FocusNode();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // ✅ 초기 탭 인덱스 설정 (0 또는 1, 범위를 벗어나면 0으로 설정)
    final initialIndex = widget.initialTabIndex.clamp(0, 1);
    _tabController =
        TabController(length: 2, vsync: this, initialIndex: initialIndex);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _idController.dispose();
    _phoneController2.dispose();
    _nameFocusNode.dispose();
    _phoneFocusNode.dispose();
    _idFocusNode.dispose();
    _phoneFocusNode2.dispose();
    super.dispose();
  }

  // 아이디 찾기 API 호출
  Future<void> _findId() async {
    if (_nameController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty) {
      _showErrorDialog("이름과 휴대폰 번호를 모두 입력해주세요.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/find_id'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': _nameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'userType': 'user',
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['success'] == true) {
          _showSuccessDialog(
              "아이디 찾기 성공", "귀하의 아이디는 '${responseData['username']}'입니다.");
        } else {
          _showErrorDialog(responseData['message'] ?? '일치하는 정보를 찾을 수 없습니다.');
        }
      } else {
        _showErrorDialog('서버 오류가 발생했습니다.');
      }
    } catch (e) {
      _showErrorDialog('네트워크 오류가 발생했습니다.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // 비밀번호 재설정 API 호출
  Future<void> _resetPassword() async {
    if (_idController.text.trim().isEmpty ||
        _phoneController2.text.trim().isEmpty) {
      _showErrorDialog("아이디와 휴대폰 번호를 모두 입력해주세요.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/reset_password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': _idController.text.trim(),
          'phone': _phoneController2.text.trim(),
          'userType': 'user',
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['success'] == true) {
          _showSuccessDialog(
              "비밀번호 재설정", "임시 비밀번호가 SMS로 발송되었습니다.\n로그인 후 반드시 비밀번호를 변경해주세요.");
        } else {
          _showErrorDialog(responseData['message'] ?? '일치하는 정보를 찾을 수 없습니다.');
        }
      } else {
        _showErrorDialog('서버 오류가 발생했습니다.');
      }
    } catch (e) {
      _showErrorDialog('네트워크 오류가 발생했습니다.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildTextField(String hint, IconData iconData,
      TextEditingController controller, FocusNode focusNode,
      {double bottom = 16}) {
    return Container(
      margin: EdgeInsets.only(bottom: bottom.h),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        style: TextStyle(
          fontFamily: 'NotoSansKR',
          fontSize: 15.sp,
          color: Colors.black,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            fontFamily: 'NotoSansKR',
            color: Color(0xFF929292),
            fontSize: 14.sp,
          ),
          prefixIcon: Icon(
            iconData,
            color: focusNode.hasFocus ? Color(0xFFEAB349) : const Color(0xFF929292),
          ),
          contentPadding: EdgeInsets.symmetric(vertical: 10.h),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5.r),
            borderSide: const BorderSide(color: Color(0xFFCCCCCC)),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5.r),
            borderSide: const BorderSide(color: Color(0xFFCCCCCC)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5.r),
            borderSide: const BorderSide(color: Color(0xFFEAB349)),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(String text, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Color(0xFFEAB349),
          padding: EdgeInsets.symmetric(vertical: 15.h),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        ),
        child: _isLoading
            ? SizedBox(
                height: 20.h,
                width: 20.w,
                child: Lottie.asset(
                  'assets/lottie/loading_ui.json',
                  fit: BoxFit.contain,
                ),
              )
            : Text(
                text,
                style: TextStyle(
                  fontFamily: 'NotoSansKR',
                  fontSize: 16.sp,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  void _showErrorDialog(String message) {
    msgbox(
      context,
      '알림',
      message,
      true,
      () {},
    );
  }

  void _showSuccessDialog(String title, String message) {
    msgbox(
      context,
      title,
      message,
      true,
      () => Navigator.pop(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TopNavigationBarNomalForm(
            title: "계정 찾기",
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: Column(
              children: [
                SizedBox(height: 15.h),
                Container(
                  margin:
                      EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
                  decoration: BoxDecoration(
                    color: Color(0xFFF8F8F8),
                    borderRadius: BorderRadius.circular(5.r),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    tabs: [
                      Tab(text: '아이디 찾기'),
                      Tab(text: '비밀번호 찾기'),
                    ],
                    labelColor: Color(0xFFEAB349),
                    unselectedLabelColor: Color(0xFF929292),
                    labelStyle: TextStyle(
                      fontFamily: 'NotoSansKR',
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                    ),
                    unselectedLabelStyle: TextStyle(
                      fontFamily: 'NotoSansKR',
                      fontSize: 16.sp,
                      fontWeight: FontWeight.normal,
                    ),
                    indicator: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(5.r),
                    ),
                    indicatorPadding: EdgeInsets.all(4.w),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // 아이디 찾기 탭
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 40.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 30.h),
                            Text(
                              '가입 시 등록한 정보를 입력해주세요.',
                              style: TextStyle(
                                fontFamily: 'NotoSansKR',
                                fontSize: 16.sp,
                                color: Color(0xFF666666),
                              ),
                            ),
                            SizedBox(height: 8.h),
                            Text(
                              '(업체회원의 경우 문의사항을 이용해주세요.)',
                              style: TextStyle(
                                fontFamily: 'NotoSansKR',
                                fontSize: 14.sp,
                                color: Color(0xFF999999),
                              ),
                            ),
                            SizedBox(height: 30.h),
                            _buildTextField(
                              '이름',
                              Icons.person,
                              _nameController,
                              _nameFocusNode,
                            ),
                            _buildTextField(
                              '휴대폰 번호 (- 없이 입력)',
                              Icons.phone,
                              _phoneController,
                              _phoneFocusNode,
                              bottom: 30,
                            ),
                            _buildActionButton('아이디 찾기', _findId),
                          ],
                        ),
                      ),
                      // 비밀번호 찾기 탭
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 40.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 30.h),
                            Text(
                              '아이디와 휴대폰 번호를 입력해주세요.',
                              style: TextStyle(
                                fontFamily: 'NotoSansKR',
                                fontSize: 16.sp,
                                color: Color(0xFF666666),
                              ),
                            ),
                            SizedBox(height: 8.h),
                            Text(
                              '(업체 회원님의 경우 문의사항을 이용해주세요.)',
                              style: TextStyle(
                                fontFamily: 'NotoSansKR',
                                fontSize: 14.sp,
                                color: Color(0xFF999999),
                              ),
                            ),
                            SizedBox(height: 30.h),
                            _buildTextField(
                              '아이디',
                              Icons.person,
                              _idController,
                              _idFocusNode,
                            ),
                            _buildTextField(
                              '휴대폰 번호 (- 없이 입력)',
                              Icons.phone,
                              _phoneController2,
                              _phoneFocusNode2,
                              bottom: 30,
                            ),
                            _buildActionButton('임시 비밀번호 발송', _resetPassword),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
