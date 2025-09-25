import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// SNS 로그인 버튼 공통 위젯 함수
Widget snsLoginButton({
  required String asset,
  required String text,
  required Color backgroundColor,
  required Color textColor,
  required VoidCallback onPressed,
  double iconSize = 24, // ← 아이콘 크기 조절 가능
}) {
  return Padding(
    padding: EdgeInsets.symmetric(horizontal: 40.w),
    child: SizedBox(
      height: 44.h,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6.r)),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(asset, width: iconSize.w, height: iconSize.h),
            SizedBox(width: 8.w),
            Text(
              text,
              style: TextStyle(
                fontSize: 14.sp,
                color: textColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
