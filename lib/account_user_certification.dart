import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'components/top_nv_account.dart';
import 'popup/popup_combo_box.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart'; // ✅ 올바른 패키지
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'popup/popup_birthday.dart';
import 'dart:async';
import 'components/animated_text_lines.dart';
import 'package:flutter/services.dart'; // ✅ 이 줄 추가
import 'package:flutter_screenutil/flutter_screenutil.dart'; // ✅ 추가

class AccountUserCertification extends StatefulWidget {
  const AccountUserCertification({super.key});

  @override
  State<AccountUserCertification> createState() =>
      _AccountUserCertificationState();
}

class _AccountUserCertificationState extends State<AccountUserCertification> {
  int stepIndex = 0;

  final nameController = TextEditingController();
  final FocusNode nameFocusNode = FocusNode();
  final phoneController = TextEditingController();
  final FocusNode phoneFocusNode = FocusNode(); // 👈 필드에 추가
  final authCodeController = TextEditingController();
  final FocusNode authFocusNode = FocusNode(); // 👈 필드에 추가

  DateTime? birthDate;
  String? selectedGender;
  String? selectedNationality;
  String? selectedCarrier;

  bool showError = false;
  bool isTimerRunning = false;
  int timerSeconds = 180;
  bool isAuthCompleted = false;
  bool hasShownBirthdayPopup = false;
  bool hasShownGenderPopup = false;
  bool hasShownNationalityPopup = false;
  bool hasShownCarrierPopup = false;

  Timer? _timer;

  final ValueNotifier<String> focusLabel = ValueNotifier('이름을 알려주세요.');

