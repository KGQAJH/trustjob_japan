import 'package:flutter/material.dart';

class MatchCardDetail extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  final bool isRoundedAvatar; // 프로필 사진 둥글게 여부

  const MatchCardDetail({
    Key? key,
    required this.data,
    this.isRoundedAvatar = true, // 기본값: 프로필 사진 둥글게
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(
        child: Text(
          '데이터가 없습니다.',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return Column(
      children: data.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        return _buildCard(context, item,
            isBest: index == 0); // 첫 번째 카드에 BEST 라벨
      }).toList(),
    );
  }

  Widget _buildCard(BuildContext context, Map<String, dynamic> item,
      {bool isBest = false}) {
    // 점수에 따른 테두리 색상
    Color getBorderColor(double score) {
      if (score >= 4.0) {
        return Colors.black; // 4점 이상
      } else if (score >= 3.0) {
        return Colors.green; // 3점 이상 4점 미만
      } else if (score >= 2.0) {
        return Colors.yellow; // 2점 이상 3점 미만
      } else {
        return Colors.orange; // 2점 미만
      }
    }

    return GestureDetector(
      onTap: () {
        // 카드 클릭 시 home_data_user.dart로 이동
        Navigator.pushNamed(context, '/home_data_user');
      },
      child: Container(
        width: 400,
        height: 100,
        margin: const EdgeInsets.symmetric(vertical: 15),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: getBorderColor(item['score']), width: 1),
          borderRadius: BorderRadius.circular(20), // 카드의 모서리는 항상 둥글게
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // 프로필 아이콘
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius:
                    BorderRadius.circular(isRoundedAvatar ? 30 : 0), // 둥글거나 네모
              ),
              child: const Icon(
                Icons.person,
                size: 30,
                color: Colors.grey,
              ),
            ),
            const SizedBox(width: 16),
            // 이름과 위치 (상하 가운데 정렬)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        item['name'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      if (isBest)
                        Container(
                          margin: const EdgeInsets.only(left: 8.0),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4.0, vertical: 2.0),
                          decoration: BoxDecoration(
                            color: Colors.black,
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
                  const SizedBox(height: 8),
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
                color: getBorderColor(item['score']),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
