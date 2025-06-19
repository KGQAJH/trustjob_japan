import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/match_card_all_list_corp.dart';
import 'package:trustjob/category_user_page.dart';
import 'package:trustjob/my_info_page.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class BottomNavigationBarWidget extends StatefulWidget {
  final String selectedMenu;
  final String currentUserType; // 'user' or 'corp'

  const BottomNavigationBarWidget({
    Key? key,
    required this.selectedMenu,
    required this.currentUserType,
  }) : super(key: key);

  @override
  _BottomNavigationBarWidgetState createState() => _BottomNavigationBarWidgetState();
}

class _BottomNavigationBarWidgetState extends State<BottomNavigationBarWidget> {
  late String selectedMenu;
  late String currentUserType;

  @override
  void initState() {
    super.initState();
    selectedMenu = widget.selectedMenu;
    currentUserType = widget.currentUserType;
  }

  Future<String?> _getId() async {
    final prefs = await SharedPreferences.getInstance();
    return currentUserType == 'user' ? prefs.getString('userId') : prefs.getString('corpId');
  }

  @override
  Widget build(BuildContext context) {
    double iconSize = 25;
    double fontSize = 12;

    return BottomAppBar(
      color: const Color(0xFF2F2043),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildNavItem(
            label: '카드 리스트',
            iconPath: 'assets/icon_img/btn_home_cheked.svg',
            color: selectedMenu == '카드 리스트' ? Colors.white : const Color(0xFF7851A9),
            iconSize: iconSize,
            fontSize: fontSize,
            onTap: () async {
              if (selectedMenu == '카드 리스트') return;
              final id = await _getId();
              if (id != null && id.isNotEmpty) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MatchCardAllListCorp(title: "AI 매칭 리스트", corpId: id),
                  ),
                );
              } else {
                Navigator.pushReplacementNamed(context, "/login");
              }
            },
          ),
          buildNavItem(
            label: '잡톡',
            iconPath: 'assets/icon_img/btn_chat.svg',
            color: selectedMenu == '잡톡' ? Colors.white : const Color(0xFF7851A9),
            iconSize: iconSize,
            fontSize: fontSize,
            onTap: () async {
              if (selectedMenu == '잡톡') return;
              final prefs = await SharedPreferences.getInstance();
              final userId = prefs.getString('userId');
              final corpId = prefs.getString('corpId');
              final id = await _getId();

              if (id != null && id.isNotEmpty) {
                Navigator.pushReplacementNamed(
                  context,
                  '/communication_main',
                  arguments: {
                    'userId': userId ?? '',
                    'corpId': corpId ?? '',
                    'currentUserType': currentUserType,
                  },
                );
              } else {
                Navigator.pushReplacementNamed(context, "/login");
              }
            },
          ),
          buildNavItem(
            label: '검색',
            iconPath: 'assets/icon_img/btn_match_nomal.svg',
            color: selectedMenu == '검색' ? Colors.white : const Color(0xFF7851A9),
            iconSize: iconSize,
            fontSize: fontSize,
            onTap: () async {
              if (selectedMenu == '검색') return;
              final id = await _getId();
              if (id != null && id.isNotEmpty) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => CategoryUserPage()),
                );
              } else {
                Navigator.pushReplacementNamed(context, "/login");
              }
            },
          ),
          buildNavItem(
            label: '결제',
            iconPath: 'assets/icon_img/btn_chat_nomal.svg',
            color: selectedMenu == '결제' ? Colors.white : const Color(0xFF7851A9),
            iconSize: iconSize,
            fontSize: fontSize,
            onTap: () async {
              if (selectedMenu == '결제') return;
              final id = await _getId();
              if (id != null && id.isNotEmpty) {
                Navigator.pushReplacementNamed(context, '/SubscriptionPage');
              } else {
                Navigator.pushReplacementNamed(context, "/login");
              }
            },
          ),
          buildNavItem(
            label: '정보',
            iconPath: 'assets/icon_img/btn_info_nomal.svg',
            color: selectedMenu == '정보' ? Colors.white : const Color(0xFF7851A9),
            iconSize: iconSize,
            fontSize: fontSize,
            onTap: () async {
              final prefs = await SharedPreferences.getInstance();
              final String? userId = prefs.getString('userId');
              final String? corpId = prefs.getString('corpId');

              if (userId != null && userId.isNotEmpty) {
                // ✅ 유저일 경우
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MyInfoPage(
                      userId: userId,
                      corpId: '',
                      corpName: '',
                      profileImageUrl: '',
                      coin: 0,
                      currentUserType: 'user',
                    ),
                  ),
                );
              } else if (corpId != null && corpId.isNotEmpty) {
                // ✅ 기업일 경우
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MyInfoPage(
                      userId: '',
                      corpId: corpId,
                      corpName: '',
                      profileImageUrl: '',
                      coin: 0,
                      currentUserType: 'corp',
                    ),
                  ),
                );
              } else {
                // ✅ 로그인 정보 없을 경우
                Navigator.pushReplacementNamed(context, "/login");
              }
            }
          ),
        ],
      ),
    );
  }

  Widget buildNavItem({
    required String label,
    required String iconPath,
    required Color color,
    required double iconSize,
    required double fontSize,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            iconPath,
            width: iconSize,
            height: iconSize,
            color: color,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: fontSize,
              fontFamily: 'NotoSansKR-Regular',
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
