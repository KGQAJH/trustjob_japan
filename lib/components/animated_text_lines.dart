import 'package:flutter/material.dart';

class AnimatedTextLines extends StatefulWidget {
  final List<String> lines;
  final double fontSize;
  final Color color;
  final FontWeight fontWeight;
  final Duration delayPerLine;
  final TextAlign textAlign; // 수정 전: Align


  const AnimatedTextLines({
    super.key,
    required this.lines,
    this.fontSize = 22,
    this.color = const Color(0xFF7851A9),
    this.fontWeight = FontWeight.w700,
    this.delayPerLine = const Duration(milliseconds: 300),
    this.textAlign = TextAlign.left,
  });

  @override
  State<AnimatedTextLines> createState() => _AnimatedTextLinesState();
}

class _AnimatedTextLinesState extends State<AnimatedTextLines> with TickerProviderStateMixin {
  late final List<AnimationController> _controllers;
  late final List<Animation<Offset>> _animations;

  @override
  void initState() {
    super.initState();

    _controllers = List.generate(widget.lines.length, (i) {
      return AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 600),
      );
    });

    _animations = _controllers.map((controller) {
      return Tween<Offset>(
        begin: const Offset(0, -0.3),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: controller, curve: Curves.easeOut));
    }).toList();

    _startAnimations();
  }

  void _startAnimations() async {
    for (int i = 0; i < _controllers.length; i++) {
      await Future.delayed(widget.delayPerLine);
      _controllers[i].forward();
    }
  }

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // crossAxisAlignment 결정
    CrossAxisAlignment alignment;
    switch (widget.textAlign) {
      case TextAlign.center:
        alignment = CrossAxisAlignment.center;
        break;
      case TextAlign.right:
      case TextAlign.end:
        alignment = CrossAxisAlignment.end;
        break;
      default:
        alignment = CrossAxisAlignment.start;
    }

    return Column(
      crossAxisAlignment: alignment,
      children: List.generate(widget.lines.length, (i) {
        return SlideTransition(
          position: _animations[i],
          child: FadeTransition(
            opacity: _controllers[i].drive(CurveTween(curve: Curves.easeIn)),
            child: Text(
              widget.lines[i],
              textAlign: widget.textAlign,
              style: TextStyle(
                fontSize: widget.fontSize,
                color: widget.color,
                fontWeight: widget.fontWeight,
                height: 1.5,
              ),
            ),
          ),
        );
      }),
    );
  }
}
