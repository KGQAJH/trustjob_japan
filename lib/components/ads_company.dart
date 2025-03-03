import 'package:flutter/material.dart';
import 'dart:io';

class AdComponent extends StatelessWidget {
  final List<Map<String, dynamic>> ads = [
    {
      "image": "assets/images/chicken1.jpg",
      "title": "교촌치킨 소하1호점",
      "rating": 4.8,
      "deliveryTime": "",
      "deliveryFee": "무료배달",
      "tags": ["현업 경력자 강추"],
      "labels": ["매장과 같은 가격"],
    },
    {
      "image": "", // 이미지 없음 (아이콘으로 대체)
      "title": "오븐마루치킨 광명점",
      "rating": 4.5,
      "deliveryTime": "",
      "deliveryFee": "무료배달",
      "tags": ["나와 맞는 직종!"],
      "labels": ["신규 채용", "가까운 거리"],
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 🔹 광고 제목 + 광고 표시
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Text(
                '{user_id}님 맞춤 채용',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
              ),
              SizedBox(width: 6),
              Text(
                '광고',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              Icon(Icons.info_outline, size: 14, color: Colors.grey.shade600),
            ],
          ),
        ),

        // 🔹 광고 리스트 (가로 스크롤)
        Container(
          height: 250,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: ads.length,
            padding: EdgeInsets.symmetric(horizontal: 16),
            itemBuilder: (context, index) {
              final ad = ads[index];
              return _buildAdCard(ad);
            },
          ),
        ),

        // 🔹 하단 회색 선 (5px)
        Container(
          height: 15,
          color: Colors.grey.shade300, // 회색 선 색상 설정
          margin: EdgeInsets.only(top: 15), // 광고 리스트와 여백 추가
        ),
      ],
    );
  }

  // 광고 카드 UI
  Widget _buildAdCard(Map<String, dynamic> ad) {
    return Container(
      width: 250, // ✅ 가로 크기 확대
      margin: EdgeInsets.only(right: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 5,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔹 이미지 섹션 (이미지가 없을 경우 아이콘으로 대체)
          _loadImage(ad["image"]),

          // 🔹 배달 태그
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: ad["tags"].map<Widget>((tag) {
                return Container(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.teal.shade800),
                  ),
                );
              }).toList(),
            ),
          ),

          // 🔹 가게명 및 평점
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    ad["title"],
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(width: 4),
                Icon(Icons.star, size: 16, color: Colors.amber),
                Text(
                  ad["rating"].toString(),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
                ),
              ],
            ),
          ),

          // 🔹 배달 시간 및 요금
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                Icon(Icons.access_time, size: 14, color: Colors.blueAccent),
                SizedBox(width: 4),
                Text(ad["deliveryTime"], style: TextStyle(fontSize: 14, color: Colors.black)),
                SizedBox(width: 8),
                Icon(Icons.local_shipping, size: 14, color: Colors.blueAccent),
                SizedBox(width: 4),
                Text(ad["deliveryFee"], style: TextStyle(fontSize: 14, color: Colors.black)),
              ],
            ),
          ),

          // 🔹 추가 라벨
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Wrap(
              spacing: 4,
              children: ad["labels"].map<Widget>((label) {
                return Container(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getLabelColor(label),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(fontSize: 10, color: Colors.white),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // 🔹 이미지가 없으면 기본 아이콘 표시
  Widget _loadImage(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return Container(
        height: 140,
        width: double.infinity,
        color: Colors.grey.shade300,
        child: Icon(
          Icons.image_not_supported,
          size: 48,
          color: Colors.grey.shade600,
        ),
      );
    }

    try {
      return ClipRRect(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        child: Image.asset(
          imagePath,
          height: 140,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              height: 140,
              width: double.infinity,
              color: Colors.grey.shade300,
              child: Icon(
                Icons.image_not_supported,
                size: 48,
                color: Colors.grey.shade600,
              ),
            );
          },
        ),
      );
    } catch (e) {
      return Container(
        height: 140,
        width: double.infinity,
        color: Colors.grey.shade300,
        child: Icon(
          Icons.image_not_supported,
          size: 48,
          color: Colors.grey.shade600,
        ),
      );
    }
  }

  // 라벨 색상 설정
  Color _getLabelColor(String label) {
    switch (label) {
      case "신규":
        return Colors.pink;
      case "쿠폰":
        return Colors.deepPurple;
      case "매장과 같은 가격":
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }
}
