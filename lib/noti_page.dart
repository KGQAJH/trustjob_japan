import 'package:flutter/material.dart';
import '/components/top_navigation_bar_nomal_form.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'match_card_corp.dart';
import 'match_card_user.dart';
import 'chat_main_page.dart';
import 'letterbox_main_page.dart';
import 'components/bottom_nv.dart';
import 'popup/msgbox.dart';
import 'chat_detail_page.dart';

class ChatAlarmRedirectPage extends StatefulWidget {
  final String? userId;
  final String? corpId;
  final String currentUserType;
  final Function(int)? onTabChange;
  final VoidCallback? onUnreadChanged;
  final VoidCallback? onUnreadNotiChanged;

  const ChatAlarmRedirectPage({
    super.key,
    this.userId,
    this.corpId,
    required this.currentUserType,
    this.onTabChange,
    this.onUnreadChanged, // ✅ 추가
    this.onUnreadNotiChanged, // ✅ 추가
  });

  @override
  State<ChatAlarmRedirectPage> createState() => _ChatAlarmRedirectPageState();
}

class _ChatAlarmRedirectPageState extends State<ChatAlarmRedirectPage> {
  List<Map<String, dynamic>> alarms = [];
  String? _userId;
  String? _corpId;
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
      url = Uri.parse(
          'http://15.165.253.125:3000/chat_rooms/user?userId=$userId');
    } else if (corpId != null && corpId.isNotEmpty) {
      url = Uri.parse('http://15.165.253.125:3000/chat_rooms?corpId=$corpId');
    }

    if (url == null) return;

    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);

        // ✅ chatRooms 배열만 추출 + 타입 체크
        final chatRooms = (body is Map && body['chatRooms'] is List)
            ? List<Map<String, dynamic>>.from(
                body['chatRooms'].where((e) => e is Map))
            : <Map<String, dynamic>>[];

        // ✅ 안전하게 unread_count 확인
        final hasUnread = chatRooms.any(
          (room) => (room['unread_count'] ?? 0) > 0,
        );

        setState(() {
          hasUnreadMessages = hasUnread;
        });
      } else {
        debugPrint('[채팅방 응답 실패] ${res.statusCode} - ${res.body}');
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

    final queryParam = (userId != null && userId.isNotEmpty)
        ? 'user_id=$userId'
        : (corpId != null && corpId.isNotEmpty)
            ? 'corp_id=$corpId'
            : null;

    if (queryParam == null) return;

    final url =
        Uri.parse("http://15.165.253.125:3000/notifications?$queryParam");

    final res = await http.get(url);
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);

      if (data['success'] == true && data['notifications'] is List) {
        final List<dynamic> list = data['notifications'];

        setState(() {
          alarms = list
              .map((e) => {
                    'id': e['id'],
                    'message': e['message'] ?? '',
                    'created_at': e['created_at'] ?? '',
                    'senderType': e['sender_type'],
                    'senderId': e['sender_id'],
                    'linkUrl': e['link_url'],
                    'is_read': e['is_read'], // ✔️ UI에서 회색 처리도 가능하게 함
                  })
              .toList();
        });

        // ✅ 알림 전체 읽음 처리 요청 추가
        final readAllUrl =
            Uri.parse("http://15.165.253.125:3000/notifications/read_all");

        final readAllBody = (userId != null && userId.isNotEmpty)
            ? {'user_id': int.tryParse(userId) ?? userId}
            : (corpId != null && corpId.isNotEmpty)
                ? {'corp_id': int.tryParse(corpId) ?? corpId}
                : {};

        final patchRes = await http.patch(
          readAllUrl,
          headers: {'Content-Type': 'application/json'},
          body: json.encode(readAllBody),
        );
        print(
            '[readAll trigger] result: ${patchRes.statusCode} ${patchRes.body}');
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
          SizedBox(height: 10),
          Flexible(
            child: Align(
              alignment: Alignment.topCenter,
              child: _buildAlarmList(),
            ),
          ),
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
              Uri.parse(
                  "http://15.165.253.125:3000/notifications/$alarmId/read"),
            );

            if (linkUrl != null &&
                linkUrl.toString().contains('/chat_detail')) {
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
                      currentUserType: widget.currentUserType,
                    ),
                  ),
                ).then((_) {
                  _checkUnreadChats(); // 자기 레드닷 갱신
                  widget.onUnreadChanged?.call(); // ✅ 상위 탭바 레드닷 갱신 요청
                  widget.onUnreadNotiChanged?.call(); // ✅ 알림 레드닷 갱신 요청
                });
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
                    userData: {}, // 필요시 서버로 불러올 수 있음
                    matchScore: {},
                    allUsers: [],
                    currentIndex: 0,
                    onLike: (_) {},
                    summaryText: '',
                    item: {}, adType: '', viewerId: '',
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
                    adType: '',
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
                            alarm['message'] ?? '',
                            style: TextStyle(
                              color: alarm['is_read'] == 1
                                  ? Colors.grey
                                  : Colors.black,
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
