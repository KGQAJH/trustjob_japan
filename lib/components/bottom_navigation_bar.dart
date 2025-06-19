import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:trustjob/profile_user.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/match_card_all_list.dart';
import 'package:trustjob/match_card_list_apply.dart';
import 'package:trustjob/home_data_user.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/nearmap.dart';
import 'package:trustjob/category_corp_page.dart';
import 'package:trustjob/my_info_page.dart';

class BottomNavigationBarWidget extends StatelessWidget {
  final String selectedMenu;
  // ↑ 현재 어떤 메뉴(버튼)을 눌러서 진입했는지 구분하기 위한 변수
  //  ex) '카드 리스트', '내 주변 유저', '기업 정보' 등

  const BottomNavigationBarWidget({
    Key? key,
    required this.selectedMenu,
  }) : super(key: key);

  Future<List<Map<String, dynamic>>> fetchMatchingResults(String userId) async {
    final url = Uri.parse(
        "http://43.203.226.194:3000/matching_user_corp?userId=$userId");

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        print("✅ 매칭 데이터 불러오기 성공");
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      } else {
        print("❌ 매칭 데이터 불러오기 실패: ${response.statusCode}");
        throw Exception("매칭 데이터 로드 실패: ${response.statusCode}");
      }
    } catch (e) {
      print("Exception occurred: $e");
      throw Exception("매칭 데이터 로드 중 예외 발생: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    double iconSize = 25;
    double fontSize = 12;

    return BottomAppBar(
      color: Color(0xFF2F2043),
      child: Container(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildNavItem(
              label: '매칭 리스트',
              iconPath: 'assets/icon_img/btn_home_cheked.svg',
              color: selectedMenu == '매칭 리스트'
                  ? Colors.white
                  : const Color(0xFF7851A9),
              iconSize: iconSize,
              fontSize: fontSize,
              onTap: () async {
                if (selectedMenu == '매칭 리스트') return;

                final prefs = await SharedPreferences.getInstance();
                final String? userId = prefs.getString('userId');
                if (userId != null && userId.isNotEmpty) {
                  // 이미 매칭 리스트 화면에 있다면 pushReplacement로 재진입하여 갱신
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MatchCardAllList(
                        title: "AI 매칭 리스트",
                        userId: userId,
                      ),
                    ),
                  );
                } else {
                  Navigator.pushReplacementNamed(context, "/login");
                }
              },
            ),
            buildNavItem(
              label: '내 주변 회사',
              iconPath: 'assets/icon_img/btn_chat_nomal.svg',
              color: selectedMenu == '내 주변 회사'
                  ? Colors.white
                  : const Color(0xFF7851A9),
              iconSize: iconSize,
              fontSize: fontSize,
              onTap: () async {
                if (selectedMenu == '내 주변 회사') return;

                final prefs = await SharedPreferences.getInstance();
                final String? userId = prefs.getString('userId');
                if (userId != null && userId.isNotEmpty) {
                  try {
                    await fetchMatchingResults(userId);
                    Navigator.pushReplacementNamed(context, '/nearmap');
                  } catch (e) {
                    print("❌ 데이터 불러오기 실패: $e");
                  }
                } else {
                  Navigator.pushReplacementNamed(context, "/login");
                }
              },
            ),
            buildNavItem(
              label: '검색',
              iconPath: 'assets/icon_img/btn_match_nomal.svg',
              color:
                  selectedMenu == '검색' ? Colors.white : const Color(0xFF7851A9),
              iconSize: iconSize,
              fontSize: fontSize,
              onTap: () async {
                if (selectedMenu == '검색') return;

                final prefs = await SharedPreferences.getInstance();
                final String? userId = prefs.getString('userId');
                if (userId != null && userId.isNotEmpty) {
                  try {
                    await fetchMatchingResults(userId);
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CategoryCorpPage(),
                      ),
                    );
                  } catch (e) {
                    print("❌ 데이터 불러오기 실패: $e");
                  }
                } else {
                  Navigator.pushReplacementNamed(context, "/login");
                }
              },
            ),
            buildNavItem(
              label: '결제',
              iconPath: 'assets/icon_img/btn_chat_nomal.svg',
              color:
                  selectedMenu == '결제' ? Colors.white : const Color(0xFF7851A9),
              iconSize: iconSize,
              fontSize: fontSize,
              onTap: () async {
                if (selectedMenu == '결제') return;

                final prefs = await SharedPreferences.getInstance();
                final String? userId = prefs.getString('userId');
                if (userId != null && userId.isNotEmpty) {
                  try {
                    await fetchMatchingResults(userId);
                    Navigator.pushReplacementNamed(
                        context, '/SubscriptionPage');
                  } catch (e) {
                    print("❌ 데이터 불러오기 실패: $e");
                  }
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
                final String? userId = prefs.getString('userId');
                if (userId != null && userId.isNotEmpty) {
                  try {
                    await fetchMatchingResults(userId);
                    Navigator.pushReplacementNamed(
                      context,
                      '/communication_main',
                      arguments: {
                        'userId': userId,
                        'corpId': '',
                        'currentUserType': 'user',
                      },
                    );
                  } catch (e) {
                    print("❌ 데이터 불러오기 실패: $e");
                  }
                } else {
                  Navigator.pushReplacementNamed(context, "/login");
                }
              },
            ),

            buildNavItem(
              label: '내 정보',
              iconPath: 'assets/icon_img/btn_info_nomal.svg',
              color: selectedMenu == '내 정보'
                  ? Colors.white
                  : const Color(0xFF7851A9),
              iconSize: iconSize,
              fontSize: fontSize,
              onTap: () async {
                if (selectedMenu == '내 정보') return;

                final prefs = await SharedPreferences.getInstance();
                final String? userId = prefs.getString('userId');
                final String? corpId = prefs.getString('corpId');
                final String corpName = prefs.getString('corpName') ?? '알 수 없음';
                final String profileImageUrl = prefs.getString('profileImageUrl') ?? '';
                final int coin = prefs.getInt('coin') ?? 0;

                if (userId != null && userId.isNotEmpty) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MyInfoPage(
                        userId: userId, // ✅ ← 이걸 빼먹으면 missing_required_argument
                        corpId: corpId ?? '',
                        corpName: corpName,
                        profileImageUrl: profileImageUrl,
                        coin: coin,
                        currentUserType: corpId != null ? 'corp' : 'user',
                      ),
                    ),
                  );
                } else {
                  Navigator.pushReplacementNamed(context, "/login");
                }
              }
            ),
          ],
        ),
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
          SizedBox(height: 4),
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

