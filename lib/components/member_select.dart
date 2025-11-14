import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class MemberTypeSelector extends StatefulWidget {
  final String personalText;
  final String businessText;
  final Function(bool isPersonal)? onSelectionChanged;
  final double horizontalPadding;
  final double buttonMargin;
  final double svgHeight; // 세로 크기 조정용 파라미터

  const MemberTypeSelector({
    Key? key,
    required this.personalText,
    required this.businessText,
    this.onSelectionChanged,
    this.horizontalPadding = 25,
    this.buttonMargin = 0.0,
    this.svgHeight = 75, // 기본값
  }) : super(key: key);

  @override
  State<MemberTypeSelector> createState() => _MemberTypeSelectorState();
}

class _MemberTypeSelectorState extends State<MemberTypeSelector> {
  bool _isPersonalSelected = true;

  void _toggle(bool isPersonal) {
    setState(() {
      _isPersonalSelected = isPersonal;
      widget.onSelectionChanged?.call(isPersonal);
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalWidth =
        MediaQuery.of(context).size.width - (widget.horizontalPadding * 2);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
      child: Stack(
        children: [
          Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..scale(_isPersonalSelected ? -1.0 : 1.0, 1.0),
            child: CustomPaint(
              size: Size(totalWidth, widget.svgHeight.h), // 가로·세로 크기
              painter: _MemberTabBarPainter(
                  color: Color(0xFFEAB349), strokeWidth: 2),
            ),
          ),
          // Positioned.fill 부분
          Positioned.fill(
            top: 0.h, // ✅ 텍스트 위쪽 간격
            bottom: 0.h, // ✅ 텍스트 아래쪽 간격
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _toggle(true),
                    child: Center(
                      child: Text(
                        widget.personalText,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16.sp,
                          color: _isPersonalSelected
                              ? Color(0xFFEAB349)
                              : Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _toggle(false),
                    child: Center(
                      child: Text(
                        widget.businessText,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16.sp,
                          color: !_isPersonalSelected
                              ? Color(0xFFEAB349)
                              : Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}

class _MemberTabBarPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  _MemberTabBarPainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final path = Path();

    // M0 79 (비율로 계산)
    path.moveTo(0, size.height * 0.79);

    // H250
    path.lineTo(size.width * 0.5, size.height * 0.79);

    // Q262.5 79 262.5 74
    path.quadraticBezierTo(
      size.width * 0.525,
      size.height * 0.79,
      size.width * 0.525,
      size.height * 0.74,
    );

    // V46 (세로선 길이 여기서 조절 가능)
    path.lineTo(size.width * 0.525, size.height * 0.30);

    // Q262.5 41 275 41
    path.quadraticBezierTo(
      size.width * 0.525,
      size.height * 0.25,
      size.width * 0.55,
      size.height * 0.25,
    );

    // H500
    path.lineTo(size.width, size.height * 0.25);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
