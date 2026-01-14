import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 입력 데이터 누락 팝업 타입
enum InputDataMissingPopupType {
  popup1, // 이미지 정보 누락
  popup2, // 소개 정보 누락
  popup3, // 필수 매칭 정보 누락
}

/// 입력 데이터 누락 팝업 표시
Future<void> showInputDataMissingPopup({
  required BuildContext context,
  required InputDataMissingPopupType popupType,
  required String userType, // 'user' or 'corp'
  required VoidCallback onInputPressed,
}) {
  String title;
  String content;

  switch (popupType) {
    case InputDataMissingPopupType.popup1:
      title = '관심을 받지 못하고 있어요!';
      content = '사진을 등록해서 이목을 끌어봐요! 😎';
      break;
    case InputDataMissingPopupType.popup2:
      if (userType == 'user') {
        title = '매칭 피드백!';
        content = '아직! 회원님에 대한 추가 정보가 입력되지 않았어요!\n회원님에 대해 자세히 소개해주시면, 매칭 확률이 약 60% 증가합니다! 🤗';
      } else {
        title = '매칭 피드백!';
        content = '아직! 우리 회사에 대한 추가 정보가 입력되지 않았어요!\n우리 회사에 대해 자세히 소개해주시면, 매칭 확률이 약 60% 증가합니다! 🤗';
      }
      break;
    case InputDataMissingPopupType.popup3:
      title = '필수 정보 누락!';
      content = '매칭에 필요한 필수 정보가 입력되지 않았어요! 😥\n매칭 정보를 입력해야 일일 AI 매칭 콘텐츠를 이용가능합니다!';
      break;
  }

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    isDismissible: false, // 외부 터치로 닫기 불가
    enableDrag: false, // 드래그로 닫기 불가
    builder: (context) => _InputDataMissingPopupContent(
      title: title,
      content: content,
      onInputPressed: onInputPressed,
    ),
  );
}

class _InputDataMissingPopupContent extends StatefulWidget {
  final String title;
  final String content;
  final VoidCallback onInputPressed;

  const _InputDataMissingPopupContent({
    required this.title,
    required this.content,
    required this.onInputPressed,
  });

  @override
  State<_InputDataMissingPopupContent> createState() => _InputDataMissingPopupContentState();
}

class _InputDataMissingPopupContentState extends State<_InputDataMissingPopupContent>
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
                      widget.title,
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
                widget.content,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black87,
                  height: 1.5,
                ),
              ),
              SizedBox(height: 32.h),
              // 버튼 영역 (모든 팝업에 닫기 버튼 표시)
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52.h,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context); // 팝업 닫기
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
                          Navigator.pop(context); // 팝업 닫기
                          widget.onInputPressed(); // MY 페이지로 이동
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

