import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'components/top_navigation_bar.dart';
import 'components/bottom_navigation_bar.dart';
import 'components/big_ads.dart';
import 'components/match_card_list.dart'; // 매칭 결과 컴포넌트
import 'components/premium_ads.dart'; // 프리미엄 광고 위젯 파일을 임포트

class HomeScreenDataCorp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    // 샘플 매칭 데이터
    final List<Map<String, dynamic>> matchingResults = [
      {
        'name': '마동석',
        'location': '경기도 안양시',
        'profileImage': 'https://via.placeholder.com/92x92',
        'score': 4.1,
      },
      {
        'name': '장덕철',
        'location': '경기도 성남시',
        'profileImage': 'https://via.placeholder.com/92x92',
        'score': 3.2,
      },
      {
        'name': '네이마르',
        'location': '서울특별시 구로구',
        'profileImage': 'https://via.placeholder.com/92x92',
        'score': 1.3,
      },
      {
        'name': '아이유',
        'location': '경기도 성남시',
        'profileImage': 'https://via.placeholder.com/92x92',
        'score': 1.4,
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
                SizedBox(height: 20), // TopNavigationBar 아래 20px 간격
                AdSlider(), // 광고 슬라이더 배치 (스크롤 영역 내에 포함)
                Container(
                  width: screenWidth,
                  color: Colors.white,
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: screenHeight * 0.02,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Padding(
                                  padding: EdgeInsets.only(
                                    left: screenWidth * 0.05,
                                  ),
                                  child: Text(
                                    '자유게시판 BEST!',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontSize: screenWidth * 0.035,
                                      fontFamily: 'NotoSansKR-Bold',
                                      fontWeight: FontWeight.w700,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    SvgPicture.asset(
                                      'assets/icon_img/community_like.svg',
                                      width: screenWidth * 0.04,
                                      height: screenWidth * 0.04,
                                    ),
                                    SizedBox(width: screenWidth * 0.01),
                                    Text(
                                      '100',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: screenWidth * 0.03,
                                        fontFamily: 'NotoSansKR-Regular',
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                    SizedBox(width: screenWidth * 0.05),
                                  ],
                                ),
                              ],
                            ),
                            SizedBox(height: screenHeight * 0.01),
                            Padding(
                              padding: EdgeInsets.only(
                                left: screenWidth * 0.05,
                              ),
                              child: Text(
                                '어제 오전 8시에 1호선 1번쪽에 계신...',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: screenWidth * 0.03,
                                  fontFamily: 'NotoSansKR-Regular',
                                  fontWeight: FontWeight.w400,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // TabMenu를 MatchCardList로 대체
                      MatchCardList(
                        title: '매칭 결과',
                        data: matchingResults,
                        onMorePressed: () {
                          print('더보기 버튼 클릭됨');
                        },
                      ),
                      SizedBox(
                        height: screenHeight * 0.01,
                      ), // 탭 메뉴와 프리미엄 광고 사이 간격
                      Container(
                        color: Color(0xFFF2F2F2), // 배경색을 #F2F2F2로 설정
                        child: PremiumAds(
                          screenWidth: screenWidth,
                          screenHeight: screenHeight,
                        ), // 프리미엄 광고 위젯 호출
                      ),
                      buildInfoSection(
                        screenWidth,
                        screenHeight,
                      ), // 하단 정보 섹션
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
      color: Color(0xFFF3F3F3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildInfoRow(
            [
              '사업자정보확인',
              '이용약관',
              '전자금융거래이용약관',
              '소비자분쟁해결기준'
            ],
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
              color: Color(0xFF9D9D9D),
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
