import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'components/top_navigation_bar.dart';
import 'components/bottom_navigation_bar.dart';
import 'components/big_ads.dart';
import 'components/match_card_list.dart';
import 'components/premium_ads.dart';
import 'components/tab_menu_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

class HomeScreenDataUser extends StatefulWidget {
  // userId를 실제 로그인된 사용자나 앱 상황에 맞게 전달
  final String userId;
  const HomeScreenDataUser({Key? key, required this.userId}) : super(key: key);

  @override
  _HomeScreenDataUserState createState() => _HomeScreenDataUserState();
}

class _HomeScreenDataUserState extends State<HomeScreenDataUser> {
  late Future<List<Map<String, dynamic>>> _matchingResultsFuture;
  String? _userId; // ✅ userId를 상태 변수로 저장

  @override
  void initState() {
    super.initState();
    _loadUserId(); // ✅ SharedPreferences에서 userId를 불러오기
    // `userId`를 스낵바로 표시
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("현재 로그인된 유저 ID: ${widget.userId}"),
          duration: Duration(seconds: 3),
        ),
      );
    });
  }

  /// ✅ SharedPreferences에서 userId 불러오기
  Future<void> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    String? savedUserId = prefs.getString('userId');

    if (widget.userId.isNotEmpty) {
      _userId = widget.userId;
    } else if (savedUserId != null && savedUserId.isNotEmpty) {
      _userId = savedUserId;
    }

    if (_userId != null && _userId!.isNotEmpty) {
      print("🔹 매칭 데이터 로드 시작 - userId: $_userId");
      setState(() {
        _matchingResultsFuture = fetchMatchingResults(_userId!);
      });
    } else {
      print("❌ userId가 없음 → 로그인 페이지로 이동");
      Future.delayed(Duration.zero, () {
        Navigator.pushReplacementNamed(context, "/login");
      });
    }
  }

  /// ✅ userId를 매개변수로 받도록 수정
  Future<List<Map<String, dynamic>>> fetchMatchingResults(String userId) async {
    final url = Uri.parse(
        "http://43.203.226.194:3000/matching_user_corp?userId=$userId");

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        print("✅ 매칭 데이터 불러오기 성공");
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      } else {
        print("❌ 매칭 데이터 불러오기 실패: ${response.statusCode}");
        // Optionally, you can inspect response.body for more info
        throw Exception("매칭 데이터 로드 실패: ${response.statusCode}");
      }
    } catch (e) {
      print("Exception occurred: $e");
      throw Exception("매칭 데이터 로드 중 예외 발생: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_userId == null || _userId!.isEmpty) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()), // ✅ 데이터 로딩 표시
      );
    }

    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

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
                      // FutureBuilder를 사용해 매칭 결과 데이터를 로드
                      Padding(
                        padding:
                            EdgeInsets.symmetric(vertical: screenHeight * 0.02),
                        child: FutureBuilder<List<Map<String, dynamic>>>(
                          future: _matchingResultsFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                  child: CircularProgressIndicator());
                            } else if (snapshot.hasError) {
                              return Center(
                                child: Text(
                                  "오류 발생: ${snapshot.error}",
                                  style: const TextStyle(color: Colors.red),
                                ),
                              );
                            } else if (!snapshot.hasData ||
                                snapshot.data!.isEmpty) {
                              return const Center(child: Text("매칭 결과가 없습니다."));
                            } else {
                              // 서버에서 받아온 결과의 일부만 보여주려면 .take(n) 사용
                              final limitedData =
                                  snapshot.data!.take(3).toList(); // 상위 3건
                              final fullData = snapshot.data!; // 전체 데이터

                              return MatchCardList(
                                title: '매칭 결과',
                                data: limitedData, // 홈 화면에 표시할 제한된 데이터
                                fullData:
                                    fullData, // "모든 매칭 리스트 보기" 버튼에서 사용할 전체 데이터
                                userId: _userId!, // <--- (추가) userId 넘김
                                showMoreButton: true,
                                onMorePressed: () {
                                  print('더보기 버튼 클릭됨');
                                  // 필요에 따라 더보기 페이지로 이동
                                },
                              );
                            }
                          },
                        ),
                      ),
                      SizedBox(
                        width: screenWidth,
                        height: screenHeight * 0.39,
                        child: TabMenu(),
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
