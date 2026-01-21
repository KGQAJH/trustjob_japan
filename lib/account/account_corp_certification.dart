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
import 'package:http/http.dart' as http;
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import
import 'account_fold_scope.dart';

class AccountCorpCertification extends StatefulWidget {
  const AccountCorpCertification({super.key});

  @override
  State<AccountCorpCertification> createState() =>
      _AccountCorpCertificationState();
}

class _AccountCorpCertificationState extends State<AccountCorpCertification> {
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
  String? errorMessage;
  bool isTimerRunning = false;
  int timerSeconds = 180;
  bool isAuthCompleted = false;
  bool hasShownBirthdayPopup = false;
  bool hasShownGenderPopup = false;
  bool hasShownNationalityPopup = false;
  bool hasShownCarrierPopup = false;
  bool _popupIsOpen = false;

  Timer? _timer;

  final ValueNotifier<String> focusLabel = ValueNotifier('담당자 성함을 알려주세요.');

  /// stepIndex 변경 헬퍼 (focusLabel 자동 업데이트)
  void _setStepIndex(int newIndex) {
    debugPrint('🔍 [_setStepIndex] $stepIndex -> $newIndex');
    stepIndex = newIndex;
    _updateFocusLabel();
  }

  /// stepIndex에 따른 focusLabel 업데이트 (build 외부에서 호출)
  void _updateFocusLabel() {
    switch (stepIndex) {
      case 0:
        focusLabel.value = '담당자 이름을\n알려주세요! 😊';
        break;
      case 1:
        focusLabel.value = '담당자의\n생년월일을 선택해주세요!';
        break;
      case 2:
        focusLabel.value = '본인인증을 위해\n통신사를 선택해주세요!';
        break;
      case 3:
        focusLabel.value = '얼마 안남았어요!\n휴대폰 번호를 입력해주세요!';
        break;
      case 4:
        focusLabel.value = '메세지로 전송된\n인증 번호를 입력해주세요!';
        break;
      default:
        focusLabel.value = '담당자 성함을 알려주세요.';
    }
  }

