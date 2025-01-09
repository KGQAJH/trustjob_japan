import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'components/top_navigation_bar.dart';
import 'components/bottom_navigation_bar.dart';
import 'components/big_ads.dart';
import 'components/match_card_list.dart';
import 'components/premium_ads.dart';

class HomeScreenDataUser extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    // 샘플 매칭 데이터
    final List<Map<String, dynamic>> matchingResults = [
      {
        'name': '펄어비스',
        'location': '경기도 안양시',
        'profileImage': 'https://via.placeholder.com/92x92',
        'score': 4.1,
      },
      {
        'name': '넥슨코리아',
        'location': '경기도 성남시',
        'profileImage': 'https://via.placeholder.com/92x92',
        'score': 3.2,
      },
      {
        'name': '넷마블',
        'location': '서울특별시 구로구',
        'profileImage': 'https://via.placeholder.com/92x92',
        'score': 1.3,
      },
      {
        'name': 'NC소프트',
        'location': '경기도 성남시',
        'profileImage': 'https://via.placeholder.com/92x92',
        'score': 0.4,
      },
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          SizedBox(height: screenHeight * 0.05),
          PreferredSize(
            preferredSize: Size.fromHeight(screenHeight * 0.15),
            child: TopNavigationBar(),
          ),
          Expanded(
            child: ListView(
              children: [
                SizedBox(height: 20), // TopNavigationBar 아래 간격
                AdSlider(), // 광고 슬라이더
                Container(
                  width: screenWidth,
                  color: Colors.white,
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: screenHeight * 0.02),
                        child: MatchCardList(
                          title: '매칭 결과',
                          data: matchingResults.take(3).toList(), // 최대 3개
                          showMoreButton: true, // 더보기 버튼 활성화
                          onMorePressed: () {
                            print('더보기 버튼 클릭됨');
                          },
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.01),
                      Container(
                        color: const Color(0xFFF2F2F2), // 배경색 설정
                        child: PremiumAds(
                          screenWidth: screenWidth,
                          screenHeight: screenHeight,
                        ),
                      ),
                      buildInfoSection(screenWidth, screenHeight),
                    ],
                  ),
                ),
              ],
            ),
          ),
          BottomNavigationBarWidget(),
        ],
      ),
    );
  }

  Widget buildInfoSection(double screenWidth, double screenHeight) {
    return Container(
      width: screenWidth,
      padding: EdgeInsets.symmetric(
        horizontal: screenWidth * 0.03,
        vertical: screenHeight * 0.03,
      ),
      color: const Color(0xFFF3F3F3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildInfoRow(
            ['사업자정보확인', '이용약관', '전자금융거래이용약관', '소비자분쟁해결기준'],
            screenWidth,
          ),
          SizedBox(height: screenHeight * 0.01),
          buildInfoRow(
            ['개인정보처리방침', '점수운영정책', '데이터제공정책'],
            screenWidth,
            isBoldFirst: true,
          ),
          SizedBox(height: screenHeight * 0.01),
          buildInfoRow(['TRUST JOB(유)'], screenWidth, isBoldFirst: true),
          SizedBox(height: screenHeight * 0.01),
          buildInfoRow(
            ['대표이사 조관제', '사업자등록번호 000-00-00000'],
            screenWidth,
          ),
          SizedBox(height: screenHeight * 0.01),
          buildInfoRow(
            ['이메일 : help@trustjob.co.kr', 'Fax : 00-0000-0000(대표)'],
            screenWidth,
          ),
        ],
      ),
    );
  }

  Widget buildInfoRow(List<String> texts, double screenWidth,
      {bool isBoldFirst = false}) {
    return Row(
      children: texts.asMap().entries.map((entry) {
        int index = entry.key;
        String text = entry.value;
        return Padding(
          padding: EdgeInsets.only(right: screenWidth * 0.03),
          child: Text(
            text,
            style: TextStyle(
              color: const Color(0xFF9D9D9D),
              fontSize: screenWidth * 0.029,
              fontFamily: 'NotoSansKR-Regular',
              fontWeight: (isBoldFirst && index == 0)
                  ? FontWeight.w700
                  : FontWeight.w400,
            ),
          ),
        );
      }).toList(),
    );
  }
}
