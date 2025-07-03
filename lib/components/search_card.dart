// big_ads.dart
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart'; // ← SVG 렌더링 패키지 추가

/// 광고 데이터 모델 (필요 시 실제 API 데이터로 교체)
class SearchCard {
  final String imageUrl;
  final String title;
  const SearchCard({required this.imageUrl, required this.title});
}

/// ▶ 예시용 목업 데이터 4개
const List<SearchCard> _mockAds = [
  SearchCard(imageUrl: 'assets/ads/card/ad_1.svg', title: 'VIP 모임'),
  SearchCard(imageUrl: 'assets/ads/card/ad_2.svg', title: '우리동네'),
  SearchCard(imageUrl: 'assets/ads/card/ad_3.svg', title: '서치 3'),
  SearchCard(imageUrl: 'assets/ads/card/ad_4.svg', title: '서치 4'),
];

/// 🚀 카드 탭 시 실행될 콜백 타입
typedef AdTapCallback = void Function(SearchCard ad);

/// 📱 한 줄(가로)로 ¼ 크기 카드들을 스와이프해서 볼 수 있는 위젯
class BigAdsCarousel extends StatelessWidget {
  const BigAdsCarousel({
    Key? key,
    this.ads = _mockAds,
    this.onAdTap,
  }) : super(key: key);
  final List<SearchCard> ads; // ← 추후 API 데이터 주입 가능
  /// 탭 이벤트 콜백
  final AdTapCallback? onAdTap;

  @override
  Widget build(BuildContext context) {
    final double cardW = MediaQuery.of(context).size.width / 4; // ¼ 크기
    const double cardH = 120; // 높이 고정

    return SizedBox(
      height: cardH,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemCount: ads.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => onAdTap?.call(ads[i]), // 👈 탭 이벤트 전달
          child: SizedBox(
            width: cardW,
            height: cardH,
            child: _AdCard(ads[i]),
          ),
        ),
      ),
    );
  }
}

/// 실제 카드 UI
class _AdCard extends StatelessWidget {
  const _AdCard(this.ad);
  final SearchCard ad;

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
