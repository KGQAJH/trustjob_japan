import 'package:flutter/material.dart';
import 'dart:math' as math;

/// 카드 왼쪽 위에 붙는 대각선 리본 (“VIP” 글자 포함)
class VipRibbon extends StatelessWidget {
  const VipRibbon({
    super.key,
    this.label = 'VIP',
    this.top = 0, // ↙ 기본값 = 카드 외부 리본
    this.left = 0,
    this.width = 40,
    this.diagonal = false, // ■ true  → 대각선(-45°)
  });
  final String label;
  final double top;
  final double left;
  final double width;
  final bool diagonal;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      child: Transform.rotate(
        angle: diagonal
            ? -math.pi / 4 // -45°
            : 0, // 0°  (가로)
        child: Container(
          width: width,
          padding: const EdgeInsets.symmetric(vertical: 4),
          color: Colors.redAccent,
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }
}
