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
          children: data.asMap().entries.map((entry) {
            final index = entry.key; // 인덱스
            final item = entry.value; // 실제 데이터

            // 인덱스 기반으로 카드를 만든다고 가정
            return _buildCard(context, item, index);
          }).toList(),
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

  Widget _buildCard(
      BuildContext context, Map<String, dynamic> item, int index) {
    final index = data.indexOf(item);

    final dynamic rawScore = item['matchScore'];
    int totalScore = 0;
    if (rawScore is Map<String, dynamic>) {
      totalScore = rawScore['total'] ?? 0;
    } else if (rawScore is int) {
      totalScore = rawScore;
    }

    // 🔹 서버에서 내려준 applied (true/false)
    final bool applied = item['applied'] == true;

    return GestureDetector(
      onTap: () {
        // 카드 클릭 시 상세 페이지로 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardInfo(
              item: item,
              userId: userId,
              allCorps: data, // 전체 리스트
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
                color: const Color.fromARGB(255, 5, 5, 5).withOpacity(0.3),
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

              // 기업명
              Expanded(
                child: Text(
                  item['corpName'] ?? "이름 없음",
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              // 우측: "지원완료"(파란색) + 점수
              // => Column으로 감싸서 "지원완료"를 점수 위에 표시
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (applied) ...[
                    // 🔹 "지원완료" 파란색 테두리 + 텍스트
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.blue),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Text(
                        "지원완료",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  // 점수 (항상 노출)
                  Text(
                    "$totalScore점",
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.black),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
