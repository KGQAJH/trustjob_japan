import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '/components/top_navigation_bar_nomal_form.dart';
import 'noti_page.dart';
import 'letterbox_main_page.dart';
import 'components/bottom_navigation_bar.dart';
import 'chat_detail_page.dart';
import 'popup/msgbox.dart';
import 'package:shared_preferences/shared_preferences.dart';


class ChatMainPage extends StatefulWidget {
  final String? userId;
  final String? corpId;

  const ChatMainPage({super.key, this.userId, this.corpId});

  @override
  State<ChatMainPage> createState() => _ChatMainPageState();
}

class _ChatMainPageState extends State<ChatMainPage> {
  List<Map<String, dynamic>> chatRooms = [];
  String _selectedTab = '채팅';
  bool hasUnreadMessages = false;

  @override
  void initState() {
    super.initState();
    fetchChatRooms();
  }

  Future<void> fetchChatRooms() async {
    String? corpId = widget.corpId;
    String? userId = widget.userId;

    // ✅ 보완: SharedPreferences에서 대체 ID 로드
    if ((corpId == null || corpId.isEmpty) && (userId == null || userId.isEmpty)) {
      final prefs = await SharedPreferences.getInstance();
      corpId = prefs.getString('corpId');
      userId = prefs.getString('userId');
    }

    Uri? url;
    if (userId != null && userId.isNotEmpty) {
      url = Uri.parse('http://43.203.226.194:3000/chat_rooms/user?userId=$userId');
    } else if (corpId != null && corpId.isNotEmpty) {
      url = Uri.parse('http://43.203.226.194:3000/chat_rooms?corpId=$corpId');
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
          hasUnreadMessages = chatRooms.any((room) => (room['unread_count'] ?? 0) > 0);
        });
      } else {
        debugPrint('채팅방 목록 불러오기 실패: ${res.body}');
      }
    } catch (e) {
      debugPrint('오류 발생: $e');
    }
    debugPrint(jsonEncode(chatRooms));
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
          SizedBox(height: 10),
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
    final showUnreadBadge = (label == '채팅' && hasUnreadMessages);

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          children: [
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start, // 👈 상단 정렬
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: isSelected ? const Color(0xFF7851A9) : const Color(0xFF9D9D9D),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (showUnreadBadge)
                    Transform.translate(
                      offset: const Offset(0, -3), // 👈 약간 위로 이동
                      child: Container(
                        margin: const EdgeInsets.only(left: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Text(
                          'N',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9, // 👈 작게
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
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
                fetchChatRooms(); // ✅ 다시 데이터 불러오기
              });
          }),
          _buildTabItem('채팅', _selectedTab, () {
            setState(() => _selectedTab = '채팅');
            fetchChatRooms(); // ✅ 다시 데이터 불러오기
          }),
          _buildTabItem('쪽지함', _selectedTab, () {
            setState(() => _selectedTab = '쪽지함');
            msgbox(
              context,
              '개발자 밤새 일하는 중.. 😥',
              '열심히 만들고 있으니 기다려주세요! 🛠',
              true,
              () {
                setState(() => _selectedTab = '채팅'); // 닫고 채팅탭으로 복귀
              },
            );
          }),
        ],
      ),
    );
  }

  String formatKoreanDate(String input) {
    try {
      final dt = DateTime.parse(input);
      final now = DateTime.now();
      final koreanWeekday = ['월', '화', '수', '목', '금', '토', '일'][dt.weekday - 1];
      final amPm = dt.hour < 12 ? '오전' : '오후';
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final minute = dt.minute.toString().padLeft(2, '0');
      final showYear = dt.year != now.year;
      final yearPart = showYear ? '${dt.year % 100}년 ' : '';
      return '$yearPart${dt.month}월 ${dt.day}일($koreanWeekday) $amPm $hour시 $minute분';
    } catch (_) {
      return input;
    }
  }

  Widget _buildChatList() {
    if (chatRooms.isEmpty) {
      return const Center(child: Text('채팅방이 없습니다.'));
    }

    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: chatRooms.length,
      itemBuilder: (context, index) {
        final room = chatRooms[index];
        final userName = room['user_name'] ?? '';
        final corpName = room['corp_name'] ?? '';
        final isUser = widget.userId != null;
        final displayName = isUser ? corpName : userName;
        final lastMessage = room['last_message'] ?? '채팅방이 개설되었어요! 🎉';
        final rawTimestamp = room['last_time'] ?? room['created_at'];
        final timestamp = formatKoreanDate(rawTimestamp);
        final unreadCount = room['unread_count'] ?? 0;

        return GestureDetector(
          onTap: () {
            final userId = room['user_id'];
            final corpId = room['corp_id'];

            if (userId != null && corpId != null) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatDetailPage(
                    userId: userId.toString(),
                    corpId: corpId.toString(),
                    currentUserType: widget.userId != null ? 'user' : 'corp', // ✅ 로그인 타입에 따라
                  ),
                ),
              );
            }
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: const EdgeInsets.only(bottom: 0, top: 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const CircleAvatar(
                      backgroundColor: Color.fromARGB(255, 120, 81, 169),
                      radius: 20,
                      child: Text(
                        '잡팅',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'NotoSansKR',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  lastMessage,
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 13,
                                    fontFamily: 'NotoSansKR',
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (unreadCount > 0)
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$unreadCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 0),
                          Text(
                            timestamp,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                        ],
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 10),
                const SizedBox(width: double.infinity, child: DashedLine()),
              ],
            ),
          ),
        );
      },
    );
  }
}

class DashedLine extends StatelessWidget {
  final double height;
  final Color color;
  final double dashWidth;
  final double dashSpacing;

  const DashedLine({
    super.key,
    this.height = 1,
    this.color = const Color(0xFFCCCCCC),
    this.dashWidth = 4,
    this.dashSpacing = 4,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _DashedLinePainter(
          color: color,
          dashWidth: dashWidth,
          dashSpacing: dashSpacing,
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  final double dashWidth;
  final double dashSpacing;

  _DashedLinePainter({
    required this.color,
    required this.dashWidth,
    required this.dashSpacing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;

    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dashWidth, 0), paint);
      x += dashWidth + dashSpacing;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}



class FixedBar extends StatelessWidget {
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
