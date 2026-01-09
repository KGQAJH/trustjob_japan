import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '/function/back_act_btn.dart';

class TopNavigationAccount extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final int highlightedStep; // 현재 단계 (0 ~ totalSteps)
  final int totalSteps; // 총 단계 개수 (기본값 5)
  final bool showBackButton; // 백 버튼 노출 여부

  const TopNavigationAccount({
    Key? key,
    required this.title,
    this.onBack,
    this.highlightedStep = 0,
    this.totalSteps = 5,
    this.showBackButton = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding ? media.viewPadding.top : baseTopPadding;

    return Column(
      children: [
        // 🔹 상단 네비게이션
        Padding(
          padding: EdgeInsets.only(left: 0, top: dynamicTopPadding, right: 10.w),
          child: Row(
            children: [
              // ✅ showBackButton에 관계없이 높이는 유지, 버튼만 조건부 표시
              SizedBox(
                width: showBackButton ? null : 0,
                child: showBackButton ? BackActButton(onPressed: onBack) : SizedBox(height: 40.h),
              ),
              SizedBox(width: showBackButton ? 8.w : 0),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: 10.w),
                  child: Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'NotoSansKR',
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFEAB349),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 4.h),

        // 🔹 진행도 바
        SizedBox(
          height: 3.h,
          width: double.infinity,
          child: Stack(
            children: [
              // 회색 전체 배경
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(3.r),
                ),
              ),
              // 진행된 부분
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: totalSteps > 0
                    ? (highlightedStep / totalSteps).clamp(0.0, 1.0)
                    : 0.0,
                child: Container(
                  decoration: BoxDecoration(
                    color: Color(0xFFEAB349),
                    borderRadius: BorderRadius.circular(3.r),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
