import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
    padding: const EdgeInsets.symmetric(horizontal: 40),
    child: SizedBox(
      height: 44,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(asset, width: iconSize, height: iconSize),
            const SizedBox(width: 8),
            Text(
              text,
              style: TextStyle(
                fontSize: 14,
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
