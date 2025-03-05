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

class _MatchCardAllListState extends State<MatchCardAllList> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    // ✅ 데이터 복사 후 정렬 (점수가 높은 순으로)
    List<Map<String, dynamic>> sortedData = List.from(widget.data);

    sortedData.sort((a, b) {
      // matchScore 값이 Map 형식인지, int 형식인지 확인 후 정렬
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

      return scoreB.compareTo(scoreA); // 점수가 높은 순으로 정렬
    });

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          const TopNavigationBarNomalForm(title: "내 모든 매칭 리스트"),
          Expanded(
            child: Container(
              color: const Color(0xFFF5F5F5),
              padding: const EdgeInsets.all(10),
              child: ListView.builder(
                itemCount: widget.data.length,
                itemBuilder: (context, index) {
                  final item = sortedData[index]; // ✅ 정렬된 데이터 사용
                  return _buildCard(context, item, index, index == 0);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(
      BuildContext context, Map<String, dynamic> item, int index, bool isBest) {
    final int totalScore = item['matchScore'] is int
        ? item['matchScore']
        : (item['matchScore']?['total'] ?? 0);
    final String corpName = item['corpName'] ?? "이름 없음";
    final String corpId = item['corpId'].toString();
    final String? corpImage = item['corpImage'];
    final bool isApplied = item['applied'] ?? false; // 지원 완료 여부

    return GestureDetector(
      onTap: () {
        // 🔹 카드 클릭 시 상세 페이지 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardInfo(
              item: item,
              userId: widget.userId,
              allCorps: widget.data,
              currentIndex: index,
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (isBest)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const Text(
                        'BEST',
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  // 🔹 회사 이름
                  Expanded(
                    child: Text(
                      corpName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // 🔹 "지원 완료" 배지 (지원한 경우만 표시)
                  if (isApplied)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green, // 초록색 배경
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const Text(
                        '지원 완료',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  // 🔹 매칭 점수
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.purple,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      '$totalScore점',
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: double.infinity,
                  height: 180,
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
