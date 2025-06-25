import 'dart:math';
import 'package:flutter/material.dart';

/// 퍼져 나가는 원이 “주변 탐색” 느낌을 주는 레이더-로더
class SearchingRadarLoader extends StatefulWidget {
  const SearchingRadarLoader(
      {super.key, this.size = 120, this.color = Colors.blue});

  final double size; // 전체 정사각형 한 변
  final Color color; // 기본 색

  @override
  State<SearchingRadarLoader> createState() => _SearchingRadarLoaderState();
}

class _SearchingRadarLoaderState extends State<SearchingRadarLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))
        ..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => CustomPaint(
          painter: _RadarPainter(
            progress: _ctrl.value,
            color: widget.color,
          ),
        ),
      ),
    );
  }
}

/// 실제 원 그리기
class _RadarPainter extends CustomPainter {
  _RadarPainter({required this.progress, required this.color});

  final double progress; // 0 → 1
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width / 2;

    // 3개의 원이 일정 간격으로 퍼져 나가도록
    for (int i = 0; i < 3; i++) {
      final p = (progress + i / 3) % 1; // 0~1 구간 이동
      final radius = maxR * p; // 확장 비율
      final alpha = (1 - p) * 0.8; // 끝으로 갈수록 투명
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = color.withOpacity(alpha);

      canvas.drawCircle(center, radius, paint);
    }

    // 가운데 고정 원
    final dot = Paint()..color = color;
    canvas.drawCircle(center, 6, dot);

    // 스캔 바(호) - 회전
    final sweep = pi / 3;
    final start = (-pi / 2) + progress * 2 * pi;
    final scanPaint = Paint()
      ..shader = SweepGradient(
        startAngle: start,
        endAngle: start + sweep,
        colors: [color.withOpacity(0.6), Colors.transparent],
      ).createShader(Rect.fromCircle(center: center, radius: maxR))
      ..style = PaintingStyle.stroke
      ..strokeWidth = maxR;

    canvas.drawCircle(center, maxR * 0.75, scanPaint);
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) => old.progress != progress;
}
