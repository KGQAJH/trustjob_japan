import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '/function/back_act_btn.dart'; // BackActButton import

class TopNavigationBarNomalForm extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final bool isScrolled; // Scroll state for gradient effect
  final double bottomPadding;

  const TopNavigationBarNomalForm({
    Key? key,
    required this.title,
    this.onBack,
    this.isScrolled = false,
    this.bottomPadding = 0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding ? media.viewPadding.top : baseTopPadding;

    final baseColor = const Color(0xFFEAB349);

    final navBar = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: isScrolled
            ? [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : [],
      ),
      child: Padding(
        padding: EdgeInsets.only(
          left: 10.w,
          top: dynamicTopPadding,
          right: 10.w,
          bottom: bottomPadding,
        ),
        child: Row(
          children: [
            if (onBack != null)
              SizedBox(
                width: 40.w,
                child: BackActButton(onPressed: onBack),
              )
            else
              SizedBox(width: 8.w), // 백 버튼이 없을 때 좌측 공백
            SizedBox(width: 8.w),
            Text(
              title,
              style: TextStyle(
                fontFamily: 'NotoSansKR',
                fontSize: 23.sp,
                fontWeight: FontWeight.bold,
                color: baseColor,
              ),
            ),
          ],
        ),
      ),
    );

    return Stack(
      children: [
        navBar,
        if (isScrolled)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 8.h,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    baseColor,
                    baseColor.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
