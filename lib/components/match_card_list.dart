import 'package:flutter/material.dart';
import 'package:trustjob/match_card_user.dart';

class MatchCardList extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> data;
  final bool showMoreButton;
  final VoidCallback? onMorePressed;

  // (추가) userId
  final String userId;

  const MatchCardList({
    Key? key,
    required this.title,
    required this.data,
    required this.userId, // <--- (추가)
    this.showMoreButton = false,
    this.onMorePressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 제목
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
    return GestureDetector(
      onTap: () {
        // 매칭 기업 카드를 눌렀을 때
        // MatchUserCardInfo로 이동 + userId도 함께 전달
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardInfo(
              item: item,
              userId: userId, // <--- (추가)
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
              // 기업명, 지역
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['corpName'] ?? "이름 없음",
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      item['corpAdrees'] ?? "지역 없음",
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
              // 매칭점수
              Text(
                '${item['matchScore']}점',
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
