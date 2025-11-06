import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../components/top_nv_account.dart';
import '../popup/popup_combo_box.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart'; // ✅ 올바른 패키지
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../popup/popup_birthday.dart';
import 'dart:async';
import '../components/animated_text_lines.dart';
import 'package:flutter/services.dart'; // ✅ 이 줄 추가
import 'package:flutter_screenutil/flutter_screenutil.dart'; // ✅ 추가
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../app_navigator.dart'; // ✅ 루트 네비게이터 사용을 위해 추가
import 'package:flutter/foundation.dart'; // 파일 상단에 추가 (이미 있으면 중복 X)
import 'package:http/http.dart' as http;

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
  final FirebaseAuth _auth = FirebaseAuth.instance;

  DateTime? birthDate;
  String? selectedGender;
  String? selectedNationality;
  String? selectedCarrier;
  String? errorMessage;
  bool isTimerRunning = false;
  int timerSeconds = 180;
  bool isAuthCompleted = false;
  bool hasShownBirthdayPopup = false;
  bool hasShownGenderPopup = false;
  bool hasShownNationalityPopup = false;
  bool hasShownCarrierPopup = false;
  String? _smsVerificationId;
  bool _popupIsOpen = false;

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
  void didChangeDependencies() {
    super.didChangeDependencies();

    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    if (args != null) {
      if (args.containsKey('targetStep')) {
        setState(() {
          stepIndex = args['targetStep'];
          debugPrint('[DEBUG] 전달된 stepIndex: $stepIndex');
        });
      }

      if (args.containsKey('preFilledPhone')) {
        phoneController.text = args['preFilledPhone'];
      }
    }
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
          style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'), // 👈 추가
          decoration: const InputDecoration(labelText: '이름'),
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}), // ✅ 버튼 상태 갱신
          onSubmitted: (_) {
            if (nameController.text.trim().isNotEmpty) {
              setState(() {
                stepIndex++;
              });
            }
          },
        );

      case 1:
        focusLabel.value = '매칭에 도움되는\n생년월일을 선택해주세요!';

        // 팝업 자동 실행 (선택하지 않았을 경우에만)
        if (birthDate == null && !_popupIsOpen) {
          _popupIsOpen = true;
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            final picked = await showKoreanDatePicker(
              context,
              initialDate: DateTime(2000),
            );
            _popupIsOpen = false; // 팝업 닫힘 처리

            if (picked != null) {
              setState(() {
                birthDate = picked;
                stepIndex++;
              });
            }
          });
        }

        // 입력 영역 탭 시 팝업 다시 열림
        return GestureDetector(
          onTap: () async {
            final picked = await showKoreanDatePicker(
              context,
              initialDate: birthDate ?? DateTime(2000),
            );
            if (picked != null) {
              setState(() {
                birthDate = picked;
                stepIndex++;
              });
            }
          },
          child: InputDecorator(
            isEmpty: birthDate == null,
            decoration: const InputDecoration(labelText: '생년월일'),
            child: Text(
              birthDate != null
                  ? '${birthDate!.year}년 ${birthDate!.month}월 ${birthDate!.day}일'
                  : '',
              style: TextStyle(
                  fontSize: 20.sp,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black),
            ),
          ),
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
              items: ['대한민국', '아니에요'],
            );
            if (result != null) {
              if (result == '아니에요') {
                if (!mounted) return;
                // ✅ 항상 루트 네비게이터로 이동
                AppNavigator.key.currentState?.pushNamed('/account_country');
              } else {
                setState(() {
                  selectedNationality = result;
                  stepIndex++;
                });
              }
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
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: phoneController,
              focusNode: phoneFocusNode,
              style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
              cursorColor: Colors.black, // 커서 색상
              keyboardType: TextInputType.phone,
              inputFormatters: [PhoneNumberFormatter()], // ✅ 숫자만 허용
              decoration: const InputDecoration(labelText: '휴대폰 번호'),
              onChanged: (_) {
                setState(() {
                  errorMessage = null; // 입력 시 에러 메시지 초기화
                });
              },
              onSubmitted: (_) async {
                if (phoneController.text.replaceAll('-', '').trim().length >= 10) {
                  // 중복 체크
                  final isDuplicate = await checkPhoneDuplicate();
                  if (isDuplicate) {
                    setState(() {
                      errorMessage = '이미 가입된 휴대폰 번호입니다.\n다른 번호를 입력해주세요.';
                    });
                  } else {
                    setState(() {
                      errorMessage = null;
                      stepIndex++;
                    });
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      authFocusNode.requestFocus();
                    });
                  }
                }
              },
            ),
            if (errorMessage != null && stepIndex == 5)
              Padding(
                padding: EdgeInsets.only(top: 8.h),
                child: Text(
                  errorMessage!,
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 16.sp,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
              ),
          ],
        );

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
                    style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly
                    ], // ✅ 숫자만 허용
                    decoration: const InputDecoration(labelText: '인증 번호'),
                  ),
                ),
                SizedBox(width: 8.w),
                if (errorMessage != null)
                  TextButton(
                    onPressed: () {
                      authCodeController.clear();
                      setState(() {
                        errorMessage = null;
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
                      backgroundColor: Colors.black,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero, // ✅ 사각형
                      ),
                      elevation: 0, // ✅ 그림자 제거
                      padding: EdgeInsets.symmetric(
                          horizontal: 12.w, vertical: 12.h),
                    ),
                    child: Text('다시 시도',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.sp,
                            fontFamily: 'NotoSansKR')),
                  ),
              ],
            ),
            if (errorMessage != null)
              Padding(
                padding: EdgeInsets.only(top: 8.h),
                child: Text(
                  errorMessage!,
                  style: TextStyle(
                      color: Colors.red,
                      fontSize: 18.sp,
                      fontFamily: 'NotoSansKR'),
                ),
              ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  void verifyPhoneNumber() async {
    final rawPhone = phoneController.text.replaceAll('-', '').trim();
    if (rawPhone.isEmpty) {
      setState(() => errorMessage = '휴대폰 번호를 입력해주세요.');
      return;
    }
    // 입력 예외 처리(앞자리가 0인지 검사)
    if (!rawPhone.startsWith('0')) {
      setState(() => errorMessage = '올바른 휴대폰 번호(예: 010-1234-5678)를 입력해주세요.');
      return;
    }

    // 개발 모드에서만 실제 번호를 로그에 출력 (운영에서는 출력 X)
    if (kDebugMode) {
      final masked = rawPhone.replaceRange(4, rawPhone.length - 2, '****');
      debugPrint('[NAVER_SMS] 발송 대상(마스킹): $masked');
    }

    try {
      // 네이버 클라우드 SMS API 호출
      final response = await http.post(
        Uri.parse('https://api.itlab.io.kr/auth/otp/request'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'phone': rawPhone,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['ok'] == true) {
          setState(() {
            _smsVerificationId = 'naver_sms_${rawPhone}'; // 네이버 SMS 식별자
            errorMessage = null;
          });
          if (kDebugMode) debugPrint('[NAVER_SMS] SMS 발송 성공');
        } else {
          setState(() => errorMessage = 'SMS 발송 실패: ${data['error']}');
        }
      } else {
        setState(() => errorMessage = 'SMS 발송 실패: 서버 오류');
      }
    } catch (e) {
      setState(() => errorMessage = 'SMS 발송 실패: $e');
      if (kDebugMode) debugPrint('[NAVER_SMS] 예외: $e');
    }
  }

  Future<bool> verifyAuthCode() async {
    final code = authCodeController.text.trim();

    // 입력/타이머 유효성 보강 (선택 권장)
    if (code.length != 6 || int.tryParse(code) == null) {
      setState(() => errorMessage = '6자리 숫자 인증번호를 입력해주세요.');
      return false;
    }
    if (!isTimerRunning || timerSeconds <= 0) {
      setState(() => errorMessage = '인증 시간이 만료되었습니다. 다시 요청해주세요.');
      return false;
    }

    if (_smsVerificationId == null || code.isEmpty) {
      setState(() {
        errorMessage = '인증번호를 입력해주세요.';
      });
      return false;
    }

    try {
      // 네이버 SMS 인증인지 Firebase 인증인지 구분
      if (_smsVerificationId!.startsWith('naver_sms_')) {
        // 네이버 클라우드 SMS 인증 확인
        final rawPhone = phoneController.text.replaceAll('-', '').trim();
        final response = await http.post(
          Uri.parse('https://api.itlab.io.kr/auth/otp/verify'),
          headers: {
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'phone': rawPhone,
            'code': code,
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['ok'] == true) {
            setState(() => errorMessage = null);
            if (kDebugMode) debugPrint('[NAVER_SMS] 인증 성공');
            return true;
          } else {
            setState(() => errorMessage = '⚠️ 전달드린 인증번호가 아니에요!');
            return false;
          }
        } else {
          setState(() => errorMessage = '인증 확인 실패: 서버 오류');
          return false;
        }
      } else {
        // Firebase 인증 (기존 코드)
        final credential = PhoneAuthProvider.credential(
          verificationId: _smsVerificationId!,
          smsCode: code,
        );
        await _auth.signInWithCredential(credential);
        setState(() => errorMessage = null);
        return true;
      }
    } catch (e) {
      setState(() => errorMessage = '⚠️ 전달드린 인증번호가 아니에요!');
      if (kDebugMode) debugPrint('[AUTH] 인증 예외: $e');
      return false;
    }
  }

  Future<void> saveCertificationCache() async {
    final prefs = await SharedPreferences.getInstance();
    final rawPhone =
        phoneController.text.replaceAll('-', '').trim(); // ✅ 선언 및 정제

    // ✅ 성별 변환: '남성' → '0', '여성' → '1'
    String? genderValue;
    if (selectedGender == '남성') {
      genderValue = '0';
    } else if (selectedGender == '여성') {
      genderValue = '1';
    }

    await prefs.setString('name', nameController.text.trim());
    await prefs.setString('birthdate', birthDate?.toIso8601String() ?? '');
    await prefs.setString('gender', genderValue ?? '');
    await prefs.setString('nationality', selectedNationality ?? '');
    await prefs.setString('news_agency', selectedCarrier ?? '');
    await prefs.setString('phone', rawPhone);
    await prefs.setString('certified_date', DateTime.now().toIso8601String());
  }

  // ✅ 전화번호 중복 체크 함수
  Future<bool> checkPhoneDuplicate() async {
    final rawPhone = phoneController.text.replaceAll('-', '').trim();

    try {
      final uri = Uri.parse(
          'https://api.itlab.io.kr/user/check-phone?phone=$rawPhone');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final isDuplicate = decoded['duplicate'] == true;

        if (kDebugMode) {
          debugPrint('[PHONE_CHECK] 전화번호: $rawPhone, 중복 여부: $isDuplicate');
        }

        return isDuplicate;
      } else {
        if (kDebugMode) debugPrint('[PHONE_CHECK] 서버 오류: ${response.statusCode}');
        return false; // 오류 시 진행 허용 (사용자 경험 우선)
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[PHONE_CHECK] 예외 발생: $e');
      return false; // 오류 시 진행 허용
    }
  }

  Widget _buildBottomButtons() {
    final isLastStep = stepIndex == 6;
    final isAuthCodeValid = authCodeController.text.trim().length == 6;

    final isSubmitEnabled = () {
      switch (stepIndex) {
        case 0:
          return nameController.text.trim().isNotEmpty;
        case 1:
          return birthDate != null;
        case 2:
          return selectedGender != null && selectedGender!.isNotEmpty;
        case 3:
          return selectedNationality != null && selectedNationality!.isNotEmpty;
        case 4:
          return selectedCarrier != null && selectedCarrier!.isNotEmpty;
        case 5:
          return phoneController.text.replaceAll('-', '').trim().length >= 10;
        case 6:
          return isAuthCodeValid;
        default:
          return false;
      }
    }();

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
                style: TextStyle(
                    color: Colors.black,
                    fontSize: 18.sp,
                    fontFamily: 'NotoSansKR'),
              ),
            ),
          ),
          // ➡ 다음 또는 인증하기 버튼
          Expanded(
            child: ElevatedButton(
              onPressed: isSubmitEnabled
                  ? () async {
                      await saveCertificationCache(); // ✅ 캐시 저장 추가

                      if (isLastStep) {
                        final success = await verifyAuthCode();
                        if (success) {
                          Navigator.pushNamed(
                            context,
                            '/account_user_info',
                          );
                        } else {
                          setState(() {
                            errorMessage = '⚠️ 전달드린 인증번호가 아니에요!';
                          });
                        }
                      } else {
                        // ✅ Step 5 (전화번호 입력)에서 Step 6으로 이동 전 중복 체크
                        if (stepIndex == 5) {
                          final isDuplicate = await checkPhoneDuplicate();

                          if (isDuplicate) {
                            // 중복된 전화번호인 경우
                            setState(() {
                              errorMessage = '이미 가입된 휴대폰 번호입니다.\n다른 번호를 입력해주세요.';
                            });
                            return;
                          } else {
                            // 중복 아님 - 다음 단계로 진행
                            setState(() {
                              errorMessage = null; // 에러 메시지 초기화
                            });
                          }
                        }

                        final nextStep = stepIndex + 1;
                        setState(() {
                          stepIndex = nextStep;

                          // ✅ 인증 스텝 진입 시 타이머 시작
                          if (nextStep == 6) {
                            verifyPhoneNumber(); // ✅ 추가된 인증 요청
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
                  return Colors.black;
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
          style: TextStyle(
              fontSize: 20.sp, fontFamily: 'NotoSansKR', color: Colors.black),
        ),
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
      formatted = '${digitsOnly.substring(0, 3)}-${digitsOnly.substring(3)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
