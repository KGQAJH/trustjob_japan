import 'package:flutter/material.dart';
import 'dart:math';

/// 무지개색 원형 로딩 링 위젯
/// 프로필 사진 주변에 무지개 그라데이션이 12시 방향부터 시계방향으로 회전
class RainbowLoadingRing extends StatefulWidget {
  final Widget child; // 중앙에 표시할 위젯 (프로필 사진)
  final double size; // 링의 크기 (기본 200)
  final double strokeWidth; // 링의 두께 (기본 8)

  const RainbowLoadingRing({
    Key? key,
    required this.child,
    this.size = 200,
    this.strokeWidth = 8,
  }) : super(key: key);

  @override
  State<RainbowLoadingRing> createState() => _RainbowLoadingRingState();
}

class _RainbowLoadingRingState extends State<RainbowLoadingRing>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(); // 무한 반복
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // 중앙 위젯 (프로필 사진)
        widget.child,

        // 무지개 로딩 링 (블러 효과)
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Stack(
              alignment: Alignment.center,
              children: [
                // 첫 번째 레이어 (블러 효과 - 강함)
                Opacity(
                  opacity: 0.4,
                  child: CustomPaint(
                    size: Size(widget.size + 20, widget.size + 20),
                    painter: RainbowCircularPainter(
                      progress: _controller.value,
                      strokeWidth: widget.strokeWidth * 3,
                      blur: true,
                    ),
                  ),
                ),
                // 두 번째 레이어 (블러 효과 - 중간)
                Opacity(
                  opacity: 0.6,
                  child: CustomPaint(
                    size: Size(widget.size + 10, widget.size + 10),
                    painter: RainbowCircularPainter(
                      progress: _controller.value,
                      strokeWidth: widget.strokeWidth * 2,
                      blur: true,
                    ),
                  ),
                ),
                // 세 번째 레이어 (선명한 링)
                CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: RainbowCircularPainter(
                    progress: _controller.value,
                    strokeWidth: widget.strokeWidth,
                    blur: false,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// 무지개 원형 진행바 Painter
class RainbowCircularPainter extends CustomPainter {
  final double progress; // 0.0 ~ 1.0
  final double strokeWidth;
  final bool blur; // 블러 효과 적용 여부

  // 무지개 7색 정의
  static const List<Color> rainbowColors = [
    Color(0xFFFF0000), // Red
    Color(0xFFFF7F00), // Orange
    Color(0xFFFFFF00), // Yellow
    Color(0xFF00FF00), // Green
    Color(0xFF0000FF), // Blue
    Color(0xFF4B0082), // Indigo
    Color(0xFF9400D3), // Violet
  ];

  RainbowCircularPainter({
    required this.progress,
    this.strokeWidth = 8.0,
    this.blur = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - (strokeWidth / 2);

    // 무지개 그라데이션 생성
    final rect = Rect.fromCircle(center: center, radius: radius);
    final gradient = SweepGradient(
      colors: [...rainbowColors, rainbowColors[0]], // 순환을 위해 첫 색상 추가 (8개)
      stops: [0.0, 0.14, 0.28, 0.43, 0.57, 0.71, 0.86, 1.0], // 8개로 맞춤
      startAngle: -pi / 2, // 12시 방향부터 시작
      transform: GradientRotation(2 * pi * progress), // 회전 애니메이션
    );

    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // 블러 효과 적용
    if (blur) {
      paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
    }

    // 원형 진행바 그리기 (전체 원)
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant RainbowCircularPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
