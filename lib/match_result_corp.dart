import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/match_card_detail.dart'; // 수정된 컴포넌트 사용

class MatchResultCorp extends StatelessWidget {
  final List<Map<String, dynamic>> matchResults = [
    {
      'name': '홍길동',
      'location': '서울특별시 마포구',
      'score': 4.8,
    },
    {
      'name': '제임스',
      'location': '부산광역시 해운대구',
      'score': 3.9,
    },
    {
      'name': '아이린',
      'location': '대구광역시 중구',
      'score': 2.7,
    },
    {
      'name': '수지',
      'location': '경기도 성남시',
      'score': 1.9,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          const TopNavigationBarNomalForm(title: "추천 지원자 결과"),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20.0),
                child: MatchCardDetail(
                  data: matchResults, // 매칭 결과 데이터
                  isRoundedAvatar: false, // 프로필 사진 네모 설정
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
