import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/match_card_detail.dart'; // 새 컴포넌트 임포트

class MatchResultUser extends StatelessWidget {
  final List<Map<String, dynamic>> matchResults = [
    {
      'name': '펄어비스',
      'location': '경기도 안양시',
      'profileImage': 'https://via.placeholder.com/92x92',
      'score': 4.9,
    },
    {
      'name': '넥슨코리아',
      'location': '경기도 성남시',
      'profileImage': 'https://via.placeholder.com/92x92',
      'score': 3.7,
    },
    {
      'name': '넷마블',
      'location': '서울특별시 구로구',
      'profileImage': 'https://via.placeholder.com/92x92',
      'score': 2.5,
    },
    {
      'name': '컴투스',
      'location': '서울특별시 금천구',
      'profileImage': 'https://via.placeholder.com/92x92',
      'score': 1.3,
    },
    {
      'name': '카카오게임즈',
      'location': '경기도 성남시',
      'profileImage': 'https://via.placeholder.com/92x92',
      'score': 1.2,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          const TopNavigationBarNomalForm(title: "매칭 결과"),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20.0),
                child: MatchCardDetail(
                  data: matchResults, // 모든 매칭 결과를 전달
                  isRoundedAvatar: true, // 둥근 카드 디자인 사용
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      color: Colors.white,
    );
  }
}
