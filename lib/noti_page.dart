import 'package:flutter/material.dart';
import '/components/top_navigation_bar_nomal_form.dart';
import '/function/back_act_btn.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'match_card_corp.dart';
import 'match_card_user.dart';
import 'chat_main_page.dart';
import 'letterbox_main_page.dart';
import 'components/bottom_navigation_bar.dart';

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


  @override
  void initState() {
    super.initState();
    _loadIdsAndFetch();
  }

  Future<void> _loadIdsAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = widget.userId ?? prefs.getString('userId');
    final corpId = widget.corpId ?? prefs.getString('corpId');

    setState(() {
      _userId = userId;
      _corpId = corpId;
    });

    if (corpId != null && corpId.isNotEmpty) {
      await _fetchCorpAlarms(corpId);
    } else if (userId != null && userId.isNotEmpty) {
      await _fetchUserAlarms(userId);
    }
  }

  Future<void> _fetchCorpAlarms(String corpId) async {
    final url = Uri.parse("http://43.203.226.194:3000/user_alarm/corp?corp_id=$corpId");
    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final List<dynamic> list = data['favorites'] ?? [];
        setState(() {
          alarms = list.map((e) => {
            'name': e['name'] ?? '이름없음',
            'userId': e['user_id']?.toString() ?? '',
            'created_at': e['created_at'] ?? '',
            'message': '${e['name']}님이 회원님의 업체에 호감을 보냈습니다! 💕\n 터치 후 정보를 확인해보세요!'
          }).toList();
        });
      }
    } catch (e) {
      debugPrint('알림 로딩 오류: $e');
    }
  }

  Future<void> _fetchUserAlarms(String userId) async {
    final url = Uri.parse("http://43.203.226.194:3000/corp_alarm/user?user_id=$userId");
    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final List<dynamic> list = data['favorites'] ?? [];
        setState(() {
          alarms = list.map((e) => {
            'name': e['corpName'] ?? '기업명없음',
            'corpId': e['corp_id']?.toString() ?? '',
            'created_at': e['created_at'] ?? '',
            'message': '${e['corpName']} 에서 회원님에게 호감을 보냈습니다! 💕\n터치 후 정보를 확인해보세요!'
          }).toList();
        });
      }
    } catch (e) {
      debugPrint('알림 로딩 오류: $e');
    }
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
            Navigator.of(context)
            .push(_createSlideRoute(const ChatMainPage()))
            .then((_) {
              if (mounted) {
                setState(() => _selectedTab = '알림'); // 복귀 시 "알림"으로 복구
              }
            });;
          }),
          _buildTabItem('쪽지함', _selectedTab, () {
            setState(() => _selectedTab = '쪽지함');
            Navigator.of(context)
            .push(_createSlideRoute(const LetterboxMainPage()))
            .then((_) {
              if (mounted) {
                setState(() => _selectedTab = '알림'); // 복귀 시 "알림"으로 복구
              }
            });;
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
          onTap: () {
            if (_corpId != null && alarm['userId'] != '') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MatchUserCardFromCorp(
                    userId: alarm['userId'],
                    corpId: _corpId!,
                    userData: {},
                    matchScore: {},
                    allUsers: [],
                    currentIndex: 0,
                    onLike: (_) {},
                    summaryText: '',
                    item: {},
                  ),
                ),
              );
            } else if (_userId != null && alarm['corpId'] != '') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MatchUserCardUnified(
                    item: {'corpId': alarm['corpId'], 'corpName': alarm['name']},
                    userId: _userId!,
                    allCorps: [],
                    currentIndex: 0,
                  ),
                ),
              );
            } else {
              debugPrint('⛔️ 누락된 ID로 인해 이동 불가: $alarm');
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
                            style: const TextStyle(
                              color: Colors.black,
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
