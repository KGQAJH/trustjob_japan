import 'package:flutter/material.dart';
import 'package:trustjob/match_card_user.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form.dart'; // 🔹 기존 네비게이션 바 추가

class MatchCardAllList extends StatelessWidget {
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
  Widget build(BuildContext context) {
    // 🔹 매칭 점수 기준 정렬 (내림차순)
    data.sort((a, b) {
      int scoreA = a['matchScore'] is int
          ? a['matchScore']
          : (a['matchScore']?['total'] ?? 0);
      int scoreB = b['matchScore'] is int
          ? b['matchScore']
          : (b['matchScore']?['total'] ?? 0);
      return scoreB.compareTo(scoreA);
    });

    return Scaffold(
      backgroundColor: Colors.white, // 🔹 네비게이션 바 상단 영역은 흰색 유지
      body: Column(
        children: [
          const FixedBar(), // 🔹 InfoPageCorp와 동일한 FixedBar 추가
          const TopNavigationBarNomalForm(
              title: "내 모든 매칭 리스트"), // 🔹 기존 네비게이션 바 사용
          Expanded(
            child: Container(
              color: const Color(0xFFF5F5F5), // 🔹 네비게이션 바 아래부터 배경색 변경
              padding: const EdgeInsets.all(10),
              child: ListView.builder(
                itemCount: data.length,
                itemBuilder: (context, index) {
                  final item = data[index];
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
    final String? corpImage = item['corpImage'];

    return GestureDetector(
      onTap: () {
        // 🔹 카드 클릭 시 상세 페이지 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardInfo(
              item: item,
              userId: userId,
              allCorps: data,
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
    return Container(
        height: 30, color: Colors.white); // 🔹 InfoPageCorp와 동일한 높이 및 배경색
  }
}
