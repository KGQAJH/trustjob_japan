import 'package:flutter/material.dart';
import '/function/back_act_btn.dart';
import '/components/top_navigation_bar_nomal_form.dart';

class ChatDetailPage extends StatelessWidget {
  const ChatDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          TopNavigationBarNomalForm(
            title: '철가방도둑',
            onBack: () => Navigator.pop(context),
          ),
          _buildTabBar(selectedTab: '대화'),
          Expanded(child: _buildMessageView()),
          _buildInputBar(),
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

  Widget _buildMessageView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(backgroundColor: Color(0xFF9D9D9D)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('철가방도둑', style: TextStyle(fontWeight: FontWeight.w700)),
                  const Text('안녕하세요~ 차주 월요일에 출근 가능하실까요?'),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: const [
                      Text(
                        '읽음',
                        style: TextStyle(
                          fontSize: 8,
                          color: Color(0xFF9D9D9D),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 4),
                      Text(
                        '오후 9:10',
                        style: TextStyle(
                          fontSize: 8,
                          color: Color(0xFF9D9D9D),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInputBar() {
    return Container(
      color: const Color(0xFF2F2043),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.add, color: Colors.white),
          const SizedBox(width: 12),
          const Icon(Icons.photo, color: Colors.white),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5),
              ),
              child: const TextField(
                decoration: InputDecoration(border: InputBorder.none),
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () {},
            child: const Text(
              '보내기',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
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
