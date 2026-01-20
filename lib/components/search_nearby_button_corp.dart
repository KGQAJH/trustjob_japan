import 'package:flutter/material.dart';
import 'package:trustjob/search_main_page.dart';

/// 주변 검색으로 이동 버튼
///
/// • 기존 광고 카드(폭:가로 2칸, childAspectRatio=0.50)의 **높이를 2 배**로 계산해 만듭니다.
/// • 배경은 흰색, 테두리 검은색(2 px)
/// • 가운데에 지도 아이콘, 아래에 "주변 검색으로 이동" 텍스트
/// • 탭하면 `SearchType()` 페이지로 `Navigator.push`
class SearchNearbyButtonCorp extends StatelessWidget {
  const SearchNearbyButtonCorp({Key? key}) : super(key: key);

  /// 아이콘 경로 (프로젝트에 복사한 PNG 혹은 SVG)
  static const _iconAsset = 'assets/daily/near_map.webp';

  /// 광고 카드와 동일한 계산식:
  ///   crossAxisCount = 2,  mainAxisSpacing = 10,  childAspectRatio = 0.50
  double _calculateButtonHeight(double screenWidth) {
    const hPad = 10; // match_card_all_list 좌·우 padding
    const spacing = 10; // 카드 사이 간격
    const ratio = 0.50; // childAspectRatio (W/H)

    final cardWidth = (screenWidth - hPad * 2 - spacing) / 2;
    final cardHeight = cardWidth / ratio;
    return cardHeight * 0.5; // ← 2 배
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final buttonH = _calculateButtonHeight(screenW);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => const SearchMainPage(
                  currentUserType: 'corp',
                  initialTabIndex: 0, // 근처 탭
                )),
      ),
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: Colors.grey,
          strokeWidth: 2,
          borderRadius: 12,
          dashWidth: 5,
          dashSpace: 3,
        ),
        child: Container(
          height: buttonH,
          width: double.infinity, // 2칸 모두 차지
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: buttonH * 0.45 * 1.5,
                child: Image.asset(_iconAsset, fit: BoxFit.contain),
              ),
              const SizedBox(height: 12),
              const Text(
                '주변에 인재들이 있는지 찾아볼까요!?',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 점선 테두리를 그리는 CustomPainter
class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double borderRadius;
  final double dashWidth;
  final double dashSpace;

  _DashedBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.borderRadius,
    required this.dashWidth,
    required this.dashSpace,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final path = Path();
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(borderRadius),
    );

    // RRect를 Path로 변환
    path.addRRect(rect);

    // 점선 그리기
    final dashPath = _createDashedPath(path, dashWidth, dashSpace);
    canvas.drawPath(dashPath, paint);
  }

  Path _createDashedPath(Path source, double dashWidth, double dashSpace) {
    final Path dest = Path();
    for (final metric in source.computeMetrics()) {
      double distance = 0.0;
      bool draw = true;
      while (distance < metric.length) {
        final double length = draw ? dashWidth : dashSpace;
        if (distance + length > metric.length) {
          if (draw) {
            dest.addPath(
              metric.extractPath(distance, metric.length),
              Offset.zero,
            );
          }
          break;
        }
        if (draw) {
          dest.addPath(
            metric.extractPath(distance, distance + length),
            Offset.zero,
          );
        }
        distance += length;
        draw = !draw;
      }
    }
    return dest;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
