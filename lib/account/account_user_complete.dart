import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../components/top_nv_account.dart';
import '../components/animated_text_lines.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../input_data/user/0_upload_shape.dart'; // ✅ 추가
import '../login.dart'; // ✅ 추가

class AccountUserComplete extends StatefulWidget {
  const AccountUserComplete({super.key});

  @override
  State<AccountUserComplete> createState() => _AccountUserCompleteState();
}

class _AccountUserCompleteState extends State<AccountUserComplete> {
  bool showTapAct = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // 1초 간격으로 tap/tap_act 전환
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        showTapAct = !showTapAct;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TopNavigationAccount(
            title: "",
            highlightedStep: 5, // 현재 2단계 (0~totalSteps)
            totalSteps: 5, // 전체 5단계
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
                          '콘텐츠 이용을 위해서',
                          '프로필 등록이 필요합니다!',
                        ],
                        fontSize: 20.sp,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 100.h), // 대략 12%
                      Stack(
                        alignment: Alignment.centerRight,
                        children: [
                          GestureDetector(
                            onTap: () async {
                              // ✅ userId 가져오기
                              final prefs =
                                  await SharedPreferences.getInstance();
                              final userId = prefs.getString('userId') ?? '';

                              if (!mounted) return;
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      UserCareerImage(userId: userId),
                                ),
                              );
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
                                        Text('프로필 등록',
                                            style: TextStyle(
                                                fontSize: 15.sp,
                                                fontWeight: FontWeight.bold)),
                                        SizedBox(height: 4),
                                        Text('프로필 정보를 입력하고 사잇을 이용해보세요!',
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

                      SizedBox(height: 20.h), // 대략 12%
                      // ✅ 로그인 화면으로 이동 박스
                      GestureDetector(
                        onTap: () {
                          // ✅ 로그인 페이지로 이동
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen()),
                            (route) => false,
                          );
                        },
                        child: DashedBorderContainer(
                          color: const Color(0xFF7851A9),
                          child: Row(
                            children: [
                              SvgPicture.asset(
                                  'assets/icon_img/account/edit_profile.svg',
                                  width: 45.w,
                                  height: 45.h),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('로그인 화면으로',
                                        style: TextStyle(
                                            fontSize: 15.sp,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black)),
                                    SizedBox(height: 4),
                                    Text('로그인 화면으로 이동합니다.',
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

                      SizedBox(height: 10.h), // 마지막 여백
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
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
