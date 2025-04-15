import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/match_card_corp.dart'; // 상세 페이지
import 'package:trustjob/components/top_navigation_bar_nomal_form.dart';
import 'package:trustjob/components/bottom_navigation_bar_corp.dart';

class MatchCardAllListCorp extends StatefulWidget {
  final String title;
  final String corpId; // 'data' 대신 corpId만 받음

  const MatchCardAllListCorp({
    Key? key,
    required this.title,
    required this.corpId,
  }) : super(key: key);

  @override
  _MatchCardAllListCorpState createState() => _MatchCardAllListCorpState();
}

class _MatchCardAllListCorpState extends State<MatchCardAllListCorp>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // 🔹 서버에서 불러온 전체 매칭 데이터를 저장할 리스트
  List<Map<String, dynamic>> _allData = [];

  // 🔹 로딩 상태 관리
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 3, vsync: this);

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

  /// (A) 서버에서 매칭 데이터를 가져오는 함수
  Future<void> _fetchDataFromServer() async {
    try {
      // 예시: corpId를 사용한 API 경로 (프로젝트 API에 맞게 수정하세요)
      final url = Uri.parse(
          "http://43.203.226.194:3000/matching_corp_user/company?corpId=${widget.corpId}");
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final rawList = jsonDecode(response.body) as List<dynamic>;

        setState(() {
          // List<dynamic> → List<Map<String,dynamic>> 변환
          _allData = rawList.map((e) => e as Map<String, dynamic>).toList();
          _isLoading = false;
        });
      } else {
        print("❌ 데이터 불러오기 실패: ${response.statusCode}");
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print("❌ 예외 발생: $e");
      setState(() => _isLoading = false);
    }
  }

  /// matchScore.total 추출 (안전)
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
    // (1) 로딩 중이면 로딩 화면
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // (2) 로딩 완료 후 _allData 정렬/분류
    // ① 데이터 복사 후 점수가 높은 순으로 정렬
    List<Map<String, dynamic>> sortedData = List.from(_allData);
    sortedData.sort((a, b) {
      final scoreA = _extractTotalScore(a['matchScore']);
      final scoreB = _extractTotalScore(b['matchScore']);
      return scoreB.compareTo(scoreA); // 내림차순
    });

    // ② 조건별로 분류 (추천받은 지원자 / 지원한 지원자 / 찜한 지원자)
    // hasApplied == false => "추천받은 지원자"
    List<Map<String, dynamic>> recommendedList = sortedData
        .where((item) =>
            (item['applied'] ?? false) == false &&
            (item['isLiked'] ?? false) == false)
        .toList();

    // hasApplied == true => "지원한 지원자"
    List<Map<String, dynamic>> appliedList = sortedData
        .where((item) => (item['hasApplied'] ?? false) == true)
        .toList();
    print('서버로부터 받은 사용자 리스트:');
    for (var user in _allData) {
      print('이름: ${user['userName']}, hasApplied: ${user['hasApplied']}');
    }

    // isLiked == true => "찜한 지원자"
    List<Map<String, dynamic>> likedList =
        sortedData.where((item) => (item['isLiked'] ?? false) == true).toList();
    print('서버로부터 받은 사용자 리스트:');
    for (var user in _allData) {
      print('이름: ${user['userName']}, isLiked: ${user['isLiked']}');
    }

    // (3) 실제 페이지 UI 구성
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '카드 리스트',
      ),
      body: Column(
        children: [
          // 상단 고정 바
          const FixedBar(),
          // 상단 제목
          TopNavigationBarNomalForm(title: widget.title),

          // 탭바 (3개)
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.purple,
              tabs: const [
                Tab(text: "추천받은 지원자"),
                Tab(text: "지원한 지원자"),
                Tab(text: "찜한 지원자"),
              ],
            ),
          ),

          // 탭바 뷰 (3개)
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildGridView(recommendedList),
                _buildGridView(appliedList),
                _buildGridView(likedList),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// (B) 그리드 뷰 (기존과 동일)
  Widget _buildGridView(List<Map<String, dynamic>> dataList) {
    return Container(
      color: const Color(0xFFF5F5F5),
      child: GridView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        // 2열 그리드
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, // 2열
          crossAxisSpacing: 10, // 카드 사이 좌우 간격
          mainAxisSpacing: 10, // 카드 사이 상하 간격
          childAspectRatio: 0.5,
        ),
        itemCount: dataList.length,
        itemBuilder: (context, index) {
          final item = dataList[index];

          // [추가] birthdate → age 계산
          final birthdate = item['birthdate'];
          if (birthdate != null &&
              birthdate is String &&
              birthdate.isNotEmpty) {
            final parsed = DateTime.tryParse(birthdate);
            if (parsed != null) {
              int age = DateTime.now().year - parsed.year;
              // 생일 미도래 시 -1
              if (DateTime.now().month < parsed.month ||
                  (DateTime.now().month == parsed.month &&
                      DateTime.now().day < parsed.day)) {
                age--;
              }
              item['age'] = age.toString();
            }
          }

          // 첫 번째 아이템만 BEST 표기
          return _buildCard(context, item, index, index == 0);
        },
      ),
    );
  }

  /// (C) 카드 UI (기존 로직 유지하되, allUsers는 _allData 사용)
  Widget _buildCard(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
    bool isBest,
  ) {
    // matchScore 추출
    final int totalScore = _extractTotalScore(item['matchScore']);

    // 지원자 이름 / 나이 / 지원업무
    final String userName = item['userName'] ?? "이름 없음";
    final String age = item['age'] ?? "연령 모름";
    final bool isLiked = item['isLiked'] ?? false;
    final bool hasApplied = item['hasApplied'] ?? false;
    final String? userImage = item['userImage'];

    final dynamic userExp = item['userExp'];
    // userExp 표시용 문자열
    String userExpString = "";
    if (userExp is List) {
      userExpString = userExp.join(", ");
    } else if (userExp is String) {
      userExpString = userExp;
    } else {
      userExpString = "없음";
    }

    return GestureDetector(
      onTap: () {
        // 상세 페이지 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardFromCorp(
              userData: item,
              matchScore: item['matchScore'] ?? {},
              corpId: widget.corpId, // ✅ 추가
              onLike: () {
                print('찜하기 눌림: ${item['userName']}');
              },
              isLiked: item['isLiked'] ?? false,
              summaryText: item['summary'] ?? 'AI 요약 없음', // ✅ 필수 인자
              item: item, // ✅ 필수 인자
            ),
          ),
        );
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
            // 이미지 영역
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(10),
                topRight: Radius.circular(10),
              ),
              child: Stack(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 240,
                    child: (userImage != null && userImage.isNotEmpty)
                        ? Image.network(
                            userImage,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(
                              Icons.person,
                              size: 80,
                              color: Colors.grey,
                            ),
                          )
                        : const Icon(
                            Icons.person,
                            size: 80,
                            color: Colors.grey,
                          ),
                  ),
                  // BEST 배지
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
            // 이미지 아래쪽 정보
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 지원자 이름
                  Text(
                    '지원자 이름: $userName',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  // 나이
                  Text(
                    '연령: $age',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // 지원 업무 (보라색 버튼들)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '지원 업무: ',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Expanded(child: _buildUserExpButtons(userExp)),
                    ],
                  ),

                  const SizedBox(height: 4),
                  // 매칭 점수 + 좋아요(하트)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.purple,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          '$totalScore점',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (isLiked)
                        const Icon(Icons.favorite, color: Colors.red, size: 20),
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
}

/// 상단 고정 바
class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
