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
import 'package:trustjob/category_user_page.dart';
import 'package:trustjob/my_info_page.dart';


class BottomNavigationBarWidget extends StatefulWidget {
  final String selectedMenu;

  const BottomNavigationBarWidget({
    Key? key,
    required this.selectedMenu,
  }) : super(key: key);

  @override
  _BottomNavigationBarWidgetState createState() =>
      _BottomNavigationBarWidgetState();
}

class _BottomNavigationBarWidgetState extends State<BottomNavigationBarWidget> {
  late String selectedMenu;
  int _selectedIndex = 0; // ✅ 현재 선택된 탭 인덱스

  @override
  void initState() {
    super.initState();
    selectedMenu = widget.selectedMenu;
  }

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

  void _onTabTapped(int index, BuildContext context) async {
    if (index == 2) {
      final prefs = await SharedPreferences.getInstance();
      final corpId = prefs.getString('corpId');

      if (corpId == null) return;

      final res = await http.get(
        Uri.parse(
            'http:///43.203.226.194:3000/purchase/corp/check_purchase?corp_id=$corpId&usage_type=A상품'),
      );

      final result = jsonDecode(res.body);

      if (result['success'] == true && result['purchased'] == true) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => CategoryUserPage()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("A상품을 구매해야 이용할 수 있습니다.")),
        );
      }
    } else {
      setState(() {
        _selectedIndex = index;
      });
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
              label: '카드 리스트',
              iconPath: 'assets/icon_img/btn_home_cheked.svg',
              color: selectedMenu == '카드 리스트'
                  ? Colors.white
                  : const Color(0xFF7851A9),
              iconSize: iconSize,
              fontSize: fontSize,
              onTap: () async {
                if (selectedMenu == '카드 리스트') return;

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
              label: '내 주변 유저',
              iconPath: 'assets/icon_img/btn_chat_nomal.svg',
              color: selectedMenu == '내 주변 유저'
                  ? Colors.white
                  : const Color(0xFF7851A9),
              iconSize: iconSize,
              fontSize: fontSize,
              onTap: () async {
                if (selectedMenu == '내 주변 유저') return;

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
                label: '검색',
                iconPath: 'assets/icon_img/btn_match_nomal.svg',
                color: selectedMenu == '검색'
                    ? Colors.white
                    : const Color(0xFF7851A9),
                iconSize: iconSize,
                fontSize: fontSize,
                onTap: () async {
                  if (selectedMenu == '검색') return;

                  final prefs = await SharedPreferences.getInstance();
                  final corpId = prefs.getString('corpId');

                  if (corpId != null && corpId.isNotEmpty) {
                    final res = await http.get(
                      Uri.parse(
                          'http://43.203.226.194:3000/purchase/corp/check_purchase?corp_id=$corpId&usage_type=A상품'),
                    );
                    final result = jsonDecode(res.body);

                    if (result['success'] == true &&
                        result['purchased'] == true) {
                      await fetchMatchingResults(corpId);
                      setState(() {
                        selectedMenu = '검색';
                      });
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CategoryUserPage(),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("A상품을 구매해야 이용할 수 있습니다.")),
                      );
                    }
                  } else {
                    Navigator.pushReplacementNamed(context, "/login");
                  }
                }),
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
                final String? corpId = prefs.getString('corpId');
                if (corpId != null && corpId.isNotEmpty) {
                  try {
                    await fetchMatchingResults(corpId);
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
                final String? corpId = prefs.getString('corpId');
                if (corpId != null && corpId.isNotEmpty) {
                  try {
                    await fetchMatchingResults(corpId);
                    Navigator.pushReplacementNamed(
                      context,
                      '/communication_main',
                      arguments: {
                        'userId': '',                 // ✅ 빈 값 또는 필요 시 prefs.getString('userId')
                        'corpId': corpId,
                        'currentUserType': 'corp',   // ✅ 필수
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
              label: '기업 정보',
              iconPath: 'assets/icon_img/btn_info_nomal.svg',
              color: selectedMenu == '기업 정보'
                  ? Colors.white
                  : const Color(0xFF7851A9),
              iconSize: iconSize,
              fontSize: fontSize,
              onTap: () async {
                if (selectedMenu == '기업 정보') return;

                // ✅ SharedPreferences에서 userId 불러오기
                final prefs = await SharedPreferences.getInstance();
                final String? userId = prefs.getString('userId');
                final String? corpId = prefs.getString('corpId');
                final String corpName = prefs.getString('corpName') ?? '알 수 없음';
                final String profileImageUrl = prefs.getString('profileImageUrl') ?? '';
                final int coin = prefs.getInt('coin') ?? 0;

                if (corpId != null && corpId.isNotEmpty) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MyInfoPage(
                        userId: userId ?? '', // ✅ ← 이걸 빼먹으면 missing_required_argument
                        corpId: corpId,
                        corpName: '', // 필요한 경우 서버에서 불러와 적용
                        profileImageUrl: '', // 프로필 이미지 URL
                        coin: 0, // 코인 보유 수량
                        currentUserType: 'corp',
                      ),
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
