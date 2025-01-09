import 'package:flutter/material.dart';

class MatchCardList extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> data;
  final bool showMoreButton; // "더보기" 버튼 활성화 여부
  final VoidCallback? onMorePressed; // "더보기" 버튼 동작

  const MatchCardList({
    Key? key,
    required this.title,
    required this.data,
    this.showMoreButton = false,
    this.onMorePressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 점수가 가장 높은 항목 찾기
    final highestScoreIndex = data.indexWhere((item) =>
        item['score'] == data.map((e) => e['score'] as double).reduce((a, b) => a > b ? a : b));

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
            final index = entry.key;
            final item = entry.value;
            return _buildCard(item, isBest: index == highestScoreIndex);
          }).toList(),
        ),
        if (showMoreButton && onMorePressed != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 10.0),
                backgroundColor: const Color(0xFFF2F2F2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
              onPressed: onMorePressed, // 더보기 버튼 동작
              child: const Text(
                "모든 매칭 결과 보기 >",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCard(Map<String, dynamic> item, {bool isBest = false}) {
    // 점수 색상 로직
    Color getScoreColor(double score) {
      if (score >= 4.0) {
        return Colors.purple; // 4점 이상 보라색
      } else if (score >= 3.0) {
        return Colors.green; // 3점 이상 4점 미만 초록색
      } else if (score >= 2.0) {
        return Colors.yellow; // 2점 이상 3점 미만 노랑색
      } else {
        return Colors.orange; // 2점 미만 주황색
      }
    }

    return Padding(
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
            // 프로필 이미지
            CircleAvatar(
              backgroundImage: NetworkImage(item['profileImage']),
              radius: 30,
            ),
            const SizedBox(width: 16),
            // 회사명, 주소, 점수
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        item['name'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black, // 회사명/지원자명 검은색
                        ),
                      ),
                      if (isBest)
                        Container(
                          margin: const EdgeInsets.only(left: 8.0),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5.0, vertical: 2.0),
                          decoration: BoxDecoration(
                            color: Colors.purple,
                            borderRadius: BorderRadius.circular(4.0),
                          ),
                          child: const Text(
                            "BEST",
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  Text(
                    item['location'],
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: Colors.grey, // 주소 회색
                    ),
                  ),
                ],
              ),
            ),
            // 점수
            Text(
              '${item['score']}점',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: getScoreColor(item['score']), // 동적 점수 색상
              ),
            ),
          ],
        ),
      ),
    );
  }
}
