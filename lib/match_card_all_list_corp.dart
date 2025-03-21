import 'package:flutter/material.dart';
import 'package:trustjob/match_card_corp.dart'; // 상세 페이지
import 'package:trustjob/components/top_navigation_bar_nomal_form.dart';

class MatchCardAllListCorp extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> data;
  final String corpId;

  const MatchCardAllListCorp({
    Key? key,
    required this.title,
    required this.data,
    required this.corpId,
  }) : super(key: key);

  @override
  _MatchCardAllListCorpState createState() => _MatchCardAllListCorpState();
}

class _MatchCardAllListCorpState extends State<MatchCardAllListCorp>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    // [수정] 탭을 3개로 구성
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 1) 데이터 복사 후 점수가 높은 순으로 정렬
    List<Map<String, dynamic>> sortedData = List.from(widget.data);
    sortedData.sort((a, b) {
      int scoreA = a['matchScore'] is int
          ? a['matchScore']
          : (a['matchScore']?['total'] ?? 0);
      int scoreB = b['matchScore'] is int
          ? b['matchScore']
          : (b['matchScore']?['total'] ?? 0);
      return scoreB.compareTo(scoreA); // 점수 높은 순
    });

    // 2) 기업별 상태값을 기준으로 3개 리스트 분류
    // - 추천받은 지원자: hasApplied == false
    // - 지원한 지원자:    hasApplied == true
    // - 찜한 지원자:     isLiked == true
    List<Map<String, dynamic>> recommendedList = sortedData
        .where((item) => (item['hasApplied'] ?? false) == false)
        .toList();

    List<Map<String, dynamic>> appliedList = sortedData
        .where((item) => (item['hasApplied'] ?? false) == true)
        .toList();

    List<Map<String, dynamic>> likedList =
        sortedData.where((item) => (item['isLiked'] ?? false) == true).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          // 상단 제목
          TopNavigationBarNomalForm(title: widget.title),

          // [수정] 탭바를 3개로 구성
          Container(
            color: Colors.white, // 탭바 뒤 배경
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.purple, // 탭 선택 시 밑줄 색
              tabs: const [
                Tab(text: "추천받은 지원자"),
                Tab(text: "지원한 지원자"),
                Tab(text: "찜한 지원자"), // [추가] 찜한 지원자
              ],
            ),
          ),

          // TabBarView도 3개로 맞춰줌
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 첫 번째 탭: 추천받은 지원자
                _buildGridView(recommendedList),
                // 두 번째 탭: 지원한 지원자
                _buildGridView(appliedList),
                // 세 번째 탭: 찜한 지원자
                _buildGridView(likedList),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// [dataList]를 그리드 형태로 보여주는 부분
  Widget _buildGridView(List<Map<String, dynamic>> dataList) {
    return Container(
      color: const Color(0xFFF5F5F5),
      child: GridView.builder(
        // 좌우 10, 상하 10정도의 패딩
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),

        // 2열 그리드
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, // 2열
          crossAxisSpacing: 10, // 카드들 사이 좌우 간격
          mainAxisSpacing: 10, // 카드들 사이 상하 간격
          childAspectRatio: 0.5, // 카드 가로세로 비율
        ),
        itemCount: dataList.length,
        itemBuilder: (context, index) {
          final item = dataList[index];

          // [추가] birthdate로부터 나이를 계산해서 item['age']에 저장
          final birthdate = item['birthdate'];
          if (birthdate != null &&
              birthdate is String &&
              birthdate.isNotEmpty) {
            final parsed = DateTime.tryParse(birthdate);
            if (parsed != null) {
              int age = DateTime.now().year - parsed.year;
              // 아직 생일이 지나지 않았다면 -1
              if (DateTime.now().month < parsed.month ||
                  (DateTime.now().month == parsed.month &&
                      DateTime.now().day < parsed.day)) {
                age--;
              }
              // 계산된 나이를 문자열로 저장 (예: "25")
              item['age'] = age.toString();
            }
          }
          // 첫 번째(인덱스 0)일 때만 'BEST' 배지 표시
          return _buildCard(context, item, index, index == 0);
        },
      ),
    );
  }

  /// `userExp`가 List일 경우 각각을 보라색 버튼으로 표시
  Widget _buildUserExpButtons(dynamic userExp) {
    if (userExp is List) {
      return Wrap(
        spacing: 8, // 가로 간격
        runSpacing: 8, // 세로 간격(줄바꿈 시)
        children: userExp.map((expItem) {
          return _buildPurpleButton(expItem.toString());
        }).toList(),
      );
    } else if (userExp is String) {
      // 문자열이면 버튼 하나만 표시
      return _buildPurpleButton(userExp);
    } else {
      return Text("지원 업무 없음");
    }
  }

  /// 실제 보라색 둥근 모서리 버튼
  Widget _buildPurpleButton(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.orange,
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

  /// 개별 카드 레이아웃 (기업용 상세페이지로 이동)
  Widget _buildCard(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
    bool isBest,
  ) {
    final int totalScore = item['matchScore'] is int
        ? item['matchScore']
        : (item['matchScore']?['total'] ?? 0);
    final String userName = item['userName'] ?? "이름 없음";
    final String age = item['age'] ?? "연령 모름";
    final String? userImage = item['userImage'];
    final bool isLiked = item['isLiked'] ?? false; // 즐겨찾기/좋아요 여부
    final bool hasApplied = item['hasApplied'] ?? false; // 지원 여부

    final dynamic userExp = item['userExp']; // 실제로는 List인지 체크

    String userExpString = "";
    if (userExp is List) {
      // List<String>일 가능성이 큼
      userExpString = userExp.join(", ");
    } else if (userExp is String) {
      // 이미 문자열 형태로 내려온 경우
      userExpString = userExp;
    } else {
      userExpString = "없음";
    }

// 이후
    Text("지원 업무: $userExpString");

    return GestureDetector(
      onTap: () {
        // 카드 클릭 시 상세 페이지 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardCorpInfo(
              item: item,
              corpId: widget.corpId,
              allUsers: widget.data,
              currentIndex: index,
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
                    height: 240, // 카드 높이에 맞춰 조정
                    child: (hasApplied &&
                            userImage != null &&
                            userImage.isNotEmpty)
                        ? Image.network(
                            userImage,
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
                  // BEST 배지 (왼쪽 상단)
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
                  Text(
                    '연령: $age',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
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
                      Expanded(
                        child: _buildUserExpButtons(userExp),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // 매칭 점수 + 좋아요 표시
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // 매칭 점수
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
                      // isLiked == true면 하트 표시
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
}

/// 상단 고정 바
class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 원본 match_card_all_list_corp.dart에서 사용하던 부분
    return Container(
      height: 30,
      color: Colors.white,
    );
  }
}
