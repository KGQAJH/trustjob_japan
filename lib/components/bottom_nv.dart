import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/main_container.dart'; // ✅ MainContainer 사용
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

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
  bool _hasUnreadNotification = false; // 읽지 않은 알림 여부
  bool _hasUnreadChat = false; // 읽지 않은 채팅 여부

  @override
  void initState() {
    super.initState();
    selectedMenu = widget.selectedMenu;
    currentUserType = widget.currentUserType;
    _checkUnreadStatus(); // 초기 로드 시 읽지 않은 상태 체크
  }

  // ✅ 읽지 않은 알림/채팅 상태 체크
  Future<void> _checkUnreadStatus() async {
    final prefs = await SharedPreferences.getInstance();
    String userType = currentUserType;

    // currentUserType 보정
    if (userType != 'user' && userType != 'corp') {
      final storedUserType = prefs.getString('currentUserType');
      if (storedUserType == 'user' || storedUserType == 'corp') {
        userType = storedUserType!;
      } else {
        final userId = prefs.getString('userId');
        final corpId = prefs.getString('corpId');
        if (userId != null && userId.isNotEmpty) {
          userType = 'user';
        } else if (corpId != null && corpId.isNotEmpty) {
          userType = 'corp';
        }
      }
    }

    final userId = prefs.getString('userId') ?? '';
    final corpId = prefs.getString('corpId') ?? '';
    final targetId = userType == 'user' ? userId : corpId;

    if (targetId.isEmpty) return;

    try {
      // 1. 읽지 않은 알림 체크
      final notifParam = userType == 'user' ? 'user_id=$targetId' : 'corp_id=$targetId';
      final notifUrl = Uri.parse("${AppConfig.apiBaseUrl}/notifications?$notifParam");
      final notifResponse = await http.get(notifUrl);

      bool hasUnreadNotif = false;
      if (notifResponse.statusCode == 200) {
        final notifData = json.decode(notifResponse.body);
        if (notifData['success'] == true) {
          final notifications = notifData['notifications'] as List;
          hasUnreadNotif = notifications.any((n) {
            final isRead = n['is_read'];
            return isRead == 0 || isRead == false;
          });
        }
      }

      // 2. 읽지 않은 채팅 체크
      final chatUrl = userType == 'user'
          ? Uri.parse('${AppConfig.apiBaseUrl}/chat_rooms/user?userId=$targetId')
          : Uri.parse('${AppConfig.apiBaseUrl}/chat_rooms?corpId=$targetId');

      final chatResponse = await http.get(chatUrl);

      bool hasUnreadChat = false;
      if (chatResponse.statusCode == 200) {
        final chatData = json.decode(chatResponse.body);
        if (chatData['success'] == true) {
          final chatRooms = chatData['chatRooms'] as List;
          final totalUnread = chatRooms.fold<int>(0, (sum, room) {
            final unreadCount = room['unread_count'];
            return sum + (unreadCount is int ? unreadCount : 0);
          });
          hasUnreadChat = totalUnread > 0;
        }
      }

      if (mounted) {
        setState(() {
          _hasUnreadNotification = hasUnreadNotif;
          _hasUnreadChat = hasUnreadChat;
        });
      }
    } catch (e) {
      debugPrint('[bottom_nv] 읽지 않은 상태 체크 오류: $e');
    }
  }

  // ✅ MainContainer로 이동하여 일관된 애니메이션 적용
  Future<void> _navigateToMainContainer(int tabIndex) async {
    // ✅ currentUserType이 비정상적인 경우 SharedPreferences에서 가져오기
    String validUserType = currentUserType;
    if (currentUserType != 'user' && currentUserType != 'corp') {
      final prefs = await SharedPreferences.getInstance();
      final storedUserType = prefs.getString('currentUserType');
      if (storedUserType == 'user' || storedUserType == 'corp') {
        validUserType = storedUserType!;
      } else {
        // 저장된 ID로 타입 추론
        final userId = prefs.getString('userId');
        final corpId = prefs.getString('corpId');
        if (userId != null && userId.isNotEmpty) {
          validUserType = 'user';
        } else if (corpId != null && corpId.isNotEmpty) {
          validUserType = 'corp';
        }
      }
      debugPrint('⚠️ [bottom_nv] currentUserType 보정: "$currentUserType" → "$validUserType"');
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainContainer(
          currentUserType: validUserType,
          initialIndex: tabIndex,
        ),
      ),
    );
  }

  Future<String?> _getId() async {
    final prefs = await SharedPreferences.getInstance();

    // ✅ 안전한 ID 가져오기 - currentUserType이 빈 문자열일 경우 대비
    if (currentUserType == 'user') {
      return prefs.getString('userId');
    } else if (currentUserType == 'corp') {
      return prefs.getString('corpId');
    } else {
      // currentUserType이 비정상적인 경우, 저장된 값 중 하나라도 있으면 반환
      debugPrint('⚠️ [bottom_nv] currentUserType이 비정상: "$currentUserType"');
      final userId = prefs.getString('userId');
      final corpId = prefs.getString('corpId');
      if (userId != null && userId.isNotEmpty) return userId;
      if (corpId != null && corpId.isNotEmpty) return corpId;
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> fetchMatchingResults(
      String id, String userType) async {
    late Uri url;

    if (userType == 'corp') {
      url = Uri.parse(
          "${AppConfig.apiBaseUrl}/matching_corp_user/company?corpId=$id");
    } else {
      url = Uri.parse("${AppConfig.apiBaseUrl}/matching_user_corp?userId=$id");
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

    // ✅ bottomNavigationBar 슬롯에서는 Container만 사용
    return Container(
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
      child: SafeArea(
        top: false,
        child: Container(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.center,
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
                      'assets/icon_img/navigation/nv_gicjob.svg',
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
              // ✅ 잇톡 탭 - 빨간점 표시 기능 추가
              buildNavItemWithBadge(
                label: '잇톡',
                iconPath: 'assets/icon_img/navigation/nv_noti_and_chat.svg',
                color: selectedMenu == '잇톡'
                    ? Color.fromARGB(255, 234, 179, 73)
                    : Colors.grey,
                iconSize: iconSize,
                fontSize: fontSize,
                showBadge: _hasUnreadNotification || _hasUnreadChat,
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

  // ✅ 빨간점(배지) 포함 네비게이션 아이템
  Widget buildNavItemWithBadge({
    required String label,
    required String iconPath,
    required Color color,
    required double iconSize,
    required double fontSize,
    required bool showBadge,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              SizedBox(
                width: iconSize,
                height: iconSize,
                child: SvgPicture.asset(
                  iconPath,
                  colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                ),
              ),
              // ✅ 빨간점 표시
              if (showBadge)
                Positioned(
                  right: -3,
                  top: -3,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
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
