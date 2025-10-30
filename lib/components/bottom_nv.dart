import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/match_card_all_list.dart';
import 'package:trustjob/match_card_all_list_corp.dart';
import 'package:trustjob/my_info_page.dart';
import 'package:trustjob/search_main_page.dart';
import 'package:trustjob/search_type.dart';
import 'package:trustjob/job_post_list.dart';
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
          "https://api.itlab.io.kr/matching_corp_user/company?corpId=$id");
    } else {
      url =
          Uri.parse("https://api.itlab.io.kr/matching_user_corp?userId=$id");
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
      color: const Color.fromARGB(255, 0, 0, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildNavItem(
            label: '데일리',
            iconPath: 'assets/icon_img/navigation/nv_card.svg',
            color: selectedMenu == '데일리' ? Colors.white : Colors.grey,
            iconSize: iconSize,
            fontSize: fontSize,
            onTap: () async {
              // 같은 메뉴 클릭 시 무시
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
              label: '서치',
              iconPath: 'assets/icon_img/navigation/nv_map.svg',
              color: selectedMenu == '서치' ? Colors.white : Colors.grey,
              iconSize: iconSize,
              fontSize: fontSize,
              onTap: () async {
                // 같은 메뉴 클릭 시 무시
                if (selectedMenu == '서치') return;

                final prefs = await SharedPreferences.getInstance();
                final String? id = currentUserType == 'corp'
                    ? prefs.getString('corpId')
                    : prefs.getString('userId');

                if (id != null && id.isNotEmpty) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SearchType(
                        currentUserType: currentUserType,
                      ),
                    ),
                  );
                } else {
                  Navigator.pushReplacementNamed(context, "/login");
                }
              }),
          GestureDetector(
            onTap: () async {
              // 같은 메뉴 클릭 시 무시
              if (selectedMenu == '매칭') return;

              print('🔍 매칭 탭 클릭됨');
              final prefs = await SharedPreferences.getInstance();
              // SharedPreferences에서 currentUserType 가져오기
              final String? storedUserType = prefs.getString('currentUserType');
              final String userType = storedUserType ?? currentUserType;

              print('🔍 userType: $userType');

              final String? id = userType == 'corp'
                  ? prefs.getString('corpId')
                  : prefs.getString('userId');

              print('🔍 id: $id');

              if (id != null && id.isNotEmpty) {
                print('🔍 JobPostListPage로 이동 시도');
                // 회사와 개인 모두 JobPostListPage로 이동
                try {
                  Navigator.pushReplacementNamed(
                    context,
                    '/job_post_list',
                    arguments: {
                      'currentUserType': userType,
                    },
                  );
                  print('🔍 Navigator.pushReplacementNamed 실행 완료');
                } catch (e) {
                  print('🔍 Navigator 오류: $e');
                  // 대안: MaterialPageRoute 사용
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => JobPostListPage(
                        currentUserType: userType,
                      ),
                    ),
                  );
                  print('🔍 MaterialPageRoute로 이동 시도');
                }
              } else {
                print('🔍 로그인 페이지로 이동');
                Navigator.pushReplacementNamed(context, "/login");
              }
            },
            onLongPress: () async {
              // 제안 히스토리로 이동
              final prefs = await SharedPreferences.getInstance();
              final String? storedUserType = prefs.getString('currentUserType');
              final String userType = storedUserType ?? currentUserType;
              
              final String? id = userType == 'corp'
                  ? prefs.getString('corpId')
                  : prefs.getString('userId');

              if (id != null && id.isNotEmpty) {
                Navigator.pushNamed(
                  context,
                  '/proposal_history',
                  arguments: {
                    'currentUserType': userType,
                  },
                );
              } else {
                Navigator.pushReplacementNamed(context, "/login");
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  'assets/icon_img/navigation/nv_search.svg',
                  width: iconSize,
                  height: iconSize,
                  colorFilter: ColorFilter.mode(
                    selectedMenu == '매칭' ? Colors.white : Colors.grey,
                    BlendMode.srcIn,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '매칭',
                  style: TextStyle(
                    color: selectedMenu == '매칭' ? Colors.white : Colors.grey,
                    fontSize: fontSize,
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          buildNavItem(
            label: '잇톡',
            iconPath: 'assets/icon_img/navigation/nv_noti_and_chat.svg',
            color: selectedMenu == '잇톡' ? Colors.white : Colors.grey,
            iconSize: iconSize,
            fontSize: fontSize,
            onTap: () async {
              // 같은 메뉴 클릭 시 무시
              if (selectedMenu == '잇톡') return;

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
              color: selectedMenu == 'MY' ? Colors.white : Colors.grey,
              iconSize: iconSize,
              fontSize: fontSize,
              onTap: () async {
                // 같은 메뉴 클릭 시 무시
                if (selectedMenu == 'MY') return;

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
              fontFamily: 'NotoSansKR',
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  // PNG 이미지용 네비게이션 아이템 (텍스트 없음)
  Widget buildNavItemImage({
    required String label,
    required String imagePath,
    required bool isSelected,
    required double iconSize,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Image.asset(
          imagePath,
          width: iconSize,
          height: iconSize,
          fit: BoxFit.contain,
          color: isSelected ? Colors.white : Colors.grey,
          colorBlendMode: BlendMode.srcIn,
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              Icons.work_outline,
              size: iconSize,
              color: isSelected ? Colors.white : Colors.grey,
            );
          },
        ),
      ),
    );
  }
}
