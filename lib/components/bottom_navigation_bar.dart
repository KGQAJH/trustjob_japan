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

class BottomNavigationBarWidget extends StatelessWidget {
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
              '매칭 리스트',
              'assets/icon_img/btn_home_cheked.svg',
              Colors.white,
              iconSize,
              fontSize,
              onTap: () async {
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
              '내 주변 회사',
              'assets/icon_img/btn_chat_nomal.svg',
              Color(0xFF7851A9),
              iconSize,
              fontSize,
              onTap: () async {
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
              '검색',
              'assets/icon_img/btn_match_nomal.svg',
              Color(0xFF7851A9),
              iconSize,
              fontSize,
              onTap: () async {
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
              'HOME',
              'assets/icon_img/btn_match_nomal.svg',
              Color(0xFF7851A9),
              iconSize,
              fontSize,
              onTap: () async {
                final prefs = await SharedPreferences.getInstance();
                final String? userId = prefs.getString('userId');
                if (userId != null && userId.isNotEmpty) {
                  try {
                    await fetchMatchingResults(userId);
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => HomeScreenDataUser(
                          userId: userId,
                        ),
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
              '잡챗',
              'assets/icon_img/btn_chat.svg',
              Color(0xFF7851A9),
              iconSize,
              fontSize,
              onTap: () {
                // 잡챗 페이지 이동 기능 추가 가능
              },
            ),
            buildNavItem(
              '내 정보',
              'assets/icon_img/btn_info_nomal.svg',
              Color(0xFF7851A9),
              iconSize,
              fontSize,
              onTap: () async {
                final prefs = await SharedPreferences.getInstance();
                final String? userId = prefs.getString('userId');

                if (userId != null && userId.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => UserProfile(userId: userId),
                    ),
                  );
                } else {
                  Navigator.pushReplacementNamed(context, "/login");
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget buildNavItem(String label, String iconPath, Color color,
      double iconSize, double fontSize,
      {required VoidCallback onTap}) {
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
