import 'package:flutter/material.dart';
import '/components/top_navigation_bar_nomal_form.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'match_card_corp.dart';
import 'match_card_user.dart';
import 'chat_main_page.dart';
import 'letterbox_main_page.dart';
import 'components/bottom_navigation_bar.dart';
import 'popup/msgbox.dart';
import 'chat_detail_page.dart';

class ChatAlarmRedirectPage extends StatefulWidget {
  final String? userId;
  final String? corpId;
  

  const ChatAlarmRedirectPage({super.key, this.userId, this.corpId});

  @override
  State<ChatAlarmRedirectPage> createState() => _ChatAlarmRedirectPageState();
}

class _ChatAlarmRedirectPageState extends State<ChatAlarmRedirectPage> {
  List<Map<String, dynamic>> alarms = [];
  String? _userId;
  String? _corpId;
  String _selectedTab = '알림'; // 기본 선택값
  bool hasUnreadMessages = false;



  @override
  void initState() {
    super.initState();
    _fetchAlarms();
    _checkUnreadChats();
  }

  Future<void> _checkUnreadChats() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = widget.userId ?? prefs.getString('userId');
    final corpId = widget.corpId ?? prefs.getString('corpId');

    Uri? url;
    if (userId != null && userId.isNotEmpty) {
      url = Uri.parse('http://43.203.226.194:3000/chat_rooms/user?userId=$userId');
    } else if (corpId != null && corpId.isNotEmpty) {
      url = Uri.parse('http://43.203.226.194:3000/chat_rooms?corpId=$corpId');
    }

    if (url == null) return;

    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final List<dynamic> chatRooms = body is List ? body : body['chatRooms'];
        final hasUnread = chatRooms.any((room) => (room['unread_count'] ?? 0) > 0);

