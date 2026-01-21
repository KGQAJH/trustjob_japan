import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../components/top_nv_account.dart';
import '../components/animated_text_lines.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../input_data/corp/0_upload_shape.dart'; // ✅ 추가
import '../login.dart'; // ✅ 추가
import '../main_container.dart'; // ✅ 데일리 탭 이동을 위해 추가
import 'account_fold_scope.dart';

class AccountCorpComplete extends StatefulWidget {
  const AccountCorpComplete({super.key});

  @override
  State<AccountCorpComplete> createState() => _AccountCorpCompleteState();
}

class _AccountCorpCompleteState extends State<AccountCorpComplete> {
  bool showTapAct = false;
  Timer? _timer;
  int _proofOk = 0; // ✅ proof_ok 값 저장

  @override
  void initState() {
    super.initState();
    // ✅ 회원가입 완료 시 자동으로 데일리 탭으로 이동
    _navigateToDaily();
  }

  // ✅ 데일리 탭으로 자동 이동
  Future<void> _navigateToDaily() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currentUserType', 'corp');
    await prefs.setBool('isLoggedIn', true);

    if (!mounted) return;

    // 2초 후 자동 이동 (애니메이션 확인 시간)
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const MainContainer(
          currentUserType: 'corp',
          initialIndex: 0, // 데일리 탭
        ),
      ),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AccountFoldScope(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            TopNavigationAccount(
              title: "",
              highlightedStep: 6, // 현재 2단계 (0~totalSteps)
              totalSteps: 6, // 전체 5단계
              showBackButton: false, // 백 버튼 보이게
              onBack: () {
                Navigator.pop(context);
              },
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24.w),
                    child: Column(
                      children: [
                        SizedBox(height: 100.h), // 대략 12%
                      SvgPicture.asset(
                        'assets/icon_img/account/complete.svg',
                        width: 180.w,
                        height: 180.h,
                      ),
                      SizedBox(height: 20.h),
                      AnimatedTextLines(
                        lines: [
                          '반가워요! 🎉',
                          '회원가입이 완료되었습니다!',
                          '잠시 후 메인으로 이동합니다.',
                        ],
                        fontSize: 20.sp,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 10.h), // 마지막 여백
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  }
}

class DashedBorderContainer extends StatelessWidget {
  final Widget child;
  final double strokeWidth;
  final Color color;
  final double radius;
  final double dashWidth;
  final double dashSpace;

  const DashedBorderContainer({
    super.key,
    required this.child,
    this.strokeWidth = 1,
    this.color = const Color(0xFF7851A9),
    this.radius = 12,
    this.dashWidth = 5,
    this.dashSpace = 3,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: color,
        strokeWidth: strokeWidth,
        radius: radius,
        dashWidth: dashWidth,
        dashSpace: dashSpace,
      ),
      child: Container(
        padding: EdgeInsets.all(16.r),
        child: child,
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double radius;
  final double dashWidth;
  final double dashSpace;

  _DashedBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
    required this.dashWidth,
    required this.dashSpace,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );

    final path = Path()..addRRect(rect);
    final metrics = path.computeMetrics();

    for (final metric in metrics) {
      double distance = 0;
      while (distance < metric.length) {
        final segment = metric.extractPath(
          distance,
          distance + dashWidth,
        );
        canvas.drawPath(segment, paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
