import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/bottom_navigation_bar_corp.dart';

class MyInfoPage extends StatelessWidget {
  final String corpId;
  final String corpName;
  final String profileImageUrl;
  final int coin;
  final String currentUserType;

  const MyInfoPage({
    super.key,
    required this.corpId,
    required this.corpName,
    required this.profileImageUrl,
    required this.coin,
    required this.currentUserType,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          TopNavigationBarNomalForm(
            title: '내 정보',
            onBack: () => Navigator.pop(context),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFE0E0E0)),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 30),
                  _profileInfoBox(userName: '백두팔', companyName: '백두산김치찌개'),
                  const SizedBox(height: 16),
                  _profileStatsBox(viewCount: 99931, likeCount: 6531),
                  const SizedBox(height: 16),
                  _coinStatusBox(coin: coin),
                  const SizedBox(height: 24),
                  _buildMenuItem(Icons.edit, '프로필 수정', '내 프로필을 자유롭게 수정할 수 있어요!'),
                  buildDivider(),
                  _buildMenuItem(Icons.business, '내 업체', '모든 근태관리를 처리할 수 있어요!'),
                  buildDivider(),
                  _buildMenuItem(Icons.campaign, '공지사항/이벤트 안내', '공지사항과 이벤트들을 한 눈에 보기!'),
                  buildDivider(),
                  _buildMenuItem(Icons.settings, '설정', '설정을 내 입맛대로 변경할 수 있어요!'),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavigationBarWidget(selectedMenu: '내 정보'),
    );
  }

  Widget buildDivider() {
    return const Divider(
      thickness: 0.5,
      height: 1,
      color: Color(0xFFE0E0E0),
      indent: 20,
      endIndent: 20,
    );
  }

  Widget _coinStatusBox({required int coin}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 10,
            offset: Offset(0, 0),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            '잔여 코인 수량',
            style: TextStyle(
              color: Color(0xFF9D9D9D),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          Row(
            children: [
              Text(
                '${coin.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}개',
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '+',
                style: TextStyle(
                  color: Color(0xFF7851A9),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _profileStatsBox({required int viewCount, required int likeCount}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 30),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Column(
            children: [
              const Text('내 프로필 조회',
                  style: TextStyle(
                    color: Color(0xFF9D9D9D),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  )),
              Text('$viewCount회',
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  )),
            ],
          ),
          Column(
            children: [
              const Text('내가 받은 좋아요',
                  style: TextStyle(
                    color: Color(0xFF9D9D9D),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  )),
              Text('$likeCount개',
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  )),
            ],
          ),
        ],
      ),
    );
  }

  Widget _profileInfoBox({required String userName, required String companyName}) {
    return Column(
      children: [
        const CircleAvatar(
          radius: 46,
          backgroundColor: Color(0xFFC2C2C2),
          child: Icon(Icons.person, size: 48, color: Colors.white),
        ),
        const SizedBox(height: 12),
        Text(
          companyName,
          style: const TextStyle(
            color: Color(0xFF9D9D9D),
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          userName,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildMenuItem(IconData icon, String title, String subtitle) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Color(0xFFC2C2C2),
              shape: BoxShape.rectangle,
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF9D9D9D),
                  ),
                ),
              ],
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
