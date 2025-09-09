import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// OCR 추출 중에 표시할 컬러 블러 동그라미 배경.
/// - 빨강/노랑/파랑 계열을 기본값으로 비규칙적 이동(부드러운 왕복)
/// - ignorePointer 처리로 UI 입력 방해 없음
/// - Stack 최상단에 깔아두고, 중앙에 로더(예: CircularProgressIndicator) 조합 추천
class AnimatedBlurBlobs extends StatefulWidget {
  const AnimatedBlurBlobs({
    super.key,
    this.blobCount = 5,
    this.maxRadius = 160,
    this.minRadius = 80,
    this.speed = 0.6, // 전체 속도 스케일
    this.colors,
    this.blurSigma = 50,
  });

  final int blobCount;
  final double maxRadius;
  final double minRadius;
  final double speed;
  final List<Color>? colors; // null이면 기본 팔레트 사용
  final double blurSigma;

  @override
  State<AnimatedBlurBlobs> createState() => _AnimatedBlurBlobsState();
}

class _AnimatedBlurBlobsState extends State<AnimatedBlurBlobs>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_Blob> _blobs;
  final _rand = Random();

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat(reverse: true);

    final palette = widget.colors ??
        [
          const Color(0xFFFF4D4F), // red-ish
          const Color(0xFFFFC53D), // yellow-ish
          const Color(0xFF40A9FF), // blue-ish
          const Color(0xFF73D13D), // green-ish (살짝)
          const Color(0xFF9254DE), // purple-ish (살짝)
        ];

    _blobs = List.generate(widget.blobCount, (i) {
      final r = _rand.nextDouble();
      final baseRadius =
          lerpDouble(widget.minRadius, widget.maxRadius, r) ?? widget.minRadius;
      final color = palette[i % palette.length].withOpacity(0.65);

      // 위치/방향/진폭/위상 무작위
      return _Blob(
        color: color,
        baseRadius: baseRadius,
        dx: _rand.nextDouble(),
        dy: _rand.nextDouble(),
        vx: (_rand.nextDouble() * 2 - 1) * 0.003 * widget.speed,
        vy: (_rand.nextDouble() * 2 - 1) * 0.003 * widget.speed,
        amp: 0.12 + _rand.nextDouble() * 0.18,
        phase: _rand.nextDouble() * pi * 2,
      );
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: true,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return CustomPaint(
            painter: _BlobsPainter(
              progress: _ctrl.value,
              blobs: _blobs,
              blurSigma: widget.blurSigma,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _Blob {
  _Blob({
    required this.color,
    required this.baseRadius,
    required this.dx,
    required this.dy,
    required this.vx,
    required this.vy,
    required this.amp,
    required this.phase,
  });

  final Color color;
  final double baseRadius;
  double dx; // 0~1 비율 위치
  double dy; // 0~1 비율 위치
  final double vx; // 속도 x
  final double vy; // 속도 y
  final double amp; // 진폭
  final double phase;
}

class _BlobsPainter extends CustomPainter {
  _BlobsPainter({
    required this.progress,
    required this.blobs,
    required this.blurSigma,
  });

  final double progress; // 0~1 왕복 애니메이션
  final List<_Blob> blobs;
  final double blurSigma;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 배경을 아주 옅은 색으로 깔아 잔상 느낌
    final bgPaint = Paint()..color = Colors.white.withOpacity(0.0);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    for (final b in blobs) {
      // 왕복 + 위상차 + 진폭으로 비규칙 감 조절
      final t = (sin((progress * 2 * pi) + b.phase) * b.amp);
      final x = (b.dx + t + progress * b.vx).clamp(-0.1, 1.1) * w;
      final y = (b.dy - t + progress * b.vy).clamp(-0.1, 1.1) * h;

      final paint = Paint()
        ..color = b.color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);

      final radius = b.baseRadius.w; // ScreenUtil 반영
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BlobsPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.blobs != blobs;
  }
}
