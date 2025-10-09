import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '/components/top_navigation_bar_nomal_form_main.dart';
import 'noti_page.dart';
import 'letterbox_main_page.dart';
import 'components/bottom_nv.dart';
import 'chat_detail_page.dart';
import 'popup/msgbox.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatMainPage extends StatefulWidget {
  final String? userId;
  final String? corpId;
  final String currentUserType; // 'user' or 'corp'
  final VoidCallback? onUnreadChanged; // ✅ 추가

  const ChatMainPage({
    super.key,
    this.userId,
    this.corpId,
    required this.currentUserType,
    this.onUnreadChanged, // ✅ 추가
  });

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

    if ((corpId == null || corpId.isEmpty) &&
        (userId == null || userId.isEmpty)) {
      final prefs = await SharedPreferences.getInstance();
      corpId = prefs.getString('corpId');
      userId = prefs.getString('userId');
    }

    Uri? url;
    if (userId != null && userId.isNotEmpty) {
      url = Uri.parse(
          'http://15.165.253.125:3000/chat_rooms/user?userId=$userId');
    } else if (corpId != null && corpId.isNotEmpty) {
      url = Uri.parse('http://15.165.253.125:3000/chat_rooms?corpId=$corpId');
    } else {
      debugPrint('corpId와 userId 모두 없음.');
      return;
    }

    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final List<Map<String, dynamic>> data =
            (body is Map && body['chatRooms'] is List)
                ? List<Map<String, dynamic>>.from(
                    body['chatRooms'].where((e) => e is Map))
                : [];

        setState(() {
          chatRooms = data;
          hasUnreadMessages =
              chatRooms.any((room) => (room['unread_count'] ?? 0) > 0);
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
          SizedBox(height: 10),
          Expanded(child: _buildChatList()),
        ],
      ),
    );
  }

  Route _createSlideRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.ease;
        final tween =
            Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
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
                      color: isSelected
                          ? Color.fromARGB(255, 0, 0, 0)
                          : const Color(0xFF9D9D9D),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (showUnreadBadge)
                    Transform.translate(
                      offset: const Offset(0, -3), // 👈 약간 위로 이동
                      child: Container(
                        margin: const EdgeInsets.only(left: 4),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1),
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
                  color: Color.fromARGB(255, 0, 0, 0),
                  thickness: 2,
                  height: 0,
                ),
              ),
          ],
        ),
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
        final isUser = widget.currentUserType == 'user';
        final displayName = isUser ? corpName : userName;
        final lastMessage = room['last_message'] ?? '채팅방이 개설되었어요! 🎉';
        final rawTimestamp = room['last_time'] ?? room['created_at'];
        final timestamp = formatKoreanDate(rawTimestamp);
        final unreadCount = room['unread_count'] ?? 0;

        return InkWell(
          // GestureDetector 대신 InkWell 사용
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
                    currentUserType: widget.currentUserType,
                  ),
                ),
              ).then((_) {
                fetchChatRooms();
                widget.onUnreadChanged?.call();
              });
            }
          },
          child: Container(
            width: double.infinity, // 전체 너비 사용
            margin: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 8), // vertical 증가
            padding: const EdgeInsets.symmetric(
                vertical: 12, horizontal: 0), // 적절한 패딩 추가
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
                        '잇팅',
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
                          const SizedBox(height: 4), // 간격 추가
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
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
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
                          const SizedBox(height: 4), // 간격 추가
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
                const SizedBox(height: 12), // 아래 간격 증가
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
