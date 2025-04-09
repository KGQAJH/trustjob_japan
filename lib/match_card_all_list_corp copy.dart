import 'package:flutter/material.dart';
import 'package:trustjob/match_card_user.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form.dart';

class MatchCardAllList extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> data;
  final String userId;

  const MatchCardAllList({
    Key? key,
    required this.title,
    required this.data,
    required this.userId,
  }) : super(key: key);

  @override
  _MatchCardAllListState createState() => _MatchCardAllListState();
}

class _MatchCardAllListState extends State<MatchCardAllList>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    // 탭이 2개이므로 length: 2
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 1) 데이터 복사 후 정렬 (점수가 높은 순으로)
    List<Map<String, dynamic>> sortedData = List.from(widget.data);
    sortedData.sort((a, b) {
      int scoreA = (a['matchScore'] is int)
          ? a['matchScore']
          : (a['matchScore'] is Map<String, dynamic>)
              ? (a['matchScore']?['total'] ?? 0)
              : 0;
      int scoreB = (b['matchScore'] is int)
          ? b['matchScore']
          : (b['matchScore'] is Map<String, dynamic>)
              ? (b['matchScore']?['total'] ?? 0)
              : 0;
      return scoreB.compareTo(scoreA); // 점수가 높은 순
    });

    // 2) applied 필드 여부에 따라 분류
    List<Map<String, dynamic>> recommendedList = sortedData
        .where((item) => (item['applied'] ?? false) == false)
        .toList();
    List<Map<String, dynamic>> appliedList =
        sortedData.where((item) => (item['applied'] ?? false) == true).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          // 상단 제목
          const TopNavigationBarNomalForm(title: "내 모든 매칭 리스트"),

          // 3) 탭바 추가 (추천받은 기업 / 지원한 기업)
          Container(
            color: Colors.white, // 탭바 뒤 배경
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.purple, // 탭 선택 시 밑줄 색
              tabs: const [
                Tab(text: "추천받은 기업"),
                Tab(text: "지원한 기업"),
              ],
            ),
          ),

          // 4) 탭바와 연동된 화면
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

  /// [dataList]를 그리드 형태로 보여주는 부분
  Widget _buildGridView(List<Map<String, dynamic>> dataList) {
    return Container(
      color: const Color(0xFFF5F5F5),
      child: GridView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, // 2열
          crossAxisSpacing: 10, // 좌우 여백
          mainAxisSpacing: 10, // 상하 여백
          childAspectRatio: 0.5, // 카드 가로세로 비율
        ),
        itemCount: dataList.length,
        itemBuilder: (context, index) {
          final item = dataList[index];
          // 첫 번째(인덱스 0)일 때만 'BEST' 배지 표시
          return _buildCard(context, item, index, index == 0);
        },
      ),
    );
  }

  /// 개별 카드 레이아웃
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
    final String corpIndustry = item['industry'] ?? "업종 미기재";
    final bool isApplied = item['applied'] ?? false;
    final String? corpImage = item['corpImage'];

    return GestureDetector(
      onTap: () {
        // 🔹 카드 클릭 시 상세 페이지 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardUnified(
              item: item,
              userId: widget.userId,
              allCorps: widget.data,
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
            // 이미지
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(10),
                topRight: Radius.circular(10),
              ),
              child: Stack(
                children: [
                  // 1) 이미지
                  SizedBox(
                    width: double.infinity,
                    height: 240, // 카드 높이에 맞춰 조정
                    child: corpImage != null && corpImage.isNotEmpty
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
            // 이미지 아래 정보
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 회사 이름
                  Text(
                    '회사명: $corpName',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  // 업종
                  Text(
                    '업종명: $corpIndustry',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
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
                      // 지원 완료 표시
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
