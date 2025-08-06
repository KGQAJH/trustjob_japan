import 'dart:ui';
import 'dart:math';
import 'package:flutter/material.dart';

class StatusPainter extends CustomPainter {
  final Map<String, double> categoryScores;

  StatusPainter(this.categoryScores);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 3;
    final angleStep = 2 * pi / categoryScores.length;

    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.blue.withAlpha((255 * 0.3).toInt())
      ..strokeWidth = 1;

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.black.withAlpha((255 * 0.5).toInt());

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.black
      ..strokeWidth = 2;

    // 격자 그리기
    for (int i = 1; i <= 4; i++) {
      final currentRadius = radius * (i / 4);
      final points = List.generate(categoryScores.length, (index) {
        final angle = angleStep * index - pi / 2;
        return Offset(
          center.dx + currentRadius * cos(angle),
          center.dy + currentRadius * sin(angle),
        );
      });
      final path = Path()..addPolygon(points, true);
      canvas.drawPath(path, gridPaint);
    }

    // 사용자 값에 따른 다각형 그리기
    final categoryPoints = List.generate(categoryScores.length, (index) {
      final angle = angleStep * index - pi / 2;
      final value = categoryScores.values.elementAt(index) / 2;
      return Offset(
        center.dx + radius * value * cos(angle),
        center.dy + radius * value * sin(angle),
      );
    });

    final categoryPath = Path()..addPolygon(categoryPoints, true);
    canvas.drawPath(categoryPath, fillPaint);
    canvas.drawPath(categoryPath, borderPaint);

    // 카테고리 라벨 추가
    categoryScores.keys.toList().asMap().forEach((index, label) {
      final angle = angleStep * index - pi / 2;
      final labelRadius = radius + 20;
      final dx = center.dx + labelRadius * cos(angle);
      final dy = center.dy + labelRadius * sin(angle);

      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(fontSize: 12, color: Colors.black),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      textPainter.paint(canvas,
          Offset(dx - textPainter.width / 2, dy - textPainter.height / 2));
    });
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}
