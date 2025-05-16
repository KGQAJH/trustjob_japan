import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '/function/back_act_btn.dart';
import '/components/top_navigation_bar_nomal_form.dart';
import 'noti_page.dart';
import 'letterbox_main_page.dart';
import 'components/bottom_navigation_bar.dart';

class ChatMainPage extends StatefulWidget {
  final String? userId;
  final String? corpId;

  const ChatMainPage({super.key, this.userId, this.corpId});

  @override
  State<ChatMainPage> createState() => _ChatMainPageState();
}

class _ChatMainPageState extends State<ChatMainPage> {
  List<Map<String, dynamic>> chatRooms = [];
  String _selectedTab = '채팅'; // 기본 선택값

  @override
  void initState() {
    super.initState();
    fetchChatRooms();
  }

  Future<void> fetchChatRooms() async {
    String? corpId = widget.corpId;
    String? userId = widget.userId;

    Uri? url;
    if (corpId != null && corpId.isNotEmpty) {
      url = Uri.parse('http://43.203.226.194:3000/chat_rooms?corpId=$corpId');
    } else if (userId != null && userId.isNotEmpty) {
      url = Uri.parse('http://43.203.226.194:3000/chat_rooms/user?userId=$userId');
    } else {
      debugPrint('corpId와 userId 모두 없음.');
      return;
    }

    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final List<dynamic> data = body is List ? body : body['chatRooms'];
        setState(() {
          chatRooms = data.map((e) => Map<String, dynamic>.from(e)).toList();
        });
      } else {
        debugPrint('채팅방 목록 불러오기 실패: ${res.body}');
      }
    } catch (e) {
      debugPrint('오류 발생: $e');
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
            title: '잡 챗',
            onBack: () => Navigator.pop(context),
          ),
          _buildTabBar(),
          Expanded(child: _buildChatList()),
        ],
      ),
      bottomNavigationBar: const BottomNavigationBarWidget(selectedMenu: '잡챗'),
    );
  }

  Route _createSlideRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.ease;
        final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        final offsetAnimation = animation.drive(tween);
        return SlideTransition(position: offsetAnimation, child: child);
      },
      transitionDuration: const Duration(milliseconds: 300),
    );
  }

  Widget _buildTabItem(String label, String selectedTab, VoidCallback onTap) {
    final isSelected = selectedTab == label;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          children: [
            Center(
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected ? const Color(0xFF7851A9) : const Color(0xFF9D9D9D),
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (isSelected)
              const Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Divider(
                  color: Color(0xFF7851A9),
                  thickness: 2,
                  height: 0,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          _buildTabItem('알림', _selectedTab, () {
            setState(() => _selectedTab = '알림');
            Navigator.of(context)
              .push(_createSlideRoute(const ChatAlarmRedirectPage()))
              .then((_) {
                if (mounted) setState(() => _selectedTab = '채팅');
              });
          }),
          _buildTabItem('채팅', _selectedTab, () {
            setState(() => _selectedTab = '채팅');
            Navigator.of(context)
              .push(_createSlideRoute(ChatMainPage(userId: widget.userId, corpId: widget.corpId)))
              .then((_) {
                if (mounted) setState(() => _selectedTab = '채팅');
              });
          }),
          _buildTabItem('쪽지함', _selectedTab, () {
            setState(() => _selectedTab = '쪽지함');
            Navigator.of(context)
              .push(_createSlideRoute(const LetterboxMainPage()))
              .then((_) {
                if (mounted) setState(() => _selectedTab = '채팅');
              });
          }),
        ],
      ),
    );
  }

  Widget _buildChatList() {
    if (chatRooms.isEmpty) {
      return const Center(child: Text('채팅방이 없습니다.'));
    }

    return ListView.builder(
      itemCount: chatRooms.length,
      itemBuilder: (context, index) {
        final room = chatRooms[index];
        return ListTile(
          leading: const CircleAvatar(backgroundColor: Color(0xFF9D9D9D)),
          title: Text(
            room['corp_name'] ?? room['last_message'] ?? '대화 없음',
            style: const TextStyle(fontSize: 12),
          ),
          subtitle: Text(
            'ID: ${room['user_id'] ?? room['corp_id']}\n최근: ${room['last_time'] ?? room['created_at'] ?? ''}',
            style: const TextStyle(fontSize: 10, color: Color(0xFF9D9D9D)),
          ),
          onTap: () {
            Navigator.pushNamed(
              context,
              '/chat_detail',
              arguments: {
                'roomId': room['room_id'] ?? room['id'],
                'userId': room['user_id'],
              },
            );
          },
        );
      },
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
