import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '2_input_career.dart';
import '3_select_job_category.dart';

// 매칭 점수 영향 팝업 표시 함수 (건너뛰기 확인용)
void showMatchingScoreWarningPopup(
  BuildContext context, {
  required String message,
  required String subMessage,
  required VoidCallback onSkip,
  VoidCallback? onCancel,
}) {
  showGeneralDialog(
    context: context,
    barrierColor: Colors.black.withOpacity(0.5),
    barrierDismissible: false,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return MatchingScoreWarningPopup(
        message: message,
        subMessage: subMessage,
        onSkip: onSkip,
        onCancel: onCancel ?? () => Navigator.of(dialogContext).pop(),
      );
    },
  );
}

// 매칭 점수 영향 팝업 위젯
class MatchingScoreWarningPopup extends StatelessWidget {
  final String message;
  final String subMessage;
  final VoidCallback onSkip;
  final VoidCallback onCancel;

  const MatchingScoreWarningPopup({
    Key? key,
    required this.message,
    required this.subMessage,
    required this.onSkip,
    required this.onCancel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;
    final screenSize = MediaQuery.of(context).size;

    return Material(
      type: MaterialType.transparency,
      child: SizedBox(
        width: screenSize.width,
        height: screenSize.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 딤드 배경
            Positioned.fill(
              child: GestureDetector(
                onTap: () {}, // 배경 터치 무시
                child: Container(
                  color: Colors.transparent,
                ),
              ),
            ),
            // 팝업 컨텐츠 (하단에 고정)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
                child: Container(
                  color: Colors.white,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 타이틀 영역
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
                        child: Column(
                          children: [
                            Text(
                              message,
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'NotoSansKR',
                                color: const Color(0xFFEAB349),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 12.h),
                            Text(
                              subMessage,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontFamily: 'NotoSansKR',
                                color: Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      // 버튼 영역
                      Container(
                        padding: EdgeInsets.only(
                          left: 16.r,
                          right: 16.r,
                          top: 8.r,
                          bottom: 16.r + bottomPadding,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 52.h,
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    onCancel();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.grey.shade100,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12.r),
                                    ),
                                  ),
                                  child: Text(
                                    "취소",
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'NotoSansKR',
                                      color: Colors.black,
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
                                    Navigator.of(context).pop();
                                    onSkip();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFEAB349),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12.r),
                                    ),
                                  ),
                                  child: Text(
                                    "건너뛰기",
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'NotoSansKR',
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 체크포인트 팝업 표시 함수
void showCheckPointPopup(
  BuildContext context, {
  required String userId,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => CheckPointPopup(userId: userId),
  );
}

// 하단 버튼 포함 체크포인트 팝업 표시 함수
void showCheckPointPopupWithButtons(
  BuildContext context, {
  required String userId,
  required Function() onNoTap,  // async 함수도 허용
  required Function() onYesTap, // async 함수도 허용
  required String yesButtonText,
  required String title,
}) {
  showGeneralDialog(
    context: context,
    barrierColor: Colors.transparent, // 투명하게 설정하고 위젯 내에서 딤드 처리
    barrierDismissible: false,
    transitionDuration: Duration.zero, // 애니메이션 없음
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return CheckPointPopupWithButtons(
        userId: userId,
        onNoTap: onNoTap,
        onYesTap: onYesTap,
        yesButtonText: yesButtonText,
        title: title,
        onClose: () {
          // 딤드는 위젯 내에서 처리됨
        },
      );
    },
  );
}

// 체크포인트 팝업 위젯
class CheckPointPopup extends StatefulWidget {
  final String userId;

  const CheckPointPopup({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  State<CheckPointPopup> createState() => _CheckPointPopupState();
}

class _CheckPointPopupState extends State<CheckPointPopup> with TickerProviderStateMixin {
  int currentStep = 0; // 0: 경력, 1: 자격증, 2: 포트폴리오
  
  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    for (var controller in _checkAnimationControllers.values) {
      controller.dispose();
    }
    _checkAnimationControllers.clear();
    super.dispose();
  }

  // 체크박스 위젯 (애니메이션 포함)
  Widget _buildCheckboxItem({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    // 애니메이션 컨트롤러 가져오기 또는 생성
    if (!_checkAnimationControllers.containsKey(label)) {
      _checkAnimationControllers[label] = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 400),
      );
    }
    final controller = _checkAnimationControllers[label]!;

    if (isSelected && controller.status != AnimationStatus.completed) {
      controller.forward();
    } else if (!isSelected && controller.status != AnimationStatus.dismissed) {
      controller.reverse();
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: isSelected ? Colors.grey.shade200 : Colors.white,
          border: isSelected ? Border.all(
            color: Colors.grey.shade300,
            width: 1,
          ) : null,
          borderRadius: BorderRadius.circular(0.r),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black,
                ),
              ),
            ),
            SizedBox(width: 12.w),
            AnimatedBuilder(
              animation: controller,
              builder: (context, child) {
                return CustomPaint(
                  size: Size(24.w, 24.w),
                  painter: CheckmarkPainter(
                    progress: controller.value,
                    color: const Color(0xFFEAB349),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // 스텝별 데이터
  List<Map<String, dynamic>> get steps => [
    {
      'title': '과거에 일했던 이력이 있으실까요?',
      'items': [
        {'text': '네! 경력이 있어요!', 'hasCareer': true},
        {'text': '아니요!', 'hasCareer': false},
      ],
    },
    {
      'title': '자랑하고 싶은 자격증 정보가 있나요?',
      'items': [
        {'text': '네! 자격증이 있어요!', 'hasCertificate': true},
        {'text': '아니요!', 'hasCertificate': false},
      ],
    },
    {
      'title': '준비된 포트폴리오 자료가 있나요?',
      'items': [
        {'text': '네! 포트폴리오가 있어요!', 'hasPortfolio': true},
        {'text': '아니요!', 'hasPortfolio': false},
      ],
    },
  ];

  void _handleItemTap(int itemIndex) {
    final step = steps[currentStep];
    final item = step['items'][itemIndex] as Map<String, dynamic>;
    
    // 선택된 항목에 따라 동작
    if (currentStep == 0) {
      // 경력 스텝
      if (item['hasCareer'] == true) {
        // 경력 추가 스텝으로 이동 (stepIndex = 0)
        Navigator.of(context).pop();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => UserCareerInput(
              userId: widget.userId,
              initialStep: 0,
            ),
          ),
        );
      } else {
        // 다음 스텝으로
        setState(() {
          currentStep++;
        });
      }
    } else if (currentStep == 1) {
      // 자격증 스텝
      if (item['hasCertificate'] == true) {
        // 자격증 업로드 스텝으로 이동 (stepIndex = 1)
        Navigator.of(context).pop();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => UserCareerInput(
              userId: widget.userId,
              initialStep: 1,
            ),
          ),
        );
      } else {
        // 다음 스텝으로
        setState(() {
          currentStep++;
        });
      }
    } else if (currentStep == 2) {
      // 포트폴리오 스텝
      if (item['hasPortfolio'] == true) {
        // 포트폴리오 업로드 스텝으로 이동 (stepIndex = 2)
        Navigator.of(context).pop();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => UserCareerInput(
              userId: widget.userId,
              initialStep: 2,
            ),
          ),
        );
      } else {
        // 3_select_job_category.dart로 이동
        Navigator.of(context).pop();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const UserCareerInputJob(),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = steps[currentStep];
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;

    return DraggableScrollableSheet(
      initialChildSize: 0.45,
      maxChildSize: 0.7,
      minChildSize: 0.4,
      builder: (_, scrollController) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              // 제목 위 여백
              SizedBox(height: 24.h),
              // 제목
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Text(
                  step['title'] as String,
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'NotoSansKR',
                    color: const Color(0xFFEAB349),
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              // 리스트를 하단에 배치하기 위한 Spacer
              Spacer(),
              // 스크롤 가능한 리스트 (하단에 배치)
              ListView.builder(
                controller: scrollController,
                shrinkWrap: true,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                itemCount: (step['items'] as List).length,
                itemBuilder: (context, index) {
                  final item = (step['items'] as List)[index] as Map<String, dynamic>;
                  return _buildCheckboxItem(
                    label: item['text'] as String,
                    isSelected: false, // 체크박스는 선택 시 바로 액션 실행하므로 항상 false
                    onTap: () {
                      _handleItemTap(index);
                    },
                  );
                },
              ),
              // 하단 여백 (AOS/iOS 겹치지 않도록)
              SizedBox(height: bottomPadding + 20.h),
            ],
          ),
        ),
      ),
    );
  }
}

// 체크마크 그리기 Painter (볼펜으로 그리는 듯한 애니메이션)
class CheckmarkPainter extends CustomPainter {
  final double progress;
  final Color color;

  CheckmarkPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final width = size.width;
    final height = size.height;

    // 체크마크 경로
    final checkPath = Path();
    checkPath.moveTo(width * 0.2, height * 0.5);
    checkPath.lineTo(width * 0.45, height * 0.75);
    checkPath.lineTo(width * 0.8, height * 0.25);

    // 경로를 따라 애니메이션
    final metrics = checkPath.computeMetrics().first;
    final totalLength = metrics.length;
    final animatedLength = totalLength * progress;

    final animatedPath = Path();
    final extractPath = metrics.extractPath(0, animatedLength);
    animatedPath.addPath(extractPath, Offset.zero);

    canvas.drawPath(animatedPath, paint);
  }

  @override
  bool shouldRepaint(CheckmarkPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

// 하단 버튼 포함 체크포인트 팝업 위젯
class CheckPointPopupWithButtons extends StatefulWidget {
  final String userId;
  final Function() onNoTap;  // async 함수도 허용
  final Function() onYesTap; // async 함수도 허용
  final String yesButtonText;
  final String title;
  final VoidCallback? onClose;

  const CheckPointPopupWithButtons({
    Key? key,
    required this.userId,
    required this.onNoTap,
    required this.onYesTap,
    required this.yesButtonText,
    required this.title,
    this.onClose,
  }) : super(key: key);

  @override
  State<CheckPointPopupWithButtons> createState() => _CheckPointPopupWithButtonsState();
}

class _CheckPointPopupWithButtonsState extends State<CheckPointPopupWithButtons>
    with SingleTickerProviderStateMixin {
  late AnimationController _titleAnimationController;
  late Animation<Offset> _titleSlideAnimation;

  @override
  void initState() {
    super.initState();
    _titleAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _titleSlideAnimation = Tween<Offset>(
      begin: const Offset(-1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _titleAnimationController,
      curve: Curves.easeOutCubic,
    ));
    _titleAnimationController.forward();
  }

  @override
  void dispose() {
    // 팝업이 닫힐 때 딤드 숨김 콜백 호출
    widget.onClose?.call();
    _titleAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final buttonHeight = 52.h;
    final buttonPadding = 16.r;
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;
    final bottomMargin = 20.h; // 하단 여백
    final screenSize = MediaQuery.of(context).size;

    return Material(
      type: MaterialType.transparency,
      child: SizedBox(
        width: screenSize.width,
        height: screenSize.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 딤드 배경 (하단 여백 20만 제외, 상단은 0부터 시작)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              bottom: bottomMargin,
              child: IgnorePointer(
                ignoring: false,
                child: Container(
                  color: Colors.black.withOpacity(0.5),
                ),
              ),
            ),
        // 팝업 컨텐츠 (하단에 고정, 디바이스 끝까지)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
            child: Material(
              color: Colors.white,
              elevation: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 타이틀 (프레임은 애니메이션 없음, 텍스트만 애니메이션)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                    color: Colors.white,
                    child: SlideTransition(
                      position: _titleSlideAnimation,
                      child: Text(
                        widget.title,
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'NotoSansKR',
                          color: const Color(0xFFEAB349),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  // 버튼 영역 (애니메이션 없음) - 1_input_school.dart와 동일한 구조
                  Container(
                    padding: EdgeInsets.only(
                      left: buttonPadding,
                      right: buttonPadding,
                      top: buttonPadding,
                      bottom: buttonPadding + bottomPadding, // SafeArea 대신 직접 패딩 추가
                    ),
                    color: Colors.white,
                    child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: buttonHeight,
                          child: ElevatedButton(
                            onPressed: () async {
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              }
                              // 콜백은 팝업이 닫힌 후에 호출
                              await Future.delayed(Duration.zero);
                              await widget.onNoTap();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey.shade100,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: Text(
                              "아니요!",
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'NotoSansKR',
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: SizedBox(
                          height: buttonHeight,
                          child: ElevatedButton(
                            onPressed: () async {
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              }
                              // 콜백은 팝업이 닫힌 후에 호출
                              await Future.delayed(Duration.zero);
                              await widget.onYesTap();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFEAB349),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: Text(
                              widget.yesButtonText,
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'NotoSansKR',
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
          ],
        ),
      ),
    );
  }
}

