import 'package:flutter/material.dart';
import '../services/in_app_notic_and_event.dart';

/// 공지사항/이벤트 페이지로 이동하는 버튼
///
/// • SearchNearbyButton과 동일한 스타일
/// • 점선 테두리, 흰색 배경
/// • 탭하면 InAppNoticAndEvent 페이지로 이동
class NoticeEventButton extends StatelessWidget {
  final String currentUserType;

  const NoticeEventButton({
    super.key,
    required this.currentUserType,
  });

  /// 버튼 높이 계산 (SearchNearbyButton과 동일)
  double _calculateButtonHeight(double screenWidth) {
    const hPad = 10;
    const spacing = 10;
    const ratio = 0.50;

    final cardWidth = (screenWidth - hPad * 2 - spacing) / 2;
    final cardHeight = cardWidth / ratio;
    return cardHeight * 0.5;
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
          builder: (_) => InAppNoticAndEvent(
            currentUserType: currentUserType,
          ),
        ),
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
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: buttonH * 0.45 * 1.5,
                child: Icon(
                  Icons.campaign_outlined,
                  size: buttonH * 0.4,
                  color: const Color(0xFFEAB349),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '공지사항 / 이벤트 확인하기',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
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

    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Radius.circular(borderRadius),
      ));

    final dashPath = Path();
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final start = distance;
        final end = (distance + dashWidth).clamp(0, metric.length);
        dashPath.addPath(
          metric.extractPath(start, end.toDouble()),
          Offset.zero,
        );
        distance += dashWidth + dashSpace;
      }
    }

    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
