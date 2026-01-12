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
  VoidCallback? onClosePressed,
}) {
  String title;
  String content;
  bool showCloseButton;

  switch (popupType) {
    case InputDataMissingPopupType.popup1:
      title = '정보가 부족해요!';
      content = '매칭이 이루어지기 위한 정보가 부족한 상태에요! 😅\n아래 페이지에 이동하여 정보를 입력해주세요!';
      showCloseButton = true;
      break;
    case InputDataMissingPopupType.popup2:
      if (userType == 'user') {
        title = '나에 대해 소개해봐요!';
        content = '아직! 회원님에 대한 정보가 입력되지 않았어요!\n회원님에 대해 자세히 소개해주시면, 매칭 확률이 약 60% 증가합니다! 🤗';
      } else {
        title = '우리 업체를 소개해봐요!';
        content = '아직! 우리 회사에 대한 정보가 입력되지 않았어요!\n우리 회사에 대해 자세히 소개해주시면, 매칭 확률이 약 60% 증가합니다! 🤗';
      }
      showCloseButton = true;
      break;
    case InputDataMissingPopupType.popup3:
      title = '필수 정보 누락';
      content = '매칭에 필요한 필수 정보가 입력되지 않았어요! 😥\n매칭 정보를 입력해야 일일 AI 매칭 콘텐츠를 이용가능합니다!';
      showCloseButton = false; // 팝업3은 닫기 버튼 없음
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
      showCloseButton: showCloseButton,
      onInputPressed: onInputPressed,
      onClosePressed: onClosePressed ?? () => Navigator.pop(context),
    ),
  );
}

class _InputDataMissingPopupContent extends StatelessWidget {
  final String title;
  final String content;
  final bool showCloseButton;
  final VoidCallback onInputPressed;
  final VoidCallback onClosePressed;

  const _InputDataMissingPopupContent({
    required this.title,
    required this.content,
    required this.showCloseButton,
    required this.onInputPressed,
    required this.onClosePressed,
  });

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
              // 타이틀
              Text(
                title,
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black,
                ),
              ),
              SizedBox(height: 16.h),
              // 내용
              Text(
                content,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black87,
                  height: 1.5,
                ),
              ),
              SizedBox(height: 32.h),
              // 버튼 영역
              if (showCloseButton)
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52.h,
                        child: ElevatedButton(
                          onPressed: onClosePressed,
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
                            onInputPressed(); // 입력 페이지로 이동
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
                )
              else
                SizedBox(
                  width: double.infinity,
                  height: 52.h,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context); // 팝업 닫기
                      onInputPressed(); // 입력 페이지로 이동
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
            ],
          ),
        ),
      ),
    );
  }
}

