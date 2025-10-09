import 'dart:convert';
import 'package:flutter/material.dart';
import 'noti_page.dart';
import 'chat_main_page.dart';
import 'alarm_onoff.dart'; // ✅ 추가
import 'components/bottom_nv.dart' as user_nav;
import 'components/bottom_nv.dart' as corp_nav;
import 'letterbox_main_page.dart';
import 'popup/msgbox.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'function/back_act_btn.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart'; // ✅ 추가 필요

class CommunicationHubPage extends StatefulWidget {
  final String userId;
  final String corpId;
  final String currentUserType;
  final bool fromChatExit;

  const CommunicationHubPage({
    super.key,
    required this.userId,
    required this.corpId,
    required this.currentUserType,
    this.fromChatExit = false,
  });

  @override
  State<CommunicationHubPage> createState() => _CommunicationHubPageState();
}

class _CommunicationHubPageState extends State<CommunicationHubPage> {
  int _selectedTabIndex = 0;
  final List<String> _tabLabels = ['알림', '채팅', '쪽지'];
  final PageController _pageController = PageController();
  bool _hasUnreadMessages = false;
  bool _hasUnreadNotis = false;

  @override
  void initState() {
    super.initState();
    _checkUnreadChats();
    _checkUnreadNotis();

    print(
        '📌 전달된 값: userId=${widget.userId}, corpId=${widget.corpId}, type=${widget.currentUserType}');

    if (widget.fromChatExit) {
      _checkUnreadChats();
      _checkUnreadNotis();
    }
  }

