import 'package:flutter/material.dart';

class BestRecommendationWidget extends StatelessWidget {
  final String name;
  final String company;
  final String imageUrl;
  final int chemistryScore;
  final int locationScore;
  final int jobTypeScore;
  final int additionalMatchingPoints;
  final List<String> desiredTraits;

  const BestRecommendationWidget({
    Key? key,
    required this.name,
    required this.company,
    required this.imageUrl,
    required this.chemistryScore,
    required this.locationScore,
    required this.jobTypeScore,
    required this.additionalMatchingPoints,
    required this.desiredTraits,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: Colors.white,
      ),
      padding: const EdgeInsets.symmetric(vertical: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        color: const Color(0xFFA31E22),
                      ),
                      child: const Text(
                        'BEST',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Text(
                      '[$name]님에게 최고!',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  company,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 15),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '[$name] 님과의 캐미',
                      style: const TextStyle(fontSize: 15),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      color: const Color(0xFF7851A9),
                      child: Text(
                        '$chemistryScore점!',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '위치 점수 $locationScore점',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF9E9E9E),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '직종 점수 $jobTypeScore점',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF9E9E9E),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '추가 매칭 포인트 $additionalMatchingPoints점',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF9E9E9E),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '펄어비스에서는 이런 인재를 원해요!',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 7),
                ...desiredTraits.map((trait) => Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Text(
                    '$trait(+8점)',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF9E9E9E),
                    ),
                    textAlign: TextAlign.right,
                  ),
                )).toList(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}