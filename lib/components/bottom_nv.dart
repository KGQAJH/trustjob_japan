import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/match_card_all_list.dart';
import 'package:trustjob/match_card_all_list_corp.dart';
import 'package:trustjob/category_user_page.dart';
import 'package:trustjob/my_info_page.dart';
import 'package:trustjob/nearmap.dart';
import 'package:trustjob/nearmap_corp.dart';
import 'package:trustjob/category_user_page.dart';
import 'package:trustjob/category_corp_page.dart';
import 'package:http/http.dart' as http;
import 'package:trustjob/popup/msgbox.dart';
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
  _BottomNavigationBarWidgetState createState() =>
      _BottomNavigationBarWidgetState();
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
    return currentUserType == 'user'
        ? prefs.getString('userId')
        : prefs.getString('corpId');
  }

  Future<List<Map<String, dynamic>>> fetchMatchingResults(
      String id, String userType) async {
    late Uri url;

    if (userType == 'corp') {
      url = Uri.parse(
          "http://15.165.253.125:3000/matching_corp_user/company?corpId=$id");
    } else {
      url =
          Uri.parse("http://15.165.253.125:3000/matching_user_corp?userId=$id");
    }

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
      color: const Color(0xFF2F2043),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildNavItem(
            label: '데일리',
            iconPath: 'assets/icon_img/navigation/nv_card.svg',
            color:
                selectedMenu == '데일리' ? Colors.white : const Color(0xFF7851A9),
            iconSize: iconSize,
            fontSize: fontSize,
            onTap: () async {
              if (selectedMenu == '데일리') return;
              final id = await _getId();
              if (id != null && id.isNotEmpty) {
                if (currentUserType == 'corp') {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          MatchCardAllListCorp(title: "데일리", corpId: id),
                    ),
                  );
                } else {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MatchCardAllList(
                          title: "데일리", userId: id, currentUserType: 'user'),
                    ),
                  );
                }
              } else {
                Navigator.pushReplacementNamed(context, "/login");
              }
            },
          ),
          buildNavItem(
              label: '니어',
              iconPath: 'assets/icon_img/navigation/nv_map.svg',
              color:
                  selectedMenu == '니어' ? Colors.white : const Color(0xFF7851A9),
              iconSize: iconSize,
              fontSize: fontSize,
              onTap: () async {
                if (selectedMenu == '니어') return;

                final prefs = await SharedPreferences.getInstance();
                final String? id = currentUserType == 'corp'
                    ? prefs.getString('corpId')
                    : prefs.getString('userId');

                if (id != null && id.isNotEmpty) {
                  try {
                    await fetchMatchingResults(id, currentUserType);
                    Navigator.pushReplacementNamed(
                      context,
                      currentUserType == 'corp' ? '/nearmap_corp' : '/nearmap',
                    );
                  } catch (e) {
                    print("❌ 데이터 불러오기 실패: $e");
                  }
                } else {
                  Navigator.pushReplacementNamed(context, "/login");
                }
              }),
          buildNavItem(
            label: '검색',
            iconPath: 'assets/icon_img/navigation/nv_search.svg',
            color:
                selectedMenu == '검색' ? Colors.white : const Color(0xFF7851A9),
            iconSize: iconSize,
            fontSize: fontSize,
            onTap: () async {
              if (selectedMenu == '검색') return;

              final prefs = await SharedPreferences.getInstance();
              final String? id = currentUserType == 'corp'
                  ? prefs.getString('corpId')
                  : prefs.getString('userId');

              if (id != null && id.isNotEmpty) {
                if (currentUserType == 'corp') {
                  // ✅ 기업: A상품 구매 여부 확인
                  final res = await http.get(Uri.parse(
                    'http://15.165.253.125:3000/purchase/corp/check_purchase?corp_id=$id&usage_type=A상품',
                  ));
                  final result = jsonDecode(res.body);

                  if (result['success'] == true &&
                      result['purchased'] == true) {
                    await fetchMatchingResults(id, 'corp');
                    setState(() => selectedMenu = '검색');
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (context) => CategoryUserPage()),
                    );
                  } else {
                    msgbox(
                      context,
                      'A상품 미보유',
                      '상품을 구매하러 가시겠습니까?',
                      false, // yesOnly = false → [예] [아니오] 버튼 둘 다 보임
                      () {
                        // 👉 확인(예) 버튼 눌렀을 때 이동할 로직
                        Navigator.pushNamed(
                            context, '/SubscriptionPage'); // 예시: 결제 페이지 이동
                      },
                      onNoPressed: () {
                        // 👉 아니오 버튼 눌렀을 때 추가 행동이 있다면 여기에 작성 (없으면 생략 가능)
                        print("사용자가 구매를 취소했습니다");
                      },
                    );
                  }
                } else {
                  // ✅ 유저: 바로 기업 목록
                  try {
                    await fetchMatchingResults(id, 'user');
                    setState(() => selectedMenu = '검색');
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (context) => CategoryCorpPage()),
                    );
                  } catch (e) {
                    print("❌ 데이터 불러오기 실패: $e");
                  }
                }
              } else {
                Navigator.pushReplacementNamed(context, "/login");
              }
            },
          ),
          buildNavItem(
            label: '잡톡',
            iconPath: 'assets/icon_img/navigation/nv_noti_and_chat.svg',
            color:
                selectedMenu == '잡톡' ? Colors.white : const Color(0xFF7851A9),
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
              label: 'MY',
              iconPath: 'assets/icon_img/navigation/nv_my.svg',
              color:
                  selectedMenu == 'MY' ? Colors.white : const Color(0xFF7851A9),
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
              }),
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
          SizedBox(
            width: iconSize,
            height: iconSize,
            child: SvgPicture.asset(
              iconPath,
              colorFilter: ColorFilter.mode(color, BlendMode.srcIn), // ✅ 안전한 방식
            ),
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
