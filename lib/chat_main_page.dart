import 'package:flutter/material.dart';
import '/function/back_act_btn.dart';
import '/components/top_navigation_bar_nomal_form.dart';

class ChatMainPage extends StatelessWidget {
  const ChatMainPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          TopNavigationBarNomalForm(
            title: '잡CHAT',
            onBack: () => Navigator.pop(context),
          ),
          _buildTabBar(selectedTab: '대화'),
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
                      ? const Color(0xFF7851A9)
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
                          ? const Color(0xFF7851A9)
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
                      color: Color(0xFF7851A9),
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
    return ListView(
      children: const [
        ListTile(
          leading: CircleAvatar(backgroundColor: Color(0xFF9D9D9D)),
          title: Text(
            '안녕하세요~ 다음주 월요일에 출근 가능하실까요?',
            style: TextStyle(fontSize: 12),
          ),
          subtitle: Text(
            '[철가방도둑] 업체에서 메세지를 보냈습니다.',
            style: TextStyle(fontSize: 10, color: Color(0xFF9D9D9D)),
          ),
        ),
      ],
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
