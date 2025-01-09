import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/match_card_list.dart';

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
      'score': 4.7,
    },
    {
      'name': '넷마블',
      'location': '서울특별시 구로구',
      'profileImage': 'https://via.placeholder.com/92x92',
      'score': 4.5,
    },
    {
      'name': '컴투스',
      'location': '서울특별시 금천구',
      'profileImage': 'https://via.placeholder.com/92x92',
      'score': 4.3,
    },
    {
      'name': '카카오게임즈',
      'location': '경기도 성남시',
      'profileImage': 'https://via.placeholder.com/92x92',
      'score': 4.2,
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
                child: MatchCardList(
                  title: '',
                  data: matchResults, // 모든 데이터를 전달
                  showMoreButton: false, // "자세히 보기" 버튼 숨기기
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
