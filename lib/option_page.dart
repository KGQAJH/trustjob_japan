import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/bottom_nv.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'hrm_page.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'popup/option_tcu.dart';
import 'popup/option_open_source.dart';
import 'change_password_page.dart'; // ★ 추가
import 'popup/msgbox_delete.dart';
import 'questions_page.dart';

class OptionPage extends StatefulWidget {
  final String userId;
  final String corpId;
  final String currentUserType;

  const OptionPage({
    super.key,
    required this.userId,
    required this.corpId,
    required this.currentUserType,
  });

  @override
  State<OptionPage> createState() => _OptionPageState();
}

class _OptionPageState extends State<OptionPage> {
  String? userId;
  String userName = '';
  String companyName = '';
  bool isLoading = true;
  String userImageUrl = ''; // ← 프로필 이미지 URL 저장용

  @override
  void initState() {
    super.initState();
    print('✅ [MyInfoPage] userId: ${widget.userId}');
    print('✅ [MyInfoPage] corpId: ${widget.corpId}');
    print('✅ [MyInfoPage] currentUserType: ${widget.currentUserType}');

    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          TopNavigationBarNomalForm(
            title: '설정',
            onBack: () => Navigator.pop(context),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFE0E0E0)),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  _buildMenuItem(
                    context,
                    '알림',
                    '사-잇의 모든 알림 수신을 허용/거부할 수 있어요!',
                    titleColor: Colors.black, // 원하는 색상 지정
                    onTap: () {},
                  ),
                  buildDivider(),
                  _buildMenuItem(
                    context,
                    '문의하기',
                    '사-잇의 도움이 필요하면 언제든지!',
                    titleColor: Colors.black, // 원하는 색상 지정
                    onTap: () {
                      // ➡ 문의하기 페이지로 이동
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuestionsPage(
                            userId: widget.userId,
                          ),
                        ),
                      );
                    },
                  ),
                  buildDivider(),
                  _buildMenuItem(
                    context,
                    '서비스 이용약관',
                    '꼭! 상세히 확인해보세요!',
                    titleColor: Colors.black,
                    onTap: () {
                      showTermsModal(context); // ← 팝업 띄우기 함수 호출
                    },
                  ),
                  buildDivider(),
                  _buildMenuItem(
                    context,
                    '오픈소스',
                    '사-잇 내 모든 오픈소스에 대한 저작권 안내',
                    titleColor: Colors.black, // 원하는 색상 지정
                    onTap: () {
                      showSourceModal(context);
                    },
                  ),
                  buildDivider(),
                  _buildMenuItem(
                    context,
                    '비밀번호 변경',
                    '6개월 주기로 변경하는걸 추천드려요!',
                    titleColor: Colors.black, // 원하는 색상 지정

                    onTap: () async {
                      final prefs = await SharedPreferences.getInstance();
                      final uid = prefs.getString('userId') ?? widget.userId;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChangePasswordPage(userId: uid),
                        ),
                      );
                    },
                  ),
                  buildDivider(),
                  _buildMenuItem(
                    context,
                    '회원탈퇴',
                    '언제든지 다시 볼 그날까지 기다릴게요!',
                    titleColor: Colors.black,
                    onTap: () {
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => MsgBoxDelete(
                          userId: widget.userId, // ✔️ 필수 전달
                          // onLogout 는 선택 파라미터 (로그아웃 후 추가 동작 필요 시)
                          // 예: onLogout: () => someAnalytics.logEvent('user_delete'),
                        ),
                      );
                    },
                  ),
                  buildDivider(),
                  _buildMenuItem(
                    context,
                    '로그아웃',
                    '활성화된 계정을 로그아웃할 수 있어요!',
                    titleColor: Colors.red,
                    onTap: () async {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.remove('userId');
                      await prefs.remove('corpId');
                      Navigator.pushReplacementNamed(context, "/login");
                    },
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: 'MY',
        currentUserType: widget.currentUserType,
      ),
    );
  }

  Widget buildDivider() {
    return const Divider(
      thickness: 0.5,
      height: 1,
      color: Color(0xFFE0E0E0),
      indent: 20,
      endIndent: 20,
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    String title,
    String subtitle, {
    Color titleColor = Colors.black, // ✅ title 색상 지정 가능
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(12),
        color: Colors.transparent, // 👉 터치 인식 보장
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: titleColor, // ✅ 적용
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF9D9D9D),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
