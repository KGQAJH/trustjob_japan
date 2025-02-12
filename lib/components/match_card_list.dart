import 'package:flutter/material.dart';
import 'package:trustjob/match_card_user.dart';

class MatchCardList extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> data;
  final bool showMoreButton;
  final VoidCallback? onMorePressed;
  final String userId;

  const MatchCardList({
    Key? key,
    required this.title,
    required this.data,
    required this.userId,
    this.showMoreButton = false,
    this.onMorePressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 섹션 제목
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
        // 매칭 카드 목록
        Column(
          children: data.map((item) => _buildCard(context, item)).toList(),
        ),
        // "더보기" 버튼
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

  Widget _buildCard(BuildContext context, Map<String, dynamic> item) {
    // matchScore가 정수인지, { total, detail } 인지 분기 처리
    final dynamic rawScore = item['matchScore'];
    int totalScore = 0;
    if (rawScore is Map<String, dynamic>) {
      // 예: { total: 11, detail: {...} }
      totalScore = rawScore['total'] ?? 0;
    } else if (rawScore is int) {
      // 예: 11
      totalScore = rawScore;
    }

    return GestureDetector(
      onTap: () {
        // 카드 클릭 시 MatchUserCardInfo로 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardInfo(
              item: item,
              userId: userId,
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
                color: Colors.grey.withOpacity(0.3),
                blurRadius: 5,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              // 기업 이미지
              CircleAvatar(
                backgroundImage: NetworkImage(
                  item['corpImage'] ??
                      "https://example.com/default_profile.png",
                ),
                radius: 30,
              ),
              const SizedBox(width: 16),
              // 기업명만 노출 (회사 주소 제거)
              Expanded(
                child: Text(
                  item['corpName'] ?? "이름 없음",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis, // 길면 잘라버림
                ),
              ),
              // 매칭점수 (토탈만)
              Text(
                '$totalScore점', // total 점수만 노출
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