  @override
  void initState() {
    super.initState();
    nameFocusNode.requestFocus();

    authCodeController.addListener(() {
      setState(() {}); // 조건 없이 무조건 갱신
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    authCodeController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start, // ✅ 필수
        children: [
          TopNavigationAccount(
            title: '본인 인증',
            highlightedStep: 3,
            onBack: () => Navigator.pop(context),
          ),
          SizedBox(height: 20.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 32.h),
            child: ValueListenableBuilder<String>(
              valueListenable: focusLabel,
              builder: (context, value, _) => AnimatedTextLines(
                key: ValueKey(value),
                lines: [value],
                fontSize: 26.sp,
                color: Colors.black,
                fontWeight: FontWeight.bold,
                textAlign: TextAlign.left,
              ),
            ),
          ),
          SizedBox(height: 20.h),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: _buildStepContent(),
            ),
          ),
          _buildBottomButtons(),
        ],
      ),
    );
  }

  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        focusLabel.value = '이름을\n알려주세요! 😊';
        return TextField(
          controller: nameController,
          focusNode: nameFocusNode,
          style: TextStyle(fontSize: 20.sp), // 👈 추가
          decoration: const InputDecoration(labelText: '이름'),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => setState(() => stepIndex++), // "다음" 동작
        );

      case 1:
        focusLabel.value = '매칭에 도움되는\n생년월일을 선택해주세요!';

        if (!hasShownBirthdayPopup) {
          hasShownBirthdayPopup = true;
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            final picked = await showKoreanDatePicker(context,
                initialDate: DateTime(2000));
            if (picked != null) {
              setState(() {
                birthDate = picked;
                stepIndex++; // ✅ 바로 다음 스텝 이동
              });
            }
          });
        }

        return _buildPopup(
          label: '생년월일',
          value: birthDate != null
              ? '${birthDate!.year}년 ${birthDate!.month}월 ${birthDate!.day}일'
              : null,
          items: const [],
          onSelected: (_) {},
        );

      case 2:
        focusLabel.value = '성별을\n선택해주세요!';

        if (!hasShownGenderPopup) {
          hasShownGenderPopup = true;
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            final result = await showPopupComboBox(
              context: context,
              title: '성별',
              items: ['남성', '여성'],
            );
            if (result != null) {
              setState(() {
                selectedGender = result;
                stepIndex++;
              });
            }
          });
        }

        return _buildPopup(
          label: '성별',
          value: selectedGender,
          items: ['남성', '여성'],
          onSelected: (val) => setState(() => selectedGender = val),
        );

      case 3:
        focusLabel.value = '대한민국 국적이\n아니신가요?';

        if (!hasShownNationalityPopup) {
          hasShownNationalityPopup = true;
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            final result = await showPopupComboBox(
              context: context,
              title: '국적',
              items: ['대한민국', '아니오'],
            );
            if (result != null) {
              setState(() {
                selectedNationality = result;
                stepIndex++;
              });
            }
          });
        }

        return _buildPopup(
          label: '국적',
          value: selectedNationality,
          items: ['대한민국', '아니에요'],
          onSelected: (val) => setState(() => selectedNationality = val),
        );

      case 4:
        focusLabel.value = '본인인증을 위해\n통신사를 선택해주세요!';

        if (!hasShownCarrierPopup) {
          hasShownCarrierPopup = true;
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            final result = await showPopupComboBox(
              context: context,
              title: '통신사',
              items: ['SKT', 'KT', 'LGU+', 'SKT 알뜰폰', 'KT 알뜰폰', 'LGU+ 알뜰폰'],
            );
            if (result != null) {
              setState(() {
                selectedCarrier = result;
                stepIndex++;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  phoneFocusNode.requestFocus(); // ✅ 포커스 요청
                });
              });
            }
          });
        }

        return _buildPopup(
          label: '통신사',
          value: selectedCarrier,
          items: ['SKT', 'KT', 'LGU+', 'SKT 알뜰폰', 'KT 알뜰폰', 'LGU+ 알뜰폰'],
          onSelected: (val) => setState(() => selectedCarrier = val),
        );

      case 5:
        focusLabel.value = '얼마 안남았어요!\n휴대폰 번호를 입력해주세요!';
        return TextField(
<<<<<<< HEAD
          controller: phoneController,
          focusNode: phoneFocusNode,
          style: TextStyle(fontSize: 20.sp),
          cursorColor: Colors.black, // 커서 색상
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly], // ✅ 숫자만 허용
          decoration: const InputDecoration(labelText: '휴대폰 번호'),
          onSubmitted: (_) {
            setState(() => stepIndex++);
=======
            controller: phoneController,
            focusNode: phoneFocusNode,
            style: TextStyle(fontSize: 20.sp),
            cursorColor: Color.fromARGB(255, 0, 0, 0), // 커서 색상
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly
            ], // ✅ 숫자만 허용
            decoration: const InputDecoration(labelText: '휴대폰 번호'),
            onSubmitted: (_) {
              setState(() => stepIndex++);
>>>>>>> a78c01c (회사작업 - 검색 기능 추가, ai 변경 및 서버로 변경, 버튼 색상 변경, 데일리 페이지 탑 네비게이션 교체 등)

              WidgetsBinding.instance.addPostFrameCallback((_) {
                authFocusNode.requestFocus();
              });
            });

      case 6:
        focusLabel.value = '메세지로 전송된\n인증 번호를 입력해주세요!';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: authCodeController,
                    focusNode: authFocusNode,
                    style: TextStyle(fontSize: 20.sp),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly
                    ], // ✅ 숫자만 허용
                    decoration: const InputDecoration(labelText: '인증 번호'),
                  ),
                ),
                SizedBox(width: 8.w),
                if (showError)
                  TextButton(
                    onPressed: () {
                      authCodeController.clear();
                      setState(() {
                        showError = false;
                        timerSeconds = 180;
                        isTimerRunning = true;
                      });

                      _timer?.cancel();
                      _timer =
                          Timer.periodic(const Duration(seconds: 1), (timer) {
                        if (timerSeconds <= 0) {
                          timer.cancel();
                          setState(() => isTimerRunning = false);
                        } else {
                          setState(() => timerSeconds--);
                        }
                      });
                    },
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xFF7851A9),
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero, // ✅ 사각형
                      ),
                      elevation: 0, // ✅ 그림자 제거
                      padding: EdgeInsets.symmetric(
                          horizontal: 12.w, vertical: 12.h),
                    ),
                    child: Text('다시 시도',
                        style: TextStyle(color: Colors.white, fontSize: 16.sp)),
                  ),
              ],
            ),
            if (showError)
              Padding(
                padding: EdgeInsets.only(top: 8.h),
                child: Text(
                  '⚠️ 전달드린 인증번호가 아니에요!',
                  style: TextStyle(color: Colors.red, fontSize: 18.sp),
                ),
              ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildBottomButtons() {
    final isLastStep = stepIndex == 6;
    final isAuthCodeValid = authCodeController.text.length == 6;
    final isSubmitEnabled = !isLastStep || isAuthCodeValid;

    // 🔹 남은 시간 포맷
    String formatTimer(int seconds) {
      final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
      final secs = (seconds % 60).toString().padLeft(2, '0');
      return '$minutes:$secs';
    }

    // 🔹 버튼 텍스트
    final buttonText = isLastStep
        ? (isTimerRunning ? '확인 (${formatTimer(timerSeconds)})' : '확인')
        : '다음';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Row(
        children: [
          // ⬅ 이전 버튼
          Expanded(
            child: ElevatedButton(
              onPressed:
                  stepIndex > 0 ? () => setState(() => stepIndex--) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey.shade300,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                padding: EdgeInsets.symmetric(vertical: 16.h),
              ),
              child: Text(
                '이전',
                style: TextStyle(color: Colors.black, fontSize: 18.sp),
              ),
            ),
          ),
          // ➡ 다음 또는 인증하기 버튼
          Expanded(
            child: ElevatedButton(
              onPressed: isSubmitEnabled
                  ? () {
                      if (isLastStep) {
                        if (authCodeController.text != '000000') {
                          setState(() => showError = true);
                        } else {
                          Navigator.pushNamed(context, '/account_user_info');
                        }
                      } else {
                        final nextStep = stepIndex + 1;
                        setState(() {
                          stepIndex = nextStep;

                          // ✅ 인증 스텝 진입 시 타이머 시작
                          if (nextStep == 6) {
                            timerSeconds = 180;
                            isTimerRunning = true;
                            _timer?.cancel();
                            _timer = Timer.periodic(const Duration(seconds: 1),
                                (timer) {
                              if (timerSeconds <= 0) {
                                timer.cancel();
                                setState(() => isTimerRunning = false);
                              } else {
                                setState(() => timerSeconds--);
                              }
                            });

                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              authFocusNode.requestFocus();
                            });
                          }
                        });
                      }
                    }
                  : null,
              style: ButtonStyle(
                backgroundColor:
                    MaterialStateProperty.resolveWith<Color>((states) {
                  if (states.contains(MaterialState.disabled)) {
                    return Colors.grey.shade500;
                  }
                  return const Color(0xFF7851A9);
                }),
                elevation: MaterialStateProperty.all(0),
                shape: MaterialStateProperty.all(
                  RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                ),
                padding: MaterialStateProperty.all(
                  EdgeInsets.symmetric(
                      vertical: 16.h), // ✅ const 제거 + MaterialStateProperty 적용
                ),
              ),
              child: Text(
                buttonText,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopup({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onSelected,
  }) {
    return GestureDetector(
      onTap: () async {
        final result = await showPopupComboBox(
          context: context,
          title: '$label',
          items: items,
        );
        if (result != null) onSelected(result);
      },
      child: InputDecorator(
        isEmpty: value == null,
        decoration: InputDecoration(labelText: label),
        child: Text(
          value ?? '',
          style: TextStyle(fontSize: 20.sp, color: Colors.black),
        ),
      ),
    );
  }
}
