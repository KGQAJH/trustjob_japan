import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/main_container.dart'; // ✅ MainContainer 사용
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

  // ✅ MainContainer로 이동하여 일관된 애니메이션 적용
  void _navigateToMainContainer(int tabIndex) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainContainer(
          currentUserType: currentUserType,
          initialIndex: tabIndex,
        ),
      ),
    );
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
      url = Uri.parse("https://api.itlab.io.kr/matching_user_corp?userId=$id");
    }

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        print("✅ 직잡 데이터 불러오기 성공");
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      } else {
        print("❌ 직잡 데이터 불러오기 실패: ${response.statusCode}");
        throw Exception("직잡 데이터 로드 실패: ${response.statusCode}");
      }
    } catch (e) {
      print("Exception occurred: $e");
      throw Exception("직잡 데이터 로드 중 예외 발생: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    double iconSize = 25;
    double fontSize = 12;

    // Hero 위젯으로 감싸서 페이지 전환 시 바텀 네비게이션바는 고정
    return Hero(
      tag: 'bottom_navigation_bar', // 모든 페이지에서 동일한 태그 사용
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: Color.fromARGB(77, 234, 179, 73),
              width: 1.0,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Color.fromARGB(77, 234, 179, 73),
              blurRadius: 4,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: BottomAppBar(
          height: 60, // ✅ 명시적인 높이 설정
          color: Colors.white,
          padding: EdgeInsets.zero, // ✅ 기본 패딩 제거
          elevation: 0, // ✅ 그림자 제거 (경계선만 보이게)
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.center, // ✅ 세로 중앙 정렬
            children: [
              buildNavItem(
                label: '데일리',
                iconPath: 'assets/icon_img/navigation/nv_card.svg',
                color: selectedMenu == '데일리'
                    ? Color.fromARGB(255, 234, 179, 73)
                    : Colors.grey,
                iconSize: iconSize,
                fontSize: fontSize,
                onTap: () async {
                  // 같은 메뉴 클릭 시 무시
                  if (selectedMenu == '데일리') return;

                  final id = await _getId();
                  if (id != null && id.isNotEmpty) {
                    _navigateToMainContainer(0); // ✅ 데일리 탭 (index 0)
                  } else {
                    Navigator.pushReplacementNamed(context, "/login");
                  }
                },
              ),
              buildNavItem(
                  label: '서치',
                  iconPath: 'assets/icon_img/navigation/nv_map.svg',
                  color: selectedMenu == '서치'
                      ? Color.fromARGB(255, 234, 179, 73)
                      : Colors.grey,
                  iconSize: iconSize,
                  fontSize: fontSize,
                  onTap: () async {
                    // 같은 메뉴 클릭 시 무시
                    if (selectedMenu == '서치') return;

                    final id = await _getId();
                    if (id != null && id.isNotEmpty) {
                      _navigateToMainContainer(1); // ✅ 서치 탭 (index 1)
                    } else {
                      Navigator.pushReplacementNamed(context, "/login");
                    }
                  }),
              GestureDetector(
                onTap: () async {
                  // 같은 메뉴 클릭 시 무시
                  if (selectedMenu == '직잡') return;

                  final id = await _getId();
                  if (id != null && id.isNotEmpty) {
                    _navigateToMainContainer(2); // ✅ 직잡 탭 (index 2)
                  } else {
                    Navigator.pushReplacementNamed(context, "/login");
                  }
                },
                onLongPress: () async {
                  // 제안 히스토리로 이동
                  final prefs = await SharedPreferences.getInstance();
                  final String? storedUserType =
                      prefs.getString('currentUserType');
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
                        selectedMenu == '직잡'
                            ? Color.fromARGB(255, 234, 179, 73)
                            : Colors.grey,
                        BlendMode.srcIn,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '직잡',
                      style: TextStyle(
                        color: selectedMenu == '직잡'
                            ? Color.fromARGB(255, 234, 179, 73)
                            : Colors.grey,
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
                color: selectedMenu == '잇톡'
                    ? Color.fromARGB(255, 234, 179, 73)
                    : Colors.grey,
                iconSize: iconSize,
                fontSize: fontSize,
                onTap: () async {
                  // 같은 메뉴 클릭 시 무시
                  if (selectedMenu == '잇톡') return;

                  final id = await _getId();
                  if (id != null && id.isNotEmpty) {
                    _navigateToMainContainer(3); // ✅ 잇톡 탭 (index 3)
                  } else {
                    Navigator.pushReplacementNamed(context, "/login");
                  }
                },
              ),
              buildNavItem(
                  label: 'MY',
                  iconPath: 'assets/icon_img/navigation/nv_my.svg',
                  color: selectedMenu == 'MY'
                      ? Color.fromARGB(255, 234, 179, 73)
                      : Colors.grey,
                  iconSize: iconSize,
                  fontSize: fontSize,
                  onTap: () async {
                    // 같은 메뉴 클릭 시 무시
                    if (selectedMenu == 'MY') return;

                    final id = await _getId();
                    if (id != null && id.isNotEmpty) {
                      _navigateToMainContainer(4); // ✅ MY 탭 (index 4)
                    } else {
                      Navigator.pushReplacementNamed(context, "/login");
                    }
                  }),
            ],
          ),
        ),
      ),
    ); // Hero 위젯 닫기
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
          color: isSelected ? Color.fromARGB(255, 234, 179, 73) : Colors.grey,
          colorBlendMode: BlendMode.srcIn,
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              Icons.work_outline,
              size: iconSize,
              color:
                  isSelected ? Color.fromARGB(255, 234, 179, 73) : Colors.grey,
            );
          },
        ),
      ),
    );
  }
}
