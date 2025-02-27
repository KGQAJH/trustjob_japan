import 'package:flutter/material.dart';
import 'package:trustjob/match_card_corp.dart';
import 'package:trustjob/match_card_all_list_corp.dart';

class MatchCardCorpList extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> data;
  final List<Map<String, dynamic>> fullData; // 전체 데이터

  final bool showMoreButton;
  final VoidCallback? onMorePressed;
  final String corpId;

  const MatchCardCorpList({
    Key? key,
    required this.title,
    required this.data,
    required this.corpId,
    required this.fullData, // 새로운 파라미터 추가

    this.showMoreButton = false,
    this.onMorePressed,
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
                children: data.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  // A코드 스타일: _buildCard(context, item, index, isBest)
                  return _buildCard(context, item, index, index == 0);
                }).toList(),
              ),
            ),
          ),
        ),
        // 🔹 "모든 매칭 리스트 보기 >" 버튼
        Container(
          width: double.infinity,
          color: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Center(
            child: TextButton(
              onPressed: () {
                // 🔹 match_card_all_list_corp.dart로 이동
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MatchCardAllListCorp(
                      title: "전체 매칭 리스트",
                      data: fullData, // 전체 데이터 사용
                      corpId: corpId,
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

  /// A코드 스타일에 B코드 기능( isLiked, hasApplied )을 추가한 카드
  Widget _buildCard(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
    bool isBest,
  ) {
    // 1) 매칭 점수 파싱
    final dynamic rawScore = item['matchScore'];
    int totalScore = 0;
    if (rawScore is Map<String, dynamic>) {
      totalScore = rawScore['total'] ?? 0;
    } else if (rawScore is int) {
      totalScore = rawScore;
    }

    // 2) 사용자명 또는 회사명 (B코드에서는 userName, A코드에서는 corpName)
    final String userName = item['userName'] ?? "이름 없음";

    // 3) 이미지/프로필 (hasApplied 여부)
    final bool hasApplied = item['hasApplied'] ?? false;
    final String userImage =
        item['userImage'] ?? "https://example.com/default.png";

    // 4) 찜 여부
    final bool isLiked = item['isLiked'] ?? false;

    return GestureDetector(
      onTap: () {
        // 🔹 카드 클릭 시 상세 페이지 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardCorpInfo(
              item: item,
              corpId: corpId,
              allUsers: data,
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
              // (A) 상단 Row: BEST, 사용자 이름, 점수
              Row(
                children: [
                  // A코드에서 첫 번째 카드일 때 BEST 표시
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

                  // 사용자 이름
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

                  // 점수 표기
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

                  // isLiked가 true면 빨간 하트 표시
                  if (isLiked) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.favorite, color: Colors.red),
                  ],
                ],
              ),

              const SizedBox(height: 5),

              // (B) 중간 이미지 영역
              // B코드에서 hasApplied이면 실제 이미지, 아니면 기본 이미지
              SizedBox(
                width: 440,
                height: 240,
                child: hasApplied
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
                        Icons.person_outline,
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
