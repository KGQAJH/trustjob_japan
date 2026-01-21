import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../components/top_nv_account.dart';
import '../components/popup/popup_combo_box.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart'; // ✅ 올바른 패키지
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../components/popup/popup_birthday.dart';
import 'dart:async';
import '../components/animated_text_lines.dart';
import 'package:flutter/services.dart'; // ✅ 이 줄 추가
import 'package:flutter_screenutil/flutter_screenutil.dart'; // ✅ 추가
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:url_launcher/url_launcher.dart';
import 'account_fold_scope.dart';







class AccountCountry extends StatefulWidget {
  const AccountCountry({super.key});

  @override
  State<AccountCountry> createState() => _AccountCountryState();
}

class _AccountCountryState extends State<AccountCountry> {
  int stepIndex = 0;

  final nameController = TextEditingController();
  final FocusNode nameFocusNode = FocusNode();
  final phoneController = TextEditingController();
  final FocusNode phoneFocusNode = FocusNode();

  String? errorMessage;
  bool isAuthCompleted = false;

  final ValueNotifier<String> focusLabel = ValueNotifier('담당자 성함을 알려주세요.');

  @override
  void initState() {
    super.initState();
    nameFocusNode.requestFocus();

      setState(() {}); // 조건 없이 무조건 갱신
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();          // ✅ 추가
    nameFocusNode.dispose();            // ✅ 추가
    phoneFocusNode.dispose();           // ✅ 추가
    super.dispose();
  }


