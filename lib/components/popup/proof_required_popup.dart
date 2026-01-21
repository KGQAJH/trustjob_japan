import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 사업자등록증 인증 필요 팝업 표시
Future<bool?> showProofRequiredPopup({
  required BuildContext context,
  required VoidCallback onInputPressed,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    isDismissible: false, // 외부 터치로 닫기 불가
    enableDrag: false, // 드래그로 닫기 불가
    builder: (context) => _ProofRequiredPopupContent(
      onInputPressed: onInputPressed,
    ),
  );
}

class _ProofRequiredPopupContent extends StatefulWidget {
  final VoidCallback onInputPressed;

  const _ProofRequiredPopupContent({
    required this.onInputPressed,
  });

  @override
  State<_ProofRequiredPopupContent> createState() => _ProofRequiredPopupContentState();
}

class _ProofRequiredPopupContentState extends State<_ProofRequiredPopupContent>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.15,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    _animationController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24.r),
          topRight: Radius.circular(24.r),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 타이틀 (애니메이션 적용)
              AnimatedBuilder(
                animation: _scaleAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _scaleAnimation.value,
                    child: Text(
                      '사업자등록증 인증 필요!',
                      style: TextStyle(
                        fontSize: 22.sp,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'NotoSansKR',
                        color: Colors.black,
                      ),
                    ),
                  );
                },
              ),
              SizedBox(height: 16.h),
              // 내용
              Text(
                '사업자등록증 인증이 완료되지 않았어요! 😢\n인증을 완료하면 AI 매칭을 이용할 수 있어요!',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black87,
                  height: 1.5,
                ),
              ),
              SizedBox(height: 32.h),
              // 버튼 영역
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52.h,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context, false); // 팝업 닫기
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey.shade200,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        child: Text(
                          '닫기',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'NotoSansKR',
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: SizedBox(
                      height: 52.h,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context, true); // 팝업 닫기
                          widget.onInputPressed(); // 사업자등록증 등록 페이지로 이동
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEAB349),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        child: Text(
                          '입력하기',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'NotoSansKR',
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
