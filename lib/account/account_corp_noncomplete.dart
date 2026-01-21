import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../components/top_nv_account.dart';
import '../components/animated_text_lines.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'account_fold_scope.dart';

class AccountCorpNonComplete extends StatefulWidget {
  const AccountCorpNonComplete({super.key});

  @override
  State<AccountCorpNonComplete> createState() => _AccountCorpNonCompleteState();
}

class _AccountCorpNonCompleteState extends State<AccountCorpNonComplete> {
  bool showTapAct = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // currentUserType 설정
    _setCurrentUserType();

    // 1초 간격으로 tap/tap_act 전환
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        showTapAct = !showTapAct;
      });
    });
  }

  // 회사 회원가입 완료 시 currentUserType 설정
  Future<void> _setCurrentUserType() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currentUserType', 'corp');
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
              highlightedStep: 6, // 현재 6단계
              totalSteps: 6, // 전체 6단계
              showBackButton: false, // 백 버튼 숨김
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
                        SizedBox(height: 100.h),
                        SvgPicture.asset(
                          'assets/icon_img/account/complete.svg',
                          width: 180.w,
                          height: 180.h,
                        ),
                        SizedBox(height: 20.h),
                        // ✅ 메시지 변경: 미인증 상태 알림
                        AnimatedTextLines(
                          lines: [
                            '가입이 완료되었습니다! 🎉',
                            '사업자등록증 인증이 필요합니다.',
                            '',
                            '내 정보에서',
                            '사업자등록증을 등록해주세요!',
                          ],
                          fontSize: 20.sp,
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 100.h),
                        Stack(
                          alignment: Alignment.centerRight,
                          children: [
                            GestureDetector(
                              onTap: () {
                                // ✅ 로그인 페이지로 이동
                                Navigator.pushNamedAndRemoveUntil(
                                    context, '/login', (route) => false);
                              },
                              child: DashedBorderContainer(
                                child: Row(
                                  children: [
                                    SvgPicture.asset(
                                        'assets/icon_img/account/edit_profile.svg',
                                        width: 45.w,
                                        height: 45.h),
                                    SizedBox(width: 10.w),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // ✅ 버튼 텍스트 변경
                                          Text('로그인 페이지로 이동',
                                              style: TextStyle(
                                                  fontSize: 15.sp,
                                                  fontWeight: FontWeight.bold)),
                                          SizedBox(height: 4),
                                          Text('로그인하여 서비스를 이용해보세요!',
                                              style: TextStyle(
                                                  fontSize: 13.sp,
                                                  color: Colors.black54)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: SvgPicture.asset(
                                showTapAct
                                    ? 'assets/icon_img/account/tap_act.svg'
                                    : 'assets/icon_img/account/tap.svg',
                                width: 45.w,
                                height: 45.h,
                              ),
                            ),
                          ],
                        ),

                        // ✅ 회원 탈퇴 박스 제거 (미인증 상태에서는 제공하지 않음)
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
