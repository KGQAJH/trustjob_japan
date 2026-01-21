import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '/function/back_act_btn.dart'; // BackActButton import

class TopNavigationBarNomalForm extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final bool isScrolled; // Scroll state for gradient effect
  final double bottomPadding;
  final int? currentStep; // 현재 단계 (1부터 시작)
  final int? totalSteps; // 전체 단계 수

  const TopNavigationBarNomalForm({
    Key? key,
    required this.title,
    this.onBack,
    this.isScrolled = false,
    this.bottomPadding = 0,
    this.currentStep,
    this.totalSteps,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding ? media.viewPadding.top : baseTopPadding;

    final baseColor = const Color(0xFFEAB349);

    // 프로그레스 바 표시 여부
    final bool showProgress = currentStep != null && totalSteps != null && totalSteps! > 0;
    final double progress = showProgress ? (currentStep! / totalSteps!) : 0.0;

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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center, // ✅ 세로 중앙 정렬 명시
              children: [
                if (onBack != null)
                  SizedBox(
                    width: 40.w,
                    height: 40.h, // ✅ 높이 명시
                    child: BackActButton(onPressed: onBack),
                  )
                else
                  SizedBox(width: 8.w, height: 40.h), // ✅ 백 버튼 없을 때도 동일한 높이 유지
                SizedBox(width: 8.w),
                Expanded(
                  child: SizedBox(
                    height: 40.h, // ✅ 텍스트 영역 높이 고정
                    child: Align(
                      alignment: Alignment.centerLeft, // ✅ 세로 중앙, 가로 왼쪽 정렬
                      child: Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'NotoSansKR',
                          fontSize: 23.sp,
                          fontWeight: FontWeight.bold,
                          color: baseColor,
                        ),
                      ),
                    ),
                  ),
                ),
                // 단계 표시 텍스트
                if (showProgress)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: baseColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Text(
                      '$currentStep / $totalSteps',
                      style: TextStyle(
                        fontFamily: 'NotoSansKR',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: baseColor,
                      ),
                    ),
                  ),
              ],
            ),
            // 프로그레스 바
            if (showProgress) ...[
              SizedBox(height: 12.h),
              Container(
                margin: EdgeInsets.symmetric(horizontal: 8.w),
                height: 6.h,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(3.r),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Stack(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          width: constraints.maxWidth * progress,
                          height: 6.h,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                baseColor,
                                baseColor.withOpacity(0.8),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(3.r),
                            boxShadow: [
                              BoxShadow(
                                color: baseColor.withOpacity(0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              SizedBox(height: 8.h),
            ],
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
