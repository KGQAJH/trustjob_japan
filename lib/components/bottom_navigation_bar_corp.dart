import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:trustjob/profile_corp.dart';
import 'package:shared_preferences/shared_preferences.dart'; // 🔹 userId 저장된 데이터 불러오기
import 'package:trustjob/match_card_all_list_corp.dart';
import 'package:trustjob/match_card_list_apply_corp.dart';
import 'package:trustjob/home_data_corp.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/nearmap_corp.dart';

class BottomNavigationBarWidget extends StatelessWidget {
  Future<List<Map<String, dynamic>>> fetchMatchingResults(String corpId) async {
    final url = Uri.parse(
        "http://43.203.226.194:3000/matching_corp_user/company?corpId=$corpId");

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
    double iconSize = 25; // 아이콘의 가로 크기 설정
    double fontSize = 12; // 텍스트의 폰트 크기 설정

    return BottomAppBar(
      color: Color(0xFF2F2043),
      child: Container(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          crossAxisAlignment: CrossAxisAlignment.start, // 아이템들이 상단에 배치되도록 설정
          children: [
            buildNavItem(
              '카드 리스트',
              'assets/icon_img/btn_home_cheked.svg',
              Colors.white,
              iconSize,
              fontSize,
              onTap: () async {
                final prefs = await SharedPreferences.getInstance();
                final String? corpId = prefs.getString('corpId');
                if (corpId != null && corpId.isNotEmpty) {
                  // 이미 매칭 리스트 화면에 있다면 pushReplacement로 재진입하여 갱신
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MatchCardAllListCorp(
                        title: "AI 매칭 리스트",
                        corpId: corpId,
                      ),
                    ),
                  );
                } else {
                  Navigator.pushReplacementNamed(context, "/login");
                }
              },
            ),
            buildNavItem(
              '내 주변 유저',
              'assets/icon_img/btn_chat_nomal.svg',
              Color(0xFF7851A9),
              iconSize,
              fontSize,
              onTap: () async {
                final prefs = await SharedPreferences.getInstance();
                final String? corpId = prefs.getString('corpId');
                if (corpId != null && corpId.isNotEmpty) {
                  try {
                    await fetchMatchingResults(corpId);
                    Navigator.pushReplacementNamed(context, '/nearmap_corp');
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
                final String? corpId = prefs.getString('corpId');
                if (corpId != null && corpId.isNotEmpty) {
                  try {
                    // ✅ 매칭 결과 불러오기
                    List<Map<String, dynamic>> matchingData =
                        await fetchMatchingResults(corpId);

                    // ✅ `MatchCardAllList` 페이지로 이동 (title, data, userId 전달)
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => HomeScreenDataCorp(
                          corpId: corpId,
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
                // ✅ SharedPreferences에서 userId 불러오기
                final prefs = await SharedPreferences.getInstance();
                final String? corpId = prefs.getString('corpId');

                if (corpId != null && corpId.isNotEmpty) {
                  // ✅ userId를 UserProfile 페이지로 전달
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CorpProfile(corpId: corpId),
                    ),
                  );
                } else {
                  // ✅ userId가 없으면 로그인 페이지로 이동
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
      onTap: onTap, // 클릭 시 동작 추가
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            iconPath,
            width: iconSize,
            height: iconSize,
            color: color,
          ),
          SizedBox(height: 4), // 아이콘과 텍스트 사이의 간격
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