  Future<void> _launchContactEmail() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'itlab@itlab.io.kr',
      queryParameters: {
        'subject': 'Passport verification',
        'body': 'Please attach the first page of your passport image.'
      },
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('메일 앱을 열 수 없습니다.')),
      );
    }
  }



  @override
  Widget build(BuildContext context) {
    return AccountFoldScope(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start, // ✅ 필수
          children: [
            TopNavigationAccount(
              title: "Passport Certification",
              highlightedStep: 3,   // 현재 2단계 (0~totalSteps)
              totalSteps: 5,        // 전체 5단계
              showBackButton: true, // 백 버튼 보이게
              onBack: () {
                Navigator.pop(context);
              },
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
    ),
  );
  }

  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        focusLabel.value =
            "Please capture the first page of your passport and attach the image through [Contact us]!";
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 여권 아이콘 (passport.svg)
            SizedBox(height: 1.h),
            // 서브 텍스트 (회색)
            Text(
              "If you have received a temporary membership code through your answer, please touch the [Next] button at the bottom.",
              style: TextStyle(
                fontSize: 16.sp,
                color: Colors.grey,
              ),
              textAlign: TextAlign.left,
            ),
          ],
        );

      case 1:
        focusLabel.value = 'Please enter the temporary\nmembership number issued.';
        return TextField(
          controller: phoneController,
          focusNode: phoneFocusNode,
          style: TextStyle(fontSize: 20.sp),
          cursorColor: Colors.black, // 커서 색상
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly], // ✅ 숫자만 허용
          decoration: const InputDecoration(labelText: 'Number'),
          onChanged: (_) => setState(() {}), // ✅
        );

        case 2:
          focusLabel.value = 'Please enter the\nPhone number issued.';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: nameController,
                      focusNode: nameFocusNode,
                      style: TextStyle(fontSize: 20.sp),
                      cursorColor: Colors.black, // 커서 색상
                      keyboardType: TextInputType.phone,
                      inputFormatters: [PhoneNumberFormatter()], // ✅ 숫자만 허용
                      decoration: const InputDecoration(labelText: 'Phone Number'),
                      onChanged: (_) => setState(() {}), // ✅
                      onSubmitted: (_) {
                        if (nameController.text.replaceAll('-', '').trim().length >= 10) {
                          setState(() => stepIndex++);
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            nameFocusNode.unfocus();
                          });
                        }
                      },
                    ),
                  ),
                  SizedBox(width: 8.w),
                  if (errorMessage != null)
                    TextButton(
                      onPressed: () {
                        nameController.clear();
                        setState(() {
                          errorMessage = null;
                        });
                      },
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero, // ✅ 사각형
                        ),
                        elevation: 0, // ✅ 그림자 제거
                        padding: EdgeInsets.symmetric(
                            horizontal: 12.w, vertical: 12.h),
                      ),
                      child: Text('Re-Try',
                          style: TextStyle(color: Colors.white, fontSize: 16.sp, fontFamily: 'NotoSansKR')),
                    ),
                ],
              ),
            if (errorMessage != null)
              Padding(
                padding: EdgeInsets.only(top: 8.h),
                child: Text(
                  errorMessage!,
                  style: TextStyle(color: Colors.red, fontSize: 18.sp, fontFamily: 'NotoSansKR'),
                ),
              ),
            ],
          );
        default:
          return const SizedBox.shrink();
      }
    }


  Future<bool> verifyAuthCode() async {
    final code = nameController.text.trim();

    // ✅ 테스트용 코드: 123456 입력 시 무조건 성공
    if (code == '123456') {
      setState(() {
        errorMessage = null;
      });
      return true;
    }
    setState(() {
      errorMessage = '⚠️ 전달드린 인증번호가 아니에요!';
    });
    return false;
  }






  Future<void> saveCertificationCache() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('name', nameController.text.trim());
  }

  Widget _buildBottomButtons() {
    // 숫자만 추출
    String _digits(String s) => s.replaceAll(RegExp(r'\D'), '');

    // 좌/우 라벨
    final String leftLabel = switch (stepIndex) {
      0 => 'Contact us',
      _ => 'Previous',
    };
    final String rightLabel = switch (stepIndex) {
      0 => 'Next',
      1 => 'Next',
      2 => 'Input',
      _ => 'Next',
    };

    // 좌/우 onPressed
    VoidCallback? leftOnPressed;
    VoidCallback? rightOnPressed;

    switch (stepIndex) {
      case 0:
        // 좌: 메일 앱
        leftOnPressed = _launchContactEmail;
        // 우: 다음 스텝
        rightOnPressed = () => setState(() => stepIndex = 1);
        break;

      case 1:
        // 좌: 이전
        leftOnPressed = () => setState(() => stepIndex = 0);
        // 우: 다음 스텝 (필요 시 임시코드 검증 추가 가능)
        // if (_digits(phoneController.text).length < 6) return;  // 예: 6자리 이상
        rightOnPressed = () => setState(() => stepIndex = 2);
        break;

      case 2:
        // 좌: 이전
        leftOnPressed = () => setState(() => stepIndex = 1);
        // 우: 이동 + phone_number 전달
        rightOnPressed = () async {
          final digits = _digits(nameController.text); // ✅ 현재 case2가 phone 입력을 nameController로 받고 있음
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('phone_number', digits);
          } catch (_) {}
          if (!mounted) return;
          Navigator.pushNamed(
            context,
            '/account_user_info',
            arguments: {'phone_number': digits},
          );
        };
        break;

      default:
        leftOnPressed = stepIndex > 0 ? () => setState(() => stepIndex--) : null;
        rightOnPressed = null;
    }

    // 우측 버튼 활성화 (요청사항 반영: 단계별로 항상 활성화)
    final bool rightEnabled = switch (stepIndex) {
      0 => true,
      1 => true,
      2 => true,
      _ => false,
    };

    // ✅ 키보드 포커싱 시 버튼과 키보드 간 간격 제거
    final mediaQuery = MediaQuery.of(context);
    final bottomPadding = mediaQuery.viewInsets.bottom > 0
        ? 0.0  // 키보드가 올라왔을 때는 추가 패딩 없음
        : mediaQuery.viewPadding.bottom.toDouble(); // 키보드가 없을 때만 시스템 패딩 적용

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Row(
        children: [
          // 왼쪽 버튼
          Expanded(
            child: ElevatedButton(
              onPressed: leftOnPressed,
              style: ButtonStyle(
                // ❗상태/테마 영향 차단하고 단계별로 색상 강제
                backgroundColor: MaterialStateProperty.resolveWith<Color>((states) {

                    return Colors.grey.shade300;
                  }
                ),
                elevation: MaterialStateProperty.all(0),
                shape: MaterialStateProperty.all(
                  const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                ),
                padding: MaterialStateProperty.all(
                  EdgeInsets.symmetric(vertical: 16.h),
                ),
              ),
              child: Text(
                leftLabel, // stepIndex==0이면 'Contact us', 그 외 'Previous'
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          // 오른쪽 버튼
          Expanded(
            child: ElevatedButton(
              onPressed: rightEnabled ? rightOnPressed : null,
              style: ButtonStyle(
                backgroundColor: MaterialStateProperty.resolveWith<Color>((states) {
                  if (states.contains(MaterialState.disabled)) {
                    return Colors.grey.shade300;
                  }
                  return const Color.fromARGB(255, 234, 179, 73);
                }),
                elevation: MaterialStateProperty.all(0),
                shape: MaterialStateProperty.all(
                  const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                ),
                padding: MaterialStateProperty.all(
                  EdgeInsets.symmetric(vertical: 16.h),
                ),
              ),
              child: Text(
                rightLabel,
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
}


class PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digitsOnly = newValue.text.replaceAll(RegExp(r'\D'), '');

    if (digitsOnly.length > 11) {
      digitsOnly = digitsOnly.substring(0, 11);
    }

    String formatted = digitsOnly;
    if (digitsOnly.length >= 11) {
      formatted =
          '${digitsOnly.substring(0, 3)}-${digitsOnly.substring(3, 7)}-${digitsOnly.substring(7, 11)}';
    } else if (digitsOnly.length >= 7) {
      formatted =
          '${digitsOnly.substring(0, 3)}-${digitsOnly.substring(3, 7)}-${digitsOnly.substring(7)}';
    } else if (digitsOnly.length >= 4) {
      formatted =
          '${digitsOnly.substring(0, 3)}-${digitsOnly.substring(3)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}