        setState(() {
          hasUnreadMessages = hasUnread;
        });
      }
    } catch (e) {
      debugPrint('[채팅 읽음 확인 오류] $e');
    }
  }


  Future<void> _fetchAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = widget.userId ?? prefs.getString('userId');
    final corpId = widget.corpId ?? prefs.getString('corpId');

    setState(() {
      _userId = userId;
      _corpId = corpId;
    });

    final queryParam = userId != null
        ? 'user_id=$userId'
        : corpId != null
            ? 'corp_id=$corpId'
            : null;

    if (queryParam == null) return;

    final url = Uri.parse("http://43.203.226.194:3000/notifications?$queryParam");

    final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);

        if (data['success'] == true && data['notifications'] is List) {
          final List<dynamic> list = data['notifications'];

          setState(() {
            alarms = list.map((e) => {
              'id': e['id'],
              'message': e['message'] ?? '',
              'created_at': e['created_at'] ?? '',
              'senderType': e['sender_type'],
              'senderId': e['sender_id'],
              'linkUrl': e['link_url'],
              'is_read': e['is_read'], // ✔️ UI에서 회색 처리도 가능하게 함
            }).toList();
          });

          // ✅ 알림 전체 읽음 처리 요청 추가
          final readAllUrl = Uri.parse("http://43.203.226.194:3000/notifications/read_all");

          await http.patch(
            readAllUrl,
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'user_id': userId ?? '',
              'corp_id': corpId ?? '',
            }),
          );

        } else {
          debugPrint('❌ 응답 내에 notifications 필드 없음: $data');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('알림을 불러오지 못했습니다.')),
          );
        }
      } else {
        debugPrint('❌ 알림 API 실패: ${res.statusCode} - ${res.body}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('서버 오류로 알림을 가져올 수 없습니다.')),
        );
      }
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
                crossAxisAlignment: CrossAxisAlignment.start,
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
                      offset: const Offset(0, -4),
                      child: Container(
                        margin: const EdgeInsets.only(left: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Text(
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
      return '$yearPart${dt.month}월 ${dt.day}일(${koreanWeekday}) $amPm $hour시 $minute분';
    } catch (_) {
      return input;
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
            title: '알림 페이지',
            onBack: () => Navigator.pop(context),
          ),
          _buildTabBar(),
          const SizedBox(height: 10),
          Flexible(
            child: Align(
              alignment: Alignment.topCenter,
              child: _buildAlarmList(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavigationBarWidget(selectedMenu: '내 정보'),
    );
  }

  Route _createSlideRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0); // 오른쪽에서 들어옴
        const end = Offset.zero;
        const curve = Curves.ease;

        final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        final offsetAnimation = animation.drive(tween);

        return SlideTransition(position: offsetAnimation, child: child);
      },
      transitionDuration: const Duration(milliseconds: 300),
    );
  }

    Widget _buildTabBar() {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          _buildTabItem('알림', _selectedTab, () {
            setState(() => _selectedTab = '알림');
          }),
          _buildTabItem('채팅', _selectedTab, () {
            setState(() => _selectedTab = '채팅');
            Navigator.of(context).push(
              _createSlideRoute(ChatMainPage(
                  userId: widget.userId,
                  corpId: widget.corpId,
                ),
              ),
            ).then((_) {
              if (mounted) {
                _checkUnreadChats();        // ✅ 다시 체크
                _fetchAlarms();             // ✅ 알림도 다시 불러옴
                setState(() => _selectedTab = '알림');
              }
            });
          }),
          _buildTabItem('쪽지함', _selectedTab, () {
            setState(() => _selectedTab = '쪽지함');
            msgbox(
              context,
              '개발자 밤새 일하는 중.. 😥',
              '열심히 만들고 있으니 기다려주세요! 🛠',
              true,
              () {
                setState(() => _selectedTab = '알림'); // 닫고 채팅탭으로 복귀
              },
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAlarmList() {
    if (alarms.isEmpty) {
      return const Center(child: Text('알림이 없습니다.'));
    }

    alarms.sort((a, b) => b['created_at']!.compareTo(a['created_at']!));

    return ListView.builder(
      padding: EdgeInsets.zero, // ← 반드시 추가
      itemCount: alarms.length,
      itemBuilder: (context, index) {
        final alarm = alarms[index];
        return GestureDetector(
          onTap: () async {
            final alarmId = alarm['id'];
            final linkUrl = alarm['linkUrl'] ?? alarm['fallback'];
            final senderId = alarm['senderId'];
            final senderType = alarm['senderType'];

            // ✅ 알림 읽음 처리
            await http.patch(
              Uri.parse("http://43.203.226.194:3000/notifications/$alarmId/read"),
            );

            if (linkUrl != null && linkUrl.toString().contains('/chat_detail')) {
              final uri = Uri.parse(linkUrl);
              final userId = uri.queryParameters['user_id'];
              final corpId = uri.queryParameters['corp_id'];

              if (userId != null && corpId != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatDetailPage(
                      userId: userId,
                      corpId: corpId,
                      currentUserType: _userId != null ? 'user' : 'corp',
                    ),
                  ),
                );
                return; // ✅ 아래 matchCard 이동 막기
              }
            }


            if (linkUrl != null && linkUrl.toString().isNotEmpty) {
              // 예: /chat_detail?corp_id=123&user_id=456 → 이 경로는 무시
              debugPrint('링크 URL 있음, 무시하고 match_card 이동 처리');
            }

            // ✅ 알림을 보낸 대상 유형에 따라 이동
            if (_corpId != null && senderType == 'user') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MatchUserCardFromCorp(
                    userId: senderId,
                    corpId: _corpId!,
                    userData: {},        // 필요시 서버로 불러올 수 있음
                    matchScore: {},
                    allUsers: [],
                    currentIndex: 0,
                    onLike: (_) {},
                    summaryText: '',
                    item: {},
                  ),
                ),
              );
            } else if (_userId != null && senderType == 'corp') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MatchUserCardUnified(
                    item: {'corpId': senderId, 'corpName': ''},
                    userId: _userId!,
                    allCorps: [],
                    currentIndex: 0,
                  ),
                ),
              );
            } else {
              debugPrint('⛔️ 이동 불가: $alarm');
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
                    CircleAvatar(
                      backgroundColor: const Color.fromARGB(255, 237, 195, 29),
                      radius: 20,
                      child: const Text(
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
                            alarm['message'] ?? '',
                            style: TextStyle(
                              color: alarm['is_read'] == 1 ? Colors.grey : Colors.black,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            formatKoreanDate(alarm['created_at'] ?? ''),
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
                const SizedBox(
                  width: double.infinity,
                  child: DashedLine(),
                ),
              ],
            ),
          ),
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
