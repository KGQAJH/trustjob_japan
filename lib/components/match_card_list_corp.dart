import 'package:flutter/material.dart';
import 'package:trustjob/match_card_corp.dart';

class MatchCardCorpList extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> data;
  final bool showMoreButton;
  final VoidCallback? onMorePressed;
  final String corpId;

  const MatchCardCorpList({
    Key? key,
    required this.title,
    required this.data,
    required this.corpId,
    this.showMoreButton = false,
    this.onMorePressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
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
        Column(
          children: data.asMap().entries.map((entry) {
            final index = entry.key; // 인덱스
            final item = entry.value; // 실제 데이터

            // 인덱스 기반으로 카드를 만든다고 가정
            return _buildCardWithIndex(context, item, index);
          }).toList(),
        ),
        if (showMoreButton && onMorePressed != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: TextButton(
              onPressed: onMorePressed,
              child: const Text(
                "모든 매칭 결과 보기 >",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCardWithIndex(
      BuildContext context, Map<String, dynamic> item, int index) {
    // matchScore가 정수인지, { total, detail } 인지 분기 처리
    final index = data.indexOf(item);

    final dynamic rawScore = item['matchScore'];
    int totalScore = 0;
    if (rawScore is Map<String, dynamic>) {
      // 예: { total: 11, detail: {...} }
      totalScore = rawScore['total'] ?? 0;
    } else if (rawScore is int) {
      // 예: 11
      totalScore = rawScore;
    }

    // 서버 또는 데이터에서 'isLiked' 플래그가 있다면 이를 사용하고, 없으면 false로 기본 설정합니다.
    final bool isLiked = item['isLiked'] ?? false;

    // **기업에 지원했는지 여부**
    final bool hasApplied = item['hasApplied'] ?? false;

    return GestureDetector(
      onTap: () {
        // 카드 클릭 시 MatchUserCardCorpInfo로 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardCorpInfo(
              item: item,
              corpId: corpId,
              allUsers: data, // 전체 리스트
              currentIndex: index, // 현재 인덱스
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: const Color.fromARGB(255, 3, 3, 3).withOpacity(0.3),
                blurRadius: 5,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              if (hasApplied)
                CircleAvatar(
                  backgroundImage: NetworkImage(
                    item['userImage'] ??
                        "https://example.com/default_profile.png",
                  ),
                  radius: 30,
                )
              else
                // 지원하지 않은 경우 (예: 기본 이미지, or 그냥 회색 Avatar 등)
                CircleAvatar(
                  backgroundImage: const NetworkImage(
                    "https://example.com/default_profile.png",
                  ),
                  radius: 30,
                ),

              const SizedBox(width: 16),
              // 사용자 이름
              Expanded(
                child: Text(
                  item['userName'] ?? "이름 없음",
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // 매칭 점수
              Text(
                '$totalScore점',
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black),
              ),
              // 만약 찜된 사용자라면 우측에 빨간 하트 아이콘 노출
              if (isLiked) ...[
                const SizedBox(width: 8),
                const Icon(Icons.favorite, color: Colors.red),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
