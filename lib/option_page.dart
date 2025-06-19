import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/bottom_nv.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'hrm_page.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';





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
                  const SizedBox(height: 30),
                      buildDivider(),

                      /// 🔸 설정 버튼 (비활성)
                      _buildMenuItem(
                        context,
                        'assets/icon_img/info/info_option.svg',
                        '설정',
                        '모든 설정들을 바꿀 수 있어요!',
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
    String svgAssetPath,
    String title,
    String subtitle, {
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap, // 눌렀을 때만 실행
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color.fromARGB(255, 245, 245, 245),
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: SvgPicture.asset(
                svgAssetPath,
                width: 24,
                height: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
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
