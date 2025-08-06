import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '/function/back_act_btn.dart';
import '/components/top_navigation_bar_nomal_form.dart';

class LetterboxMainPage extends StatefulWidget {
  final String? userId;
  final String? corpId;

  const LetterboxMainPage({super.key, this.userId, this.corpId});

  @override
  State<LetterboxMainPage> createState() => _LetterboxMainPageState();
}

class _LetterboxMainPageState extends State<LetterboxMainPage> {
  List<Map<String, dynamic>> chatRooms = [];

  @override
  void initState() {
    super.initState();
    fetchChatRooms();
  }

  Future<void> fetchChatRooms() async {
    final corpId = widget.corpId;
    if (corpId == null || corpId.isEmpty) return;

    final url =
        Uri.parse('https://your-api-server.com/chat_rooms?corpId=$corpId');

    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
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
          Expanded(child: _buildChatList()),
        ],
      ),
    );
  }

  Widget _buildTabBar({required String selectedTab}) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: Center(
              child: Text(
                '알림',
                style: TextStyle(
                  color: selectedTab == '알림'
                      ? Color.fromARGB(255, 0, 0, 0)
                      : const Color(0xFF9D9D9D),
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                Center(
                  child: Text(
                    '대화',
                    style: TextStyle(
                      color: selectedTab == '대화'
                          ? Color.fromARGB(255, 0, 0, 0)
                          : const Color(0xFF9D9D9D),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (selectedTab == '대화')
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
        ],
      ),
    );
  }

  Widget _buildChatList() {
    if (chatRooms.isEmpty) {
      return const Center(child: Text('사용하지 않는 페이지입니다.'));
    }

    return ListView.builder(
      itemCount: chatRooms.length,
      itemBuilder: (context, index) {
        final room = chatRooms[index];
        return ListTile(
          leading: const CircleAvatar(backgroundColor: Color(0xFF9D9D9D)),
          title: Text(
            room['last_message'] ?? '대화 없음',
            style: const TextStyle(fontSize: 12),
          ),
          subtitle: Text(
            '유저 ID: ${room['user_id']}\n최근: ${room['last_time'] ?? ''}',
            style: const TextStyle(fontSize: 10, color: Color(0xFF9D9D9D)),
          ),
          onTap: () {
            Navigator.pushNamed(
              context,
              '/chat_detail',
              arguments: {
                'roomId': room['id'],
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
