import 'package:flutter/material.dart';
import 'package:trustjob/match_card_user.dart';
import 'package:trustjob/match_card_all_list.dart';

class MatchCardList extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> data;
  final bool showMoreButton;
  final VoidCallback? onMorePressed;
  final String userId;
  final List<Map<String, dynamic>> fullData; // 전체 데이터

  const MatchCardList({
    Key? key,
    required this.title,
    required this.data,
    required this.userId,
    this.showMoreButton = false,
    this.onMorePressed,
    required this.fullData, // 새로운 파라미터 추가
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // ✅ 데이터 복사 후 정렬 (점수가 높은 순으로)
    List<Map<String, dynamic>> sortedData = List.from(fullData);

    sortedData.sort((a, b) {
      int scoreA = a['matchScore'] is int
          ? a['matchScore']
          : (a['matchScore']?['total'] ?? 0);
      int scoreB = b['matchScore'] is int
          ? b['matchScore']
          : (b['matchScore']?['total'] ?? 0);
      return scoreB.compareTo(scoreA); // 점수 높은 순으로 정렬
    });

    // ✅ 상위 3개 기업만 선택
    List<Map<String, dynamic>> top3Companies = sortedData.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 🔹 매칭 결과 텍스트 (가로 전체 흰색 배경)
        Container(
          width: double.infinity,
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
        // 🔹 가로 스크롤 카드 리스트 (배경색 #F5F5F5)
        Container(
          color: const Color(0xFFF5F5F5),
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: SizedBox(
            height: 320, // 카드 높이 조정
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: top3Companies.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  return _buildCard(context, item, index, index == 0);
                }).toList(),
              ),
            ),
          ),
        ),
        // 🔹 "자세히 보기 >" 버튼 (배경 흰색) → match_card_all_list.dart 로 이동
        Container(
          width: double.infinity,
          color: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Center(
            child: TextButton(
              onPressed: () {
                // 🔹 match_card_all_list.dart로 이동
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MatchCardAllList(
                      title: "전체 매칭 리스트",
                      data: fullData, // 전체 데이터 사용
                      userId: userId, // 현재 사용자 ID 전달
                    ),
                  ),
                );
              },
              child: const Text(
                "모든 매칭 리스트 보기 >",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
          ),
        )
      ],
    );
  }

  Widget _buildCard(
      BuildContext context, Map<String, dynamic> item, int index, bool isBest) {
    final int totalScore = item['matchScore'] is int
        ? item['matchScore']
        : (item['matchScore']?['total'] ?? 0);
    final String corpName = item['corpName'] ?? "이름 없음";
    final String? corpImage = item['corpImage'];
    final bool isApplied = item['applied'] ?? false; // 지원 완료 여부

    return GestureDetector(
      onTap: () {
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
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Container(
          width: 440,
          height: 300,
          padding: const EdgeInsets.all(10),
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
              // 🔹 회사 이름 & 지원 완료 & 매칭 점수 정렬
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
                  // 🔹 지원 완료 배지 (회사 이름 오른쪽)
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
              const SizedBox(height: 5),
              // 🔹 회사 이미지
              SizedBox(
                width: 440,
                height: 240,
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
            ],
          ),
        ),
      ),
    );
  }
}
