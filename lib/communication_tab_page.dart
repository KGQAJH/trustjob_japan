import 'dart:convert';
import 'package:flutter/material.dart';
import 'noti_page.dart';
import 'chat_main_page.dart';
import 'components/bottom_nv.dart' as user_nav;
import 'components/bottom_nv.dart' as corp_nav;
import 'letterbox_main_page.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'popup/msgbox.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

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
  bool _hasUnreadNotis = false; // ✅ 알림 레드닷 상태

  @override
  void initState() {
    super.initState();
    _checkUnreadChats();
    _checkUnreadNotis(); // ✅ 알림 체크 추가

    print(
        '📌 전달된 값: userId=${widget.userId}, corpId=${widget.corpId}, type=${widget.currentUserType}');
    // ✅ 퇴장 후 진입 시 알림/채팅 재조회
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
              height: 50,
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
              const Positioned(
                top: 8,
                right: 8,
                child: CircleAvatar(
                  radius: 8,
                  backgroundColor: Colors.red,
                  child: Text(
                    'N',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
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
      height: 53,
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
              height: 3,
              width: tabWidth,
              color: Color.fromARGB(255, 0, 0, 0),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _checkUnreadNotis() async {
    final queryParam = (widget.userId.isNotEmpty)
        ? 'user_id=${widget.userId}'
        : (widget.corpId.isNotEmpty)
            ? 'corp_id=${widget.corpId}'
            : null;

    if (queryParam == null) return;

    final url =
        Uri.parse("http://15.165.253.125:3000/notifications?$queryParam");

    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final notis = (data['notifications'] is List)
            ? data['notifications']
                .where((e) => e is Map && (e['is_read'] ?? 0) == 0)
                .toList()
            : [];

        setState(() {
          _hasUnreadNotis = notis.isNotEmpty;
        });
      }
    } catch (e) {
      debugPrint('[알림 조회 실패] $e');
    }
  }

  Future<void> _checkUnreadChats() async {
    final userId = widget.userId.trim();
    final corpId = widget.corpId.trim();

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

    try {
      final res = await http.get(url);
      final data = jsonDecode(res.body);

      final chatRooms = (data is Map && data['chatRooms'] is List)
          ? (data['chatRooms'] as List)
              .where((e) => e is Map<String, dynamic>)
              .toList()
          : [];

      final hasUnread = chatRooms.any(
        (room) => (room['unread_count'] ?? 0) > 0,
      );

      setState(() {
        _hasUnreadMessages = hasUnread;
      });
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          TopNavigationBarNomalForm(
            title: '잡톡',
            onBack: () => Navigator.pop(context),
          ),
          _buildTabBarFrame(),
          const Divider(height: 1, thickness: 1, color: Color(0xFFE0E0E0)),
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
              selectedMenu: '잡톡',
              currentUserType: 'corp',
            )
          : user_nav.BottomNavigationBarWidget(
              selectedMenu: '잡톡',
              currentUserType: 'user',
            ),
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
