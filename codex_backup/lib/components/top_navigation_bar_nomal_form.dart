import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '/function/back_act_btn.dart'; // BackActButton import

class TopNavigationBarNomalForm extends StatelessWidget {
  final String title;
  final VoidCallback? onBack; // ??추�?

  const TopNavigationBarNomalForm({
    Key? key,
    required this.title,
    this.onBack, // ???�택??콜백
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 10.w, top: 12.h, right: 10.w),
          child: Row(
            children: [
              BackActButton(onPressed: onBack), // ???�정??BackActButton
              SizedBox(width: 10.w),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'NotoSansKR',
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 4.h),
        Container(height: 1.h, color: Colors.black),
      ],
    );
  }
}
