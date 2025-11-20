import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../components/top_nv_account.dart';
import '../components/animated_text_lines.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../input_data/corp/corp_career_input_0.dart'; // ✅ 추가
import '../login.dart'; // ✅ 추가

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
    // currentUserType 설정 및 proof_ok 로드
    _setCurrentUserType();
    _loadProofOk();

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
    print('✅ 회사 회원가입 완료 - currentUserType: corp 설정됨');
  }

  // ✅ proof_ok 값 로드
  Future<void> _loadProofOk() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _proofOk = prefs.getInt('proof_ok') ?? 0;
    });
    print('✅ proof_ok 값 로드: $_proofOk');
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
                              // ✅ proof_ok가 2 이상이면 corp_career_input_0으로, 아니면 기본 프로필로
                              if (_proofOk >= 2) {
                                // ✅ corpId 가져오기
                                final prefs =
                                    await SharedPreferences.getInstance();
                                final corpId = prefs.getString('corpId') ?? '';

                                if (!mounted) return;
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        CorpCareerImage(corpId: corpId),
                                  ),
                                );
                              } else {
                                Navigator.pushNamed(
                                    context, '/account/profile');
                              }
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
                                        Text('업체 정보를 입력하고 사잇을 이용해보세요!',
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
