import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '/components/top_navigation_bar_nomal_form_main.dart';
import 'noti_page.dart';
import 'letterbox_main_page.dart';
import '../components/bottom_nv.dart';
import 'chat_detail_page.dart';
import '../components/popup/msgbox.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart'; // ✅ 추가 필요
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class ChatMainPage extends StatefulWidget {
  final String? userId;
  final String? corpId;
  final String currentUserType; // 'user' or 'corp'
  final VoidCallback? onUnreadChanged; // ✅ 추가
  final VoidCallback? onChatRead; // ✅ 채팅 읽음 콜백 (바텀 네비 빨간점 제거용)

  const ChatMainPage({
    super.key,
    this.userId,
    this.corpId,
    required this.currentUserType,
    this.onUnreadChanged, // ✅ 추가
    this.onChatRead, // ✅ 채팅 읽음 콜백
  });

  @override
  State<ChatMainPage> createState() => _ChatMainPageState();
}

class _ChatMainPageState extends State<ChatMainPage> {
  List<Map<String, dynamic>> chatRooms = [];
  String _selectedTab = '\uCC44\uD305';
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
      url = Uri.parse('${AppConfig.apiBaseUrl}/chat_rooms/user?userId=$userId');
    } else if (corpId != null && corpId.isNotEmpty) {
      url = Uri.parse('${AppConfig.apiBaseUrl}/chat_rooms?corpId=$corpId');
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
    // ✅ Scaffold 제거 - PageView 내부에서 사용되므로 직접 위젯 반환
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // ✅ 탭과 내용 사이 점선
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: const DashedLine(),
          ),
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
    final showUnreadBadge = (label == '\uCC44\uD305' && hasUnreadMessages);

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
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (showUnreadBadge)
                    Transform.translate(
                      offset: const Offset(0, -3), // 👈 약간 위로 이동
                      child: Container(
                        margin: EdgeInsets.only(left: 4.w),
                        padding: EdgeInsets.symmetric(
                            horizontal: 4.w, vertical: 1.h),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          'N',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9.sp, // 👈 작게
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
      // UTC 시간으로 파싱 후 KST(UTC+9)로 변환
      final utcTime = DateTime.parse(input);
      final dt = utcTime.add(const Duration(hours: 9));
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
            debugPrint('💬💬💬 [채팅 터치] index: $index, room: ${room['user_name'] ?? room['corp_name']}'); // ✅ 터치 로그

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
                // ✅ 채팅방 읽음 처리 콜백 호출 (바텀 네비 빨간점 제거)
                widget.onChatRead?.call();
              });
            }
          },
          child: Container(
            width: double.infinity,
            margin: EdgeInsets.symmetric(horizontal: 12.w, vertical: 2.h),
            padding: EdgeInsets.symmetric(vertical: 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      backgroundColor: Color.fromARGB(255, 234, 179, 73),
                      radius: 20.r,
                      child: Text(
                        '\uCC44\uD305',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'NotoSansKR',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(width: 15.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: TextStyle(
                              color:
                                  unreadCount > 0 ? Colors.black : Colors.grey,
                              fontSize: 14.sp,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  lastMessage,
                                  style: TextStyle(
                                    color: unreadCount > 0
                                        ? Colors.black
                                        : Colors.grey,
                                    fontSize: 13.sp,
                                    fontFamily: 'NotoSansKR',
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (unreadCount > 0)
                                Container(
                                  margin: EdgeInsets.only(left: 6.w),
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 6.w, vertical: 2.h),
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(10.r),
                                  ),
                                  child: Text(
                                    '$unreadCount',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            timestamp,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color:
                                  unreadCount > 0 ? Colors.black : Colors.grey,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                        ],
                      ),
                    )
                  ],
                ),
                SizedBox(height: 10.h),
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
