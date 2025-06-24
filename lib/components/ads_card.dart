// big_ads.dart
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart'; // ← SVG 렌더링 패키지 추가

/// 광고 데이터 모델 (필요 시 실제 API 데이터로 교체)
class AdItem {
  final String imageUrl;
  final String title;
  const AdItem({required this.imageUrl, required this.title});
}

/// ▶ 예시용 목업 데이터 4개
const List<AdItem> _mockAds = [
  AdItem(imageUrl: 'assets/ads/card/ad_1.svg', title: '광고 1'),
  AdItem(imageUrl: 'assets/ads/card/ad_2.svg', title: '광고 2'),
  AdItem(imageUrl: 'assets/ads/card/ad_3.svg', title: '광고 3'),
  AdItem(imageUrl: 'assets/ads/card/ad_4.svg', title: '광고 4'),
];

/// 카드 4개를 2×2 그리드로 보여 주는 위젯
class CardAds extends StatelessWidget {
  const CardAds({Key? key, this.ads = _mockAds}) : super(key: key);

  final List<AdItem> ads; // ← 추후 API 데이터 주입 가능

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: ads.length,
      padding: EdgeInsets.zero, // ← 상하좌우 여백 동일
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, // 열 수 → 2 (기존 카드와 동일)
        mainAxisSpacing: 10, // 세로 간격 → 10
        crossAxisSpacing: 10, // 가로 간격 → 10
        childAspectRatio: 0.50, // 폭/높이 비율 → 0.75
      ),
      itemBuilder: (_, i) => _AdCard(ads[i]),
    );
  }
}

/// 실제 카드 UI
class _AdCard extends StatelessWidget {
  const _AdCard(this.ad);
  final AdItem ad;

  /// SVG (.svg) ↔ 비트맵 자동 처리 + 에러 플레이스홀더
  Widget _buildImage(String url) {
    final isSvg = url.toLowerCase().endsWith('.svg');

    if (isSvg) {
      return SvgPicture.asset(
        url,
        fit: BoxFit.cover,
        placeholderBuilder: (_) =>
            Container(color: Colors.grey.shade300), // 로딩 중
      );
    }

    // 비트맵: 네트워크 또는 로컬
    return url.startsWith('http')
        ? Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _error(),
          )
        : Image.asset(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _error(),
          );
  }

  Widget _error() => Container(
        color: Colors.grey.shade300,
        alignment: Alignment.center,
        child: const Icon(Icons.image_not_supported, size: 40),
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _buildImage(ad.imageUrl), // ← SVG·비트맵 자동 판별
          Container(color: Colors.black38), // 어둡게 오버레이
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                ad.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
