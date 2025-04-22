import 'package:flutter/material.dart';
import 'package:trustjob/match_card_corp.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form.dart'; // 🔹 기존 네비게이션 바 추가

class MatchCardAllListApplyCorp extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> data;
  final String corpId;

  const MatchCardAllListApplyCorp({
    Key? key,
    required this.title,
    required this.data,
    required this.corpId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // ✅ hasApplied가 true인 사용자만 필터링
    List<Map<String, dynamic>> appliedUsers = data.where((user) {
      return user['hasApplied'] == true;
    }).toList();

    // 🔹 매칭 점수 기준 정렬 (내림차순)
    appliedUsers.sort((a, b) {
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
          const TopNavigationBarNomalForm(title: "지원한 사용자 리스트"), // 제목 수정
          Expanded(
            child: Container(
              color: const Color(0xFFF5F5F5), // 🔹 네비게이션 바 아래부터 배경색 변경
              padding: const EdgeInsets.all(10),
              child: appliedUsers.isNotEmpty
                  ? ListView.builder(
                      itemCount: appliedUsers.length,
                      itemBuilder: (context, index) {
                        final item = appliedUsers[index];
                        return _buildCard(context, item, index, index == 0);
                      },
                    )
                  : const Center(
                      child: Text(
                        "지원한 사용자가 없습니다.",
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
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
    final String userName = item['userName'] ?? "이름 없음";
    final String? userImage = item['userImage'];
    final bool isLiked = item['isLiked'] ?? false; // 좋아요 여부
    final bool hasApplied = item['hasApplied'] ?? false; // 지원 여부

    return GestureDetector(
      onTap: () {
        // 🔹 카드 클릭 시 상세 페이지 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardFromCorp(
              userId: item['userId'].toString(), // 선택한 유저 ID
              corpId: corpId, // 로그인 기업 ID
              userData: item, // 이미 보유한 상세
              matchScore: item['matchScore'] ?? {},
              currentIndex: index, // ★ null → index
              isLiked: item['isLiked'] ?? false,
              summaryText: item['summary'] ?? 'AI 요약 없음', allUsers: [],
              onLike: () {}, item: {},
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
                      userName,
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

                  // ✅ isLiked가 true이면 하트 이모티콘 추가
                  if (isLiked)
                    const Icon(Icons.favorite, color: Colors.red, size: 20),
                  const SizedBox(width: 5),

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
                  child: hasApplied && userImage != null && userImage.isNotEmpty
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
      height: 30,
      color: Colors.white, // 🔹 InfoPageUser와 동일한 높이 및 배경색
    );
  }
}
