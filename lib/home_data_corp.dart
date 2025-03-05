import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'components/top_navigation_bar.dart';
import 'components/bottom_navigation_bar_corp.dart';
import 'components/big_ads.dart';
import 'components/match_card_list_corp.dart';
import 'components/premium_ads.dart';
import 'components/tab_menu_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

class HomeScreenDataCorp extends StatefulWidget {
  // userId를 실제 로그인된 사용자나 앱 상황에 맞게 전달
  final String corpId;
  const HomeScreenDataCorp({Key? key, required this.corpId}) : super(key: key);

  @override
  _HomeScreenDataCorpState createState() => _HomeScreenDataCorpState();
}

class _HomeScreenDataCorpState extends State<HomeScreenDataCorp> {
  late Future<List<Map<String, dynamic>>> _matchingResultsFuture;
  String? _corpId;

  @override
  void initState() {
    super.initState();
    _loadCorpId();
    // `userId`를 스낵바로 표시
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("현재 로그인된 유저 ID: ${widget.corpId}"),
          duration: Duration(seconds: 3),
        ),
      );
    });
  }

  /// ✅ SharedPreferences에서 corpId 불러오기
  Future<void> _loadCorpId() async {
    final prefs = await SharedPreferences.getInstance();
    String? savedCorpId = prefs.getString('corpId');

    setState(() {
      if (widget.corpId.isNotEmpty) {
        _corpId = widget.corpId;
      } else if (savedCorpId != null && savedCorpId.isNotEmpty) {
        _corpId = savedCorpId;
      }
    });

    if (_corpId != null && _corpId!.isNotEmpty) {
      print("🔹 매칭 데이터 로드 시작 - corpId: $_corpId");
      setState(() {
        // ✨ 여기서 fetchMatchingResults를 호출하여
        //    isLiked 필드가 포함된 최종 데이터를 받아옵니다.
        _matchingResultsFuture = fetchMatchingResults(_corpId!);
      });
    } else {
      print("❌ corpId 없음 → 로그인 페이지로 이동");
      Future.delayed(Duration.zero, () {
        Navigator.pushReplacementNamed(context, "/login");
      });
    }
  }

  /// corpId를 받아 해당 기업의 찜 목록을 조회
  /// (백엔드: GET /favorites_corp/corp?corp_id=xxx)
  Future<List<dynamic>> fetchCorpFavorites(String corpId) async {
    final url = Uri.parse(
        "http://43.203.226.194:3000/favorites_corp/corp?corp_id=$corpId");

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      // 예: { "favorites_corp": [ { "id":1, "user_id":"1001", "corp_id":"200" }, ... ] }
      final List<dynamic> favoritesList = data['favorites_corp'] ?? [];
      print("[fetchCorpFavorites] corp_id=$corpId → $favoritesList");
      return favoritesList;
    } else {
      throw Exception("찜 목록 로드 실패: ${response.statusCode}");
    }
  }

  /// corpId를 매개변수로 받아 매칭 데이터 + 찜 목록을 결합
  Future<List<Map<String, dynamic>>> fetchMatchingResults(String corpId) async {
    // 1) 매칭 데이터 가져오기
    final url = Uri.parse(
      "http://43.203.226.194:3000/matching_corp_user/company?corpId=$corpId",
    );
    final response = await http.get(url);
    if (response.statusCode != 200) {
      print("❌ 매칭 데이터 불러오기 실패: ${response.statusCode}");
      throw Exception("매칭 데이터 로드 실패: ${response.statusCode}");
    }
    print("✅ 매칭 데이터 불러오기 성공");
    final List<Map<String, dynamic>> matchData =
        List<Map<String, dynamic>>.from(json.decode(response.body));

    // 2) 기업 기준 찜 목록 가져오기
    final favoritesList = await fetchCorpFavorites(corpId);

    // 3) 매칭 데이터에 'isLiked' 필드 추가
    for (var item in matchData) {
      final itemUserId = item['userId'].toString();
      // DB에서 가져온 fav['user_id']도 int일 수 있으니 문자열 비교
      final isFavorite = favoritesList.any((fav) {
        return fav['user_id'].toString() == itemUserId;
      });
      item['isLiked'] = isFavorite; // true/false
    }

    return matchData;
  }

  @override
  Widget build(BuildContext context) {
    if (_corpId == null || _corpId!.isEmpty) {
      return const Scaffold(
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
            child: const TopNavigationBar(),
          ),
          Expanded(
            child: ListView(
              children: [
                SizedBox(height: 20),
                AdSlider(),
                Container(
                  width: screenWidth,
                  color: Colors.white,
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: screenHeight * 0.02,
                        ),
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
                              final limitedData =
                                  snapshot.data!.take(3).toList(); // 상위 3건
                              final fullData = snapshot.data!; // 전체 데이터

                              return MatchCardCorpList(
                                title: '매칭 결과',
                                data: limitedData, // 홈 화면에 표시할 제한된 데이터
                                fullData:
                                    fullData, // "모든 매칭 리스트 보기" 버튼에서 사용할 전체 데이터

                                corpId: _corpId!, // <--- (추가) userId 넘김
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
                        color: const Color(0xFFF2F2F2),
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
