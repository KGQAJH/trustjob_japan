import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trustjob/components/bottom_navigation_bar.dart';
import 'dart:convert';
import 'package:trustjob/match_card_user.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form.dart';
import 'package:trustjob/components/bottom_navigation_bar.dart';

/// ✔ "내 모든 매칭 리스트" 페이지
class MatchCardAllList extends StatefulWidget {
  // 기존: final List<Map<String, dynamic>> data; 제거
  final String title;
  final String userId;

  const MatchCardAllList({
    Key? key,
    required this.title,
    required this.userId,
  }) : super(key: key);

  @override
  _MatchCardAllListState createState() => _MatchCardAllListState();
}

class _MatchCardAllListState extends State<MatchCardAllList>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  /// 🔹 서버에서 가져온 매칭 데이터를 저장할 리스트
  List<Map<String, dynamic>> _allData = [];

  /// 🔹 로딩 중 여부
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);

    // 🔄 탭 이동 시 "찜한 지원자" 탭이면 데이터를 새로고침
    _tabController.addListener(() {
      if (_tabController.indexIsChanging == false &&
          _tabController.index == 2) {
        _fetchDataFromServer(); // 데이터 다시 불러오기
      }
    });

    _fetchDataFromServer();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// (A) 서버에서 매칭 데이터 불러오는 함수
  Future<void> _fetchDataFromServer() async {
    try {
      // 예시 API → 매칭 데이터: matching_user_corp?userId=xxx
      final url = Uri.parse(
          'http://43.203.226.194:3000/matching_user_corp?userId=${widget.userId}');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final rawList = jsonDecode(response.body) as List<dynamic>;
        setState(() {
          // List<dynamic> → List<Map<String,dynamic>> 변환
          _allData = rawList.map((e) => e as Map<String, dynamic>).toList();
          _isLoading = false;
        });
      } else {
        print("서버 응답 에러: ${response.statusCode}");
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print("데이터 불러오는 중 오류 발생: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// matchScore.total 안전 추출 함수
  int _extractTotalScore(dynamic matchScore) {
    if (matchScore is int) {
      return matchScore;
    } else if (matchScore is Map<String, dynamic>) {
      return matchScore['total'] ?? 0;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    // (1) 로딩 중이면 로딩 화면 표시
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // (2) 데이터가 로딩되었으면 정렬 후 UI 구성
    // ① 정렬(점수가 높은 순)
    List<Map<String, dynamic>> sortedData = List.from(_allData);
    sortedData.sort((a, b) {
      int scoreA = _extractTotalScore(a['matchScore']);
      int scoreB = _extractTotalScore(b['matchScore']);
      return scoreB.compareTo(scoreA); // 내림차순
    });

    // ② applied 필드 여부로 분류
    List<Map<String, dynamic>> recommendedList = sortedData
        .where((item) => (item['applied'] ?? false) == false)
        .toList();
    List<Map<String, dynamic>> appliedList =
        sortedData.where((item) => (item['applied'] ?? false) == true).toList();
    print('서버로부터 받은 사용자 리스트:');
    for (var user in _allData) {
      print('이름: ${user['corpName']}, applied: ${user['applied']}');
    }

    // (3) 실제 페이지 렌더링
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '매칭 리스트',
      ),
      body: Column(
        children: [
          // 상단 고정 바
          const FixedBar(),
          // 상단 제목
          TopNavigationBarNomalForm(title: widget.title),
          // 탭바
          Container(
            color: Colors.white, // 탭바 뒤 배경
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.purple, // 탭 선택 시 밑줄 색상
              tabs: const [
                Tab(text: "추천받은 기업"),
                Tab(text: "지원한 기업"),
              ],
            ),
          ),

          // 탭바 뷰
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 첫 번째 탭: 추천받은 기업
                _buildGridView(recommendedList),
                // 두 번째 탭: 지원한 기업
                _buildGridView(appliedList),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// dataList를 그리드로 보여주는 부분 (원본과 동일)
  Widget _buildGridView(List<Map<String, dynamic>> dataList) {
    return Container(
      color: const Color(0xFFF5F5F5),
      child: GridView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, // 2열
          crossAxisSpacing: 10, // 좌우 여백
          mainAxisSpacing: 10, // 상하 여백
          childAspectRatio: 0.5, // 카드 비율 (원본 코드 그대로)
        ),
        itemCount: dataList.length,
        itemBuilder: (context, index) {
          final item = dataList[index];
          // 첫 번째(인덱스 0)만 'BEST' 표시
          return _buildCard(context, item, index, index == 0);
        },
      ),
    );
  }

  /// 각 아이템을 카드로 렌더링 (원본 동일)
  Widget _buildCard(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
    bool isBest,
  ) {
    final int totalScore = item['matchScore'] is int
        ? item['matchScore']
        : (item['matchScore']?['total'] ?? 0);
    final String corpName = item['corpName'] ?? "이름 없음";
    final String corpcategory = item['category'] ?? "업종 미기재";
    final bool isApplied = item['applied'] ?? false;
    final String? corpImage = item['corpImage1'];

    final dynamic corpJobs = item['corpJobs'];
    // userExp 표시용 문자열
    String userExpString = "";
    if (corpJobs is List) {
      userExpString = corpJobs.join(", ");
    } else if (corpJobs is String) {
      userExpString = corpJobs;
    } else {
      userExpString = "없음";
    }

    return GestureDetector(
      onTap: () async {
        // 상세 페이지로 이동
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardUnified(
              item: item,
              userId: widget.userId,
              allCorps: _allData,
              currentIndex: index,
            ),
          ),
        );

        // 지원 완료 후 돌아온 경우 데이터 다시 불러오기
        if (result == true) {
          _fetchDataFromServer();
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            // (A) 이미지 영역
            ClipRRect(
              borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(10), topRight: Radius.circular(10)),
              child: Stack(
                children: [
                  // 1) 회사 이미지 or 기본 아이콘
                  SizedBox(
                    width: double.infinity,
                    height: 240,
                    child: (corpImage != null && corpImage.isNotEmpty)
                        ? Image.network(
                            corpImage,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(
                              Icons.business,
                              size: 80,
                              color: Colors.grey,
                            ),
                          )
                        : const Icon(
                            Icons.business,
                            size: 80,
                            color: Colors.grey,
                          ),
                  ),
                  // 2) BEST 배지 (왼쪽 상단)
                  if (isBest)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text(
                          'BEST',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // (B) 아래쪽 텍스트 정보
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 회사 이름
                  Text(
                    '회사명: $corpName',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  // 업종
                  Text(
                    '업종명: $corpcategory',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),

                  // 지원 업무 (보라색 버튼들)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '지원 업무: ',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Expanded(child: _buildUserExpButtons(corpJobs)),
                    ],
                  ),

                  const SizedBox(height: 4),

                  // 점수 & 지원 완료
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // 지원 완료
                      if (isApplied)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: const Text(
                            '지원 완료',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 보라색 둥근 모서리 버튼들 (userExp)
Widget _buildUserExpButtons(dynamic userExp) {
  if (userExp is List) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: userExp.map((expItem) {
        return _buildPurpleButton(expItem.toString());
      }).toList(),
    );
  } else if (userExp is String) {
    // 문자열 하나만 있는 경우
    return _buildPurpleButton(userExp);
  } else {
    return const Text("지원 업무 없음");
  }
}

Widget _buildPurpleButton(String text) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.orange, // 예: 오렌지(기존 코드상)
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 8,
      ),
    ),
  );
}

/// ✔ 상단 고정 바
class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
