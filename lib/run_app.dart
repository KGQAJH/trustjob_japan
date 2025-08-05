import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:async';
import 'main.dart';

class SplashStoryPage extends StatefulWidget {
  @override
  _SplashStoryPageState createState() => _SplashStoryPageState();
}

class _SplashStoryPageState extends State<SplashStoryPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..forward().whenComplete(() {
        Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const AppEntryScreen()));
      });

    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  final Color mainColor = Colors.black;
  final Color textColor = Colors.white;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: mainColor,
      body: Center(
        child: AnimatedBuilder(
          animation: _progress,
          builder: (context, child) {
            double t = _progress.value;

            double offset = 30.w * t; // 사/잇 벌어짐
            double fadeOpacity = (t * 2 - 1).clamp(0.0, 1.0);
            double slideOffset = (1 - fadeOpacity) * 40.w;

            double centerX = MediaQuery.of(context).size.width / 2;

            return Stack(
              alignment: Alignment.center,
              children: [
                // '사' - 기준을 왼쪽으로 더 벌림
                Positioned(
                  left: centerX - 70.w - offset,
                  child: Text(
                    '사',
                    style: TextStyle(
                      fontSize: 64.sp,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),

                // '잇'
                Positioned(
                  left: centerX + 10.w + offset,
                  child: Text(
                    '잇',
                    style: TextStyle(
                      fontSize: 64.sp,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),

                // '람을' → 사 오른쪽
                Positioned(
                  left: centerX - 70.w - offset + 60.w - slideOffset,
                  top: MediaQuery.of(context).size.height / 2.h,
                  child: Opacity(
                    opacity: fadeOpacity,
                    child: Text(
                      '람을',
                      style: TextStyle(
                        fontSize: 25.sp,
                        fontWeight: FontWeight.w400,
                        color: textColor,
                      ),
                    ),
                  ),
                ),

                // '다' → 잇 오른쪽
                Positioned(
                  left: centerX + 10.w + offset + 60.w - slideOffset,
                  top: MediaQuery.of(context).size.height / 2.h,
                  child: Opacity(
                    opacity: fadeOpacity,
                    child: Text(
                      '다.',
                      style: TextStyle(
                        fontSize: 25.sp,
                        fontWeight: FontWeight.w400,
                        color: textColor,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