  @override
  void initState() {
    super.initState();
    _updateFocusLabel(); // 초기 라벨 설정
    debugDumpCache(
        ['name', 'birthdate', 'news_agency', 'phone', 'certified_date']);
    authCodeController.addListener(() {
      setState(() {}); // 조건 없이 무조건 갱신
    });

    // 🔍 디버깅: FocusNode 리스너 추가
    nameFocusNode.addListener(() {
      debugPrint('🔍 [nameFocusNode] hasFocus: ${nameFocusNode.hasFocus}');
    });
    phoneFocusNode.addListener(() {
      debugPrint('🔍 [phoneFocusNode] hasFocus: ${phoneFocusNode.hasFocus}');
    });
    authFocusNode.addListener(() {
      debugPrint('🔍 [authFocusNode] hasFocus: ${authFocusNode.hasFocus}');
    });

    // 🔍 디버깅: TextEditingController 리스너
    nameController.addListener(() {
      debugPrint('🔍 [nameController] text: "${nameController.text}"');
    });
    phoneController.addListener(() {
      debugPrint('🔍 [phoneController] text: "${phoneController.text}"');
    });

    // ✅ iOS: 페이지 진입 후 포커스 요청 (이전 페이지 포커스 해제 후 딜레이)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('🔍 [initState] postFrameCallback - requesting focus for step $stepIndex');
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted && stepIndex == 0) {
          nameFocusNode.requestFocus();
          debugPrint('🔍 [initState] nameFocusNode.requestFocus() called');
        }
      });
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
          _setStepIndex(args['targetStep']);
        });
      }

      if (args.containsKey('preFilledPhone')) {
        phoneController.text = args['preFilledPhone'];
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    debugPrint('🔍 [build] called - stepIndex: $stepIndex, viewInsets.bottom: $viewInsets');
    // ✅ 테스트: AccountFoldScope 임시 제거
    return Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start, // ✅ 필수
          children: [
            TopNavigationAccount(
              title: "담당자 본인인증",
              highlightedStep: 4, // 현재 2단계 (0~totalSteps)
              totalSteps: 6, // 전체 5단계
              showBackButton: true, // 백 버튼 보이게
              onBack: () {
                Navigator.pop(context);
              },
            ),
          SizedBox(height: 20.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 32.h),
            // ✅ 테스트: AnimatedTextLines 대신 단순 Text 사용
            child: ValueListenableBuilder<String>(
              valueListenable: focusLabel,
              builder: (context, value, _) => Text(
                value,
                style: TextStyle(
                  fontSize: 26.sp,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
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
    debugPrint('🔍 [_buildStepContent] stepIndex: $stepIndex');
    switch (stepIndex) {
      case 0:
        // focusLabel은 stepIndex 변경 시에만 _updateFocusLabel()에서 설정
        debugPrint('🔍 [case 0] Building name TextField');
        return TextField(
          key: const ValueKey('name_field'),  // iOS 재빌드 시 위젯 유지
          controller: nameController,
          focusNode: nameFocusNode,
          // autofocus 제거 - initState에서 명시적으로 포커스 요청
          style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
          decoration: const InputDecoration(labelText: '담당자 이름'),
          textInputAction: TextInputAction.done,
          onChanged: (value) {
            debugPrint('🔍 [name onChanged] value: "$value"');
            setState(() {});
          }, // ✅ 버튼 상태 갱신
          onSubmitted: (_) {
            if (nameController.text.trim().isNotEmpty) {
              setState(() {
                _setStepIndex(stepIndex + 1);
              });
            }
          },
        );

      case 1:
        // focusLabel은 stepIndex 변경 시에만 _updateFocusLabel()에서 설정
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
                _setStepIndex(stepIndex + 1);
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
                  _setStepIndex(stepIndex + 1);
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
                style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR', color: Colors.black),
              ),
            ),
          );

      case 2:
        // focusLabel은 stepIndex 변경 시에만 _updateFocusLabel()에서 설정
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
                _setStepIndex(stepIndex + 1);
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

      case 3:
        // focusLabel은 stepIndex 변경 시에만 _updateFocusLabel()에서 설정
        debugPrint('🔍 [case 3] Building phone TextField');
        return TextField(
          key: const ValueKey('phone_field'),  // iOS 재빌드 시 위젯 유지
          controller: phoneController,
          focusNode: phoneFocusNode,
          style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
          cursorColor: Colors.black, // 커서 색상
          keyboardType: TextInputType.phone,
          inputFormatters: [PhoneNumberFormatter()], // ✅ 숫자만 허용
          decoration: const InputDecoration(labelText: '휴대폰 번호'),
          onChanged: (value) {
            debugPrint('🔍 [phone onChanged] value: "$value"');
            setState(() {});
          }, // ✅
          onSubmitted: (_) {
            if (phoneController.text.replaceAll('-', '').trim().length >= 10) {
              setState(() => _setStepIndex(stepIndex + 1));
              WidgetsBinding.instance.addPostFrameCallback((_) {
                authFocusNode.requestFocus();
              });
            }
          },
        );

        case 4:
          // focusLabel은 stepIndex 변경 시에만 _updateFocusLabel()에서 설정
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('auth_field'),  // iOS 재빌드 시 위젯 유지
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

  Future<void> debugDumpCache(List<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in keys) {
      // 캐시 값 확인
    }
  }

  void verifyPhoneNumber() async {
    final rawPhone = phoneController.text.replaceAll('-', '').trim();

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/auth/otp/request'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'phone': rawPhone}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['ok'] == true) {
          setState(() {
            errorMessage = null;
          });
        } else {
          setState(() {
            errorMessage = 'SMS 발송 실패';
          });
        }
      } else {
        setState(() {
          errorMessage = 'SMS 발송 실패: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = '오류 발생: $e';
      });
    }
  }

  Future<bool> verifyAuthCode() async {
    final code = authCodeController.text.trim();
    final rawPhone = phoneController.text.replaceAll('-', '').trim();

    // 입력/타이머 유효성 보강
    if (code.length != 6 || int.tryParse(code) == null) {
      setState(() => errorMessage = '6자리 숫자 인증번호를 입력해주세요.');
      return false;
    }
    if (!isTimerRunning || timerSeconds <= 0) {
      setState(() => errorMessage = '인증 시간이 만료되었습니다. 다시 요청해주세요.');
      return false;
    }

    if (code.isEmpty) {
      setState(() {
        errorMessage = '인증번호를 입력해주세요.';
      });
      return false;
    }

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/auth/otp/verify'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'phone': rawPhone, 'code': code}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['ok'] == true) {
          setState(() {
            errorMessage = null;
          });
          return true;
        } else {
          setState(() {
            errorMessage = '⚠️ 전달드린 인증번호가 아니에요!';
          });
          return false;
        }
      } else {
        setState(() {
          errorMessage = '⚠️ 전달드린 인증번호가 아니에요!';
        });
        return false;
      }
    } catch (e) {
      setState(() {
        errorMessage = '⚠️ 전달드린 인증번호가 아니에요!';
      });
      return false;
    }
  }

  Future<void> saveCertificationCache() async {
    final prefs = await SharedPreferences.getInstance();
    final rawPhone =
        phoneController.text.replaceAll('-', '').trim(); // ✅ 선언 및 정제

    await prefs.setString('name', nameController.text.trim());
    await prefs.setString('birthdate', birthDate?.toIso8601String() ?? '');
    await prefs.setString('news_agency', selectedCarrier ?? '');
    await prefs.setString('phone', rawPhone);
    await prefs.setString('certified_date', DateTime.now().toIso8601String());
  }

  Widget _buildBottomButtons() {
    final isLastStep = stepIndex == 4;
    final isAuthCodeValid = authCodeController.text.trim().length == 6;

    final isSubmitEnabled = () {
      switch (stepIndex) {
        case 0:
          return nameController.text.trim().isNotEmpty;
        case 1:
          return birthDate != null;
        case 2:
          return selectedCarrier != null && selectedCarrier!.isNotEmpty;
        case 3:
          return phoneController.text.replaceAll('-', '').trim().length >= 10;
        case 4:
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

    // ✅ 키보드 포커싱 시 버튼과 키보드 간 간격 제거
    final mediaQuery = MediaQuery.of(context);
    final bottomPadding = mediaQuery.viewInsets.bottom > 0
        ? 0.0  // 키보드가 올라왔을 때는 추가 패딩 없음
        : mediaQuery.viewPadding.bottom.toDouble(); // 키보드가 없을 때만 시스템 패딩 적용

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Row(
        children: [
          // ⬅ 이전 버튼
          Expanded(
            child: ElevatedButton(
              onPressed:
                  stepIndex > 0 ? () => setState(() => _setStepIndex(stepIndex - 1)) : null,
              style: ButtonStyle(
                backgroundColor: MaterialStateProperty.resolveWith<Color>((states) {
                  if (states.contains(MaterialState.disabled)) {
                    return Colors.grey.shade300;
                  }
                  return Colors.grey.shade300;
                }),
                foregroundColor: MaterialStateProperty.all(Colors.black),
                elevation: MaterialStateProperty.all(0),
                shadowColor: MaterialStateProperty.all(Colors.transparent),
                surfaceTintColor: MaterialStateProperty.all(Colors.transparent),
                shape: MaterialStateProperty.all(
                  RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                ),
                padding: MaterialStateProperty.all(
                  EdgeInsets.symmetric(vertical: 16.h),
                ),
              ),
              child: Text(
                '이전',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                ),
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
                            '/account_corp_info',
                          );
                        } else {
                          setState(() {
                            errorMessage = '⚠️ 전달드린 인증번호가 아니에요!';
                          });
                        }
                      } else {
                        final nextStep = stepIndex + 1;
                        setState(() {
                          _setStepIndex(nextStep);

                          // ✅ 인증 스텝 진입 시 타이머 시작
                          if (nextStep == 4) {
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
                    return Colors.grey.shade400;
                  }
                  return const Color.fromARGB(255, 234, 179, 73);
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
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18.sp,
                  fontFamily: 'NotoSansKR',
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