  Widget _buildTabItem(String label, int index) {
    final isSelected = _selectedTabIndex == index;
    final showUnreadBadge =
        (index == 1 && _hasUnreadMessages) || (index == 0 && _hasUnreadNotis);

    return Expanded(
      child: InkWell(
        onTap: () {
          if (index == 2) {
            msgbox(
              context,
              '개발자 밤새 일하는 중.. 😥',
              '열심히 만들고 있으니 기다려주세요! 🛠',
              true,
              () {},
            );
            return;
          }
          setState(() => _selectedTabIndex = index);
          _pageController.jumpToPage(index);
        },
        child: Stack(
          children: [
            Container(
              alignment: Alignment.center,
              height: 50.h,
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? Color.fromARGB(255, 0, 0, 0)
                      : const Color(0xFF9D9D9D),
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (showUnreadBadge)
              Positioned(
                top: 8.h,
                right: 8.w,
                child: CircleAvatar(
                  radius: 8,
                  backgroundColor: Colors.red,
                  child: Text(
                    'N',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBarFrame() {
    final tabWidth = MediaQuery.of(context).size.width / _tabLabels.length;
    return SizedBox(
      height: 53.h,
      child: Stack(
        children: [
          Row(
            children: List.generate(
              _tabLabels.length,
              (i) => _buildTabItem(_tabLabels[i], i),
            ),
          ),
          Positioned(
            bottom: 0,
            left: tabWidth * _selectedTabIndex,
            child: Container(
              height: 3.h,
              width: tabWidth,
              color: Color.fromARGB(255, 0, 0, 0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopNavigationBar() {
    final media = MediaQuery.of(context);
    const double baseTopPadding = 12.0;
    final double dynamicTopPadding =
        media.viewPadding.top > baseTopPadding ? media.viewPadding.top : baseTopPadding;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 10, top: dynamicTopPadding, right: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 40.w,
                    child: BackActButton(onPressed: () => Navigator.pop(context)),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    '잇톡',
                    style: TextStyle(
                      fontFamily: 'NotoSansKR',
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.settings, color: Colors.black),
                onPressed: _navigateToAlarmSettings,
              ),
            ],
          ),
        ),
        SizedBox(height: 4.h),
        Container(height: 1, color: Colors.black),
      ],
    );
  }


  Future<void> _checkUnreadNotis() async {
    try {
      // 1. 먼저 알람 설정 확인
      final settingsParam = (widget.userId.isNotEmpty)
          ? 'user_id=${widget.userId}'
          : (widget.corpId.isNotEmpty)
              ? 'corp_id=${widget.corpId}'
              : null;

      if (settingsParam != null) {
        final settingsUrl = Uri.parse(
            "http://15.165.253.125:3000/alarm_settings?$settingsParam");
        final settingsRes = await http.get(settingsUrl);

        if (settingsRes.statusCode == 200) {
          final settingsData = jsonDecode(settingsRes.body);
          if (settingsData['success'] && settingsData['settings'] != null) {
            final notifSetting =
                settingsData['settings']['notification_alarm_enabled'];
            final notificationEnabled = notifSetting is bool
                ? notifSetting
                : (notifSetting == 1 || notifSetting == true);

            if (!notificationEnabled) {
              setState(() {
                _hasUnreadNotis = false;
              });
              return;
            }
          }
        }
      }

      // 2. 읽지 않은 알림 확인
      final notifParam = (widget.userId.isNotEmpty)
          ? 'user_id=${widget.userId}'
          : (widget.corpId.isNotEmpty)
              ? 'corp_id=${widget.corpId}'
              : null;

      if (notifParam != null) {
        final notifUrl =
            Uri.parse("http://15.165.253.125:3000/notifications?$notifParam");
        final notifResponse = await http.get(notifUrl);

        if (notifResponse.statusCode == 200) {
          final notifData = jsonDecode(notifResponse.body);
          if (notifData['success']) {
            final notifications = notifData['notifications'] as List;
            final unreadCount = notifications.where((n) {
              final isRead = n['is_read'];
              return isRead == 0 || isRead == false;
            }).length;

            setState(() {
              _hasUnreadNotis = unreadCount > 0;
            });
          }
        }
      }
    } catch (e) {
      print('[알람 설정 체크 실패] $e');
    }
  }

  Future<void> _checkUnreadChats() async {
    try {
      print('🔍 DEBUG: currentUserType = "${widget.currentUserType}"');
      print('🔍 DEBUG: userId = "${widget.userId}"');
      print('🔍 DEBUG: corpId = "${widget.corpId}"');

      final userId = widget.userId.trim();
      final corpId = widget.corpId.trim();

      // 1. 먼저 채팅 알람 설정 확인
      final settingsParam = (userId.isNotEmpty)
          ? 'user_id=$userId'
          : (corpId.isNotEmpty)
              ? 'corp_id=$corpId'
              : null;

      if (settingsParam != null) {
        final settingsUrl = Uri.parse(
            "http://15.165.253.125:3000/alarm_settings?$settingsParam");
        final settingsRes = await http.get(settingsUrl);

        if (settingsRes.statusCode == 200) {
          final settingsData = jsonDecode(settingsRes.body);
          if (settingsData['success'] && settingsData['settings'] != null) {
            final chatSetting = settingsData['settings']['chat_alarm_enabled'];
            final chatEnabled = chatSetting is bool
                ? chatSetting
                : (chatSetting == 1 || chatSetting == true);

            if (!chatEnabled) {
              setState(() {
                _hasUnreadMessages = false;
              });
              return;
            }
          }
        }
      }

      // 2. 채팅방 목록 및 읽지 않은 메시지 확인
      Uri? url;
      if (widget.currentUserType == 'corp' && corpId.isNotEmpty) {
        url = Uri.parse('http://15.165.253.125:3000/chat_rooms?corpId=$corpId');
      } else if (widget.currentUserType == 'user' && userId.isNotEmpty) {
        url = Uri.parse(
            'http://15.165.253.125:3000/chat_rooms/user?userId=$userId');
      } else {
        print('[오류] currentUserType에 따른 ID가 없습니다.');
        return;
      }

      print('🔍 DEBUG: API URL = $url');

      final res = await http.get(url);
      print('🔍 DEBUG: Response status = ${res.statusCode}');
      print('🔍 DEBUG: Response body = ${res.body}');

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['success']) {
          final chatRooms = (data['chatRooms'] as List? ?? [])
              .where((e) => e is Map<String, dynamic>)
              .toList();

          print('🔍 DEBUG: chatRooms count = ${chatRooms.length}');

          // ✅ 읽지 않은 메시지 수 계산
          final totalUnreadCount =
              chatRooms.fold<int>(0, (int sum, dynamic room) {
            final unreadCount = room['unread_count'];
            final count = unreadCount is int ? unreadCount : 0;
            print('🔍 DEBUG: Room ${room['id']} unread_count = $count');
            return sum + count;
          });

          print('🔍 DEBUG: Total unread count = $totalUnreadCount');

          setState(() {
            _hasUnreadMessages = totalUnreadCount > 0;
          });
        }
      }
    } catch (e) {
      print('[오류] 채팅방 목록 조회 실패: $e');
    }
  }

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return ChatAlarmRedirectPage(
          userId: widget.userId,
          corpId: widget.corpId,
          currentUserType: widget.currentUserType,
          onUnreadChanged: _checkUnreadChats,
          onUnreadNotiChanged: _checkUnreadNotis,
        );
      case 1:
        print(
            'Building ChatMainPage with userId: ${widget.userId}, corpId: ${widget.corpId}, currentUserType: ${widget.currentUserType}');
        return ChatMainPage(
          userId: widget.userId,
          corpId: widget.corpId,
          currentUserType: widget.currentUserType,
          onUnreadChanged: _checkUnreadChats,
        );
      default:
        return const SizedBox();
    }
  }

  // ✅ 알람 설정 페이지로 이동하는 함수
  void _navigateToAlarmSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AlarmOnoff(
          userId: widget.userId,
          corpId: widget.corpId,
          currentUserType: widget.currentUserType,
        ),
      ),
    ).then((_) {
      // 설정 페이지에서 돌아온 후 알림 상태 다시 체크
      _checkUnreadChats();
      _checkUnreadNotis();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildTopNavigationBar(),
          _buildTabBarFrame(),
          Divider(height: 1.h, thickness: 1, color: Color(0xFFE0E0E0)),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                if (index == 2) {
                  msgbox(
                    context,
                    '개발자 밤새 일하는 중.. 😥',
                    '열심히 만들고 있으니 기다려주세요! 🛠',
                    true,
                    () {},
                  );
                  _pageController.jumpToPage(_selectedTabIndex);
                  return;
                } else {
                  setState(() => _selectedTabIndex = index);
                  _checkUnreadChats();
                  _checkUnreadNotis();
                }
              },
              itemCount: _tabLabels.length,
              itemBuilder: (context, index) => _buildPage(index),
            ),
          ),
        ],
      ),
      bottomNavigationBar: widget.currentUserType == 'corp'
          ? corp_nav.BottomNavigationBarWidget(
              selectedMenu: '잇톡',
              currentUserType: 'corp',
            )
          : user_nav.BottomNavigationBarWidget(
              selectedMenu: '잇톡',
              currentUserType: 'user',
            ),
    );
  }
}
