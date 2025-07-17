import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'components/top_nv_account.dart';
import 'components/animated_text_lines.dart';



class AccountComplete extends StatefulWidget {
  const AccountComplete({super.key});

  @override
  State<AccountComplete> createState() => _AccountCompleteState();
}

class _AccountCompleteState extends State<AccountComplete> {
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
          const FixedBar(),
          TopNavigationAccount(
            title: '',
            highlightedStep: 5,
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      SizedBox(height: MediaQuery.of(context).size.height * 0.12), // 대략 12%
                      SvgPicture.asset(
                        'assets/icon_img/account/complete.svg',
                        width: 180,
                        height: 180,
                      ),
                      const SizedBox(height: 20),
                      AnimatedTextLines(
                        lines: [
                          '반가워요! 🎉',
                          '잡팅에서 제공하는 콘텐츠를 이용하시려면',
                          '프로필 등록이 필요합니다!',
                        ],
                        fontSize: 20,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: MediaQuery.of(context).size.height * 0.12), // 대략 12%
                      Stack(
                        alignment: Alignment.centerRight,
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pushNamed(context, '/account/profile'),
                            child: DashedBorderContainer(
                              child: Row(
                                children: [
                                  SvgPicture.asset('assets/icon_img/account/edit_profile.svg', width: 45, height: 45),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('프로필 등록', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                                        SizedBox(height: 4),
                                        Text('프로필 정보를 입력하고 잡팅을 이용해보세요!',
                                            style: TextStyle(fontSize: 13, color: Colors.black54)),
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
                              width: 45,
                              height: 45,
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: MediaQuery.of(context).size.height * 0.02), // 대략 12%
                      // 👇 회원 탈퇴 박스는 별도 배치
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(context, '/account/withdrawal'),
                        child: DashedBorderContainer(
                          color: Colors.red,
                          child: Row(
                            children: [
                              SvgPicture.asset('assets/icon_img/account/withdrawal.svg', width: 45, height: 45),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('회원 탈퇴',
                                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black)),
                                    SizedBox(height: 4),
                                    Text('탈퇴 신청 시 약 1~3일 정도 소요됩니다.',
                                        style: TextStyle(fontSize: 13, color: Colors.black54)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    SizedBox(height: MediaQuery.of(context).size.height * 0.10), // 마지막 여백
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
        padding: const EdgeInsets.all(16),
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

class FixedBar extends StatelessWidget {
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
