import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '/function/back_act_btn.dart'; // BackActButton import

class TopNavigationBarNomalForm extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final bool isScrolled; // Scroll state for gradient effect

  const TopNavigationBarNomalForm({
    Key? key,
    required this.title,
    this.onBack,
    this.isScrolled = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding ? media.viewPadding.top : baseTopPadding;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(
            color: Color.fromARGB(77, 234, 179, 73),
            width: 1.0,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Color.fromARGB(77, 234, 179, 73),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      height: dynamicTopPadding + 40.h, // 높이 조정
      child: Padding(
        padding: EdgeInsets.only(
          left: 10.w,
          top: dynamicTopPadding,
          right: 10.w,
        ),
        child: Row(
          children: [
            if (onBack != null)
              SizedBox(
                width: 40.w,
                child: BackActButton(onPressed: onBack),
              )
            else
              SizedBox(width: 12.w), // 백 버튼이 없을 때 좌측 공백
            SizedBox(width: 8.w),
            Text(
              title,
              style: TextStyle(
                fontFamily: 'NotoSansKR',
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: Color.fromARGB(255, 234, 179, 73),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
