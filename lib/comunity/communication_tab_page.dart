import 'dart:convert';
import 'package:flutter/material.dart';
import 'noti_page.dart';
import 'chat_main_page.dart';
import '../services/alarm_onoff.dart'; // ✅ 추가
import '../components/bottom_nv.dart' as user_nav;
import '../components/bottom_nv.dart' as corp_nav;
import '../components/top_navigation_bar_nomal_form_main.dart';
import 'letterbox_main_page.dart';
import '../components/popup/msgbox.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../function/back_act_btn.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart'; // ✅ 추가 필요

class CommunicationHubPage extends StatefulWidget {
  final String userId;
  final String corpId;
  final String currentUserType;
  final bool fromChatExit;
  final bool showBottomNav; // ✅ 바텀 네비게이션바 표시 여부

  const CommunicationHubPage({
    super.key,
    required this.userId,
    required this.corpId,
    required this.currentUserType,
    this.fromChatExit = false,
    this.showBottomNav = true, // ✅ 기본값은 true (기존 동작 유지)
  });

  @override
  State<CommunicationHubPage> createState() => _CommunicationHubPageState();
}

class _CommunicationHubPageState extends State<CommunicationHubPage>
    with SingleTickerProviderStateMixin {
  int _selectedTabIndex = 0;
  final List<String> _tabLabels = ['알림', '채팅', '쪽지'];
  final PageController _pageController = PageController();
  late TabController _tabController;
  bool _hasUnreadMessages = false;
  bool _hasUnreadNotis = false;
  bool _isScrolled = false;
  bool _isTabChanging = false; // 탭 전환 중 플래그

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabLabels.length, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        if (_tabController.index == 2) {
          msgbox(
            context,
            '개발자 밤새 일하는 중.. 😥',
            '열심히 만들고 있으니 기다려주세요! 🛠',
            true,
            () {},
          );
          _tabController.index = _selectedTabIndex;
          return;
        }
        setState(() {
          _selectedTabIndex = _tabController.index;
          _isScrolled = false; // 탭 전환 시 스크롤 상태 리셋
          _isTabChanging = true; // 탭 전환 중 플래그 설정
        });
        _pageController.jumpToPage(_tabController.index);
      } else {
        // 탭 전환 완료 후 플래그 해제
        if (_isTabChanging) {
          setState(() {
            _isTabChanging = false;
            _isScrolled = false; // 탭 전환 완료 후에도 스크롤 상태 리셋
          });
        }
      }
    });

    _checkUnreadChats();
    _checkUnreadNotis();

    print(
        '📌 전달된 값: userId=${widget.userId}, corpId=${widget.corpId}, type=${widget.currentUserType}');

    if (widget.fromChatExit) {
      _checkUnreadChats();
      _checkUnreadNotis();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _pageController.dispose();
    super.dispose();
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
        final settingsUrl =
            Uri.parse("https://api.itlab.io.kr/alarm_settings?$settingsParam");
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
            Uri.parse("https://api.itlab.io.kr/notifications?$notifParam");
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
        final settingsUrl =
            Uri.parse("https://api.itlab.io.kr/alarm_settings?$settingsParam");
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
        url = Uri.parse('https://api.itlab.io.kr/chat_rooms?corpId=$corpId');
      } else if (widget.currentUserType == 'user' && userId.isNotEmpty) {
        url =
            Uri.parse('https://api.itlab.io.kr/chat_rooms/user?userId=$userId');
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
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight = dynamicTopPadding +
        40.h +
        30.h; // dynamicTopPadding + title area + tab area

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 스크롤 컨텐츠
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: navHeight),
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (ScrollNotification notification) {
                      if (_isTabChanging) return false; // 탭 전환 중에는 스크롤 이벤트 무시
                      if (notification is ScrollUpdateNotification) {
                        final bool scrolled = notification.metrics.pixels > 10;
                        if (scrolled != _isScrolled) {
                          setState(() {
                            _isScrolled = scrolled;
                          });
                        }
                      }
                      return false;
                    },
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
                          setState(() {
                            _selectedTabIndex = index;
                            _tabController.index = index;
                            _isScrolled = false; // 탭 변경 시 스크롤 상태 리셋
                            _isTabChanging = true; // 탭 전환 중 플래그 설정
                          });
                          // 탭 전환 완료 후 플래그 해제
                          Future.delayed(Duration(milliseconds: 100), () {
                            if (mounted) {
                              setState(() {
                                _isTabChanging = false;
                                _isScrolled = false; // 탭 전환 완료 후에도 스크롤 상태 리셋
                              });
                            }
                          });
                          _checkUnreadChats();
                          _checkUnreadNotis();
                        }
                      },
                      itemCount: _tabLabels.length,
                      itemBuilder: (context, index) => _buildPage(index),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 그라데이션 오버레이 (스크롤 시에만 표시)
          if (_isScrolled)
            Positioned(
              top: navHeight,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 50.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFEAB349).withOpacity(0.15),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 네비게이션 바 (최상단에 덮어씌우기)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopNavigationBarNomalFormMain(
              title: '잇톡',
              currentUserType: widget.currentUserType,
              tabs: _tabLabels.map((label) => Tab(text: label)).toList(),
              tabController: _tabController,
              onSettings: _navigateToAlarmSettings,
              isScrolled: _isScrolled,
            ),
          ),
        ],
      ),
      bottomNavigationBar: widget.showBottomNav
          ? (widget.currentUserType == 'corp'
              ? corp_nav.BottomNavigationBarWidget(
                  selectedMenu: '잇톡',
                  currentUserType: 'corp',
                )
              : user_nav.BottomNavigationBarWidget(
                  selectedMenu: '잇톡',
                  currentUserType: 'user',
                ))
          : null, // ✅ MainContainer에서 사용 시 바텀바 숨김
    );
  }
}